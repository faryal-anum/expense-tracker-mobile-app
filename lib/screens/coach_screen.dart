import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../coach_logic.dart';
import '../expense_logic.dart';
import '../services/finance_store.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

/// AI Coach: ask questions about your money in plain words, see a
/// transparent health score, a month end forecast with its
/// uncertainty band, anomaly alerts, and ranked insight cards.
///
/// The coach is deterministic and runs entirely on device over the
/// recorded expenses (see `lib/coach_logic.dart`). The header says so
/// plainly; no cloud model is implied.
class CoachScreen extends StatefulWidget {
  const CoachScreen({super.key, required this.store});

  final FinanceStore store;

  @override
  State<CoachScreen> createState() => _CoachScreenState();
}

class _CoachScreenState extends State<CoachScreen> {
  final TextEditingController _questionController = TextEditingController();
  CoachAnswer? _answer;
  String? _askedQuestion;

  @override
  void dispose() {
    _questionController.dispose();
    super.dispose();
  }

  CoachContext _context() {
    final store = widget.store;
    return CoachContext(
      expenses: store.expenses,
      income: store.income,
      budget: store.monthlyBudget,
      today: DateTime.now(),
      recurringCharges: [
        for (final charge in store.recurring.where((r) => r.active))
          RecurringCharge(
            title: charge.title,
            amount: charge.amount,
            dayOfMonth: charge.dayOfMonth,
          ),
      ],
      currencySymbol: store.currencySymbol,
    );
  }

  void _ask(String question) {
    final trimmed = question.trim();
    if (trimmed.isEmpty) return;
    setState(() {
      _askedQuestion = trimmed;
      _answer = answerQuestion(trimmed, _context());
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        final coach = _context();
        final health = financialHealthScore(coach);
        final forecast = forecastMonthEnd(coach);
        final safe = safeToSpend(coach);
        final burden = recurringBurden(coach);
        final anomalies = detectAnomalies(coach);
        final insights = generateInsights(coach);
        // Re-answer the open question against fresh data, so adding
        // an expense never leaves a stale answer on screen.
        final answer = _askedQuestion == null
            ? _answer
            : answerQuestion(_askedQuestion!, coach);

        return ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            12,
            AppSpacing.page,
            32,
          ),
          children: [
            GradientHeader(
              title: 'AI Coach',
              subtitle: 'Ask about your money in plain words. Answers are '
                  'worked out on this device from your recorded '
                  'expenses, so nothing leaves the phone.',
              trailing: _HealthRing(health: health),
            ),
            const SizedBox(height: AppSpacing.gap),
            _ScoreBreakdown(health: health),
            const SizedBox(height: AppSpacing.sectionGap),
            const SectionHeader(title: 'Ask your coach'),
            const SizedBox(height: 4),
            Text(
              'Categories, budget, savings, forecasts, affordability. '
              'Try one of these, or type your own question.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _questionController,
                    textInputAction: TextInputAction.search,
                    onSubmitted: _ask,
                    decoration: const InputDecoration(
                      hintText: 'How much did I spend on food?',
                      prefixIcon: Icon(Icons.psychology_outlined),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                FilledButton(
                  onPressed: () => _ask(_questionController.text),
                  child: const Text('Ask'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final suggestion in coachSuggestionQuestions)
                  ActionChip(
                    label: Text(suggestion),
                    onPressed: () {
                      _questionController.text = suggestion;
                      _ask(suggestion);
                    },
                  ),
              ],
            ),
            if (answer != null) ...[
              const SizedBox(height: 14),
              _AnswerCard(answer: answer, question: _askedQuestion),
            ],
            const SizedBox(height: AppSpacing.sectionGap),
            const SectionHeader(title: 'Safe to spend'),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: StatCard(
                    icon: Icons.today_outlined,
                    value: widget.store.money(safe.perDay),
                    label: 'Safe per day',
                    color: AppColors.emerald,
                  ),
                ),
                const SizedBox(width: AppSpacing.gap),
                Expanded(
                  child: StatCard(
                    icon: Icons.date_range_outlined,
                    value: widget.store.money(safe.perWeek),
                    label: 'Safe per week',
                    color: AppColors.gold,
                  ),
                ),
                const SizedBox(width: AppSpacing.gap),
                Expanded(
                  child: StatCard(
                    icon: Icons.autorenew_outlined,
                    value: widget.store.money(safe.upcomingRecurring),
                    label: 'Recurring still due',
                    color: AppColors.sky,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'Reserved for recurring charges first, then the remaining '
              'budget is spread over the ${safe.daysRemaining} days left. '
              'Recurring charges commit '
              '${widget.store.money(burden.monthlyTotal)} a month '
              '(${(burden.incomeShare * 100).toStringAsFixed(0)} percent '
              'of income, ${burden.level.name} load).',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: AppSpacing.sectionGap),
            const SectionHeader(title: 'Month end forecast'),
            const SizedBox(height: 4),
            Text(
              'Solid line: spending so far. Dashed line: current pace to '
              'month end, shaded by how variable your days have been. '
              'Gold line: budget.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 14),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          widget.store.money(forecast.projected),
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        const SizedBox(width: 10),
                        Flexible(
                          child: Text(
                            'projected, likely between '
                            '${widget.store.money(forecast.low)} and '
                            '${widget.store.money(forecast.high)}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _ForecastChart(
                      coach: coach,
                      forecast: forecast,
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 16,
                      runSpacing: 6,
                      children: [
                        LegendRow(
                          color: AppColors.emerald,
                          label: 'Spent so far',
                          value: widget.store.money(forecast.spentSoFar),
                        ),
                        LegendRow(
                          color: AppColors.gold,
                          label: 'Budget',
                          value: widget.store.money(forecast.budget),
                        ),
                        LegendRow(
                          color: AppColors.mint,
                          label: 'Daily pace',
                          value: widget.store.money(forecast.dailyPace),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            if (anomalies.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sectionGap),
              const SectionHeader(title: 'Worth a look'),
              const SizedBox(height: 14),
              for (final anomaly in anomalies) ...[
                _AnomalyCard(anomaly: anomaly, store: widget.store),
                const SizedBox(height: 10),
              ],
            ],
            const SizedBox(height: AppSpacing.sectionGap),
            const SectionHeader(title: 'Coach insights'),
            const SizedBox(height: 4),
            Text(
              'Ranked by what matters most: risks first, habits worth '
              'keeping last.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 14),
            for (final insight in insights) ...[
              _InsightCard(insight: insight),
              const SizedBox(height: 10),
            ],
          ],
        );
      },
    );
  }
}

/// Health score ring in the gradient header, painted like the donut
/// chart so the coach matches the rest of the design system.
class _HealthRing extends StatelessWidget {
  const _HealthRing({required this.health});

  final HealthScore health;

  @override
  Widget build(BuildContext context) {
    final color = health.score >= 65
        ? AppColors.mint
        : health.score >= 50
            ? AppColors.gold
            : AppColors.coral;
    return SizedBox(
      width: 104,
      height: 104,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: const Size.square(104),
            painter: _HealthRingPainter(
              fraction: health.score / 100,
              color: color,
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${health.score}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              Text(
                health.grade,
                style: const TextStyle(color: Colors.white70, fontSize: 11.5),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HealthRingPainter extends CustomPainter {
  const _HealthRingPainter({required this.fraction, required this.color});

  final double fraction;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..color = Colors.white.withValues(alpha: 0.16);
    canvas.drawArc(rect.deflate(6), 0, math.pi * 2, false, track);
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round
      ..color = color;
    canvas.drawArc(
      rect.deflate(6),
      -math.pi / 2,
      math.pi * 2 * fraction.clamp(0, 1).toDouble(),
      false,
      arc,
    );
  }

  @override
  bool shouldRepaint(_HealthRingPainter oldDelegate) =>
      oldDelegate.fraction != fraction || oldDelegate.color != color;
}

/// The score explained: four components, each with its points, so
/// the headline number is never a mystery.
class _ScoreBreakdown extends StatelessWidget {
  const _ScoreBreakdown({required this.health});

  final HealthScore health;

  @override
  Widget build(BuildContext context) {
    final rows = <(String, double, double, Color)>[
      ('Savings rate', health.savingsPoints, 40, AppColors.emerald),
      ('Budget pace', health.budgetPoints, 35, AppColors.gold),
      ('Recurring load', health.recurringPoints, 15, AppColors.sky),
      ('Stability', health.stabilityPoints, 10, AppColors.mint),
    ];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Why this score',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 14),
            for (final (label, points, maxPoints, color) in rows) ...[
              Row(
                children: [
                  Expanded(child: Text(label)),
                  Text(
                    '${points.toStringAsFixed(0)} / ${maxPoints.toStringAsFixed(0)}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: maxPoints == 0 ? 0 : points / maxPoints,
                  minHeight: 8,
                  color: color,
                  backgroundColor: color.withValues(alpha: 0.14),
                ),
              ),
              const SizedBox(height: 12),
            ],
            Text(
              'Every component is a simple rule over your recorded '
              'expenses, computed on this device.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _AnswerCard extends StatelessWidget {
  const _AnswerCard({required this.answer, required this.question});

  final CoachAnswer answer;
  final String? question;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              backgroundColor: AppColors.emerald.withValues(alpha: 0.16),
              child: const Icon(
                Icons.psychology_outlined,
                color: AppColors.emerald,
                size: 20,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (question != null) ...[
                    Text(
                      question!,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 6),
                  ],
                  Text(
                    answer.headline,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    answer.detail,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AnomalyCard extends StatelessWidget {
  const _AnomalyCard({required this.anomaly, required this.store});

  final SpendingAnomaly anomaly;
  final FinanceStore store;

  @override
  Widget build(BuildContext context) {
    final isSpike = anomaly.kind == AnomalyKind.categorySpike;
    final color = isSpike ? AppColors.coral : AppColors.gold;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              backgroundColor: color.withValues(alpha: 0.16),
              child: Icon(
                isSpike
                    ? Icons.trending_up_outlined
                    : Icons.receipt_long_outlined,
                color: color,
                size: 20,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isSpike
                        ? '${anomaly.category!.label} spike'
                        : 'Unusually large expense',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    anomaly.message,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Chip(
              label: Text('${anomaly.ratio.toStringAsFixed(1)}x'),
              backgroundColor: color.withValues(alpha: 0.16),
            ),
          ],
        ),
      ),
    );
  }
}

class _InsightCard extends StatelessWidget {
  const _InsightCard({required this.insight});

  final CoachInsight insight;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = switch (insight.severity) {
      InsightSeverity.critical => (Icons.warning_amber_outlined, AppColors.coral),
      InsightSeverity.warning => (Icons.lightbulb_outline, AppColors.gold),
      InsightSeverity.info => (Icons.insights_outlined, AppColors.sky),
      InsightSeverity.positive => (Icons.eco_outlined, AppColors.emerald),
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              backgroundColor: color.withValues(alpha: 0.16),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    insight.title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    insight.message,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Cumulative spending this month, the dashed pace line to month
/// end, its confidence band, and the budget line. Hand painted with
/// [CustomPainter] like every other chart in the app.
class _ForecastChart extends StatelessWidget {
  const _ForecastChart({required this.coach, required this.forecast});

  final CoachContext coach;
  final MonthEndForecast forecast;

  @override
  Widget build(BuildContext context) {
    final daily = List<double>.filled(forecast.daysInMonth, 0);
    for (final expense in coach.thisMonth) {
      daily[expense.date.day - 1] += expense.amount;
    }
    final cumulative = <double>[];
    var running = 0.0;
    for (var day = 0; day < forecast.daysElapsed; day++) {
      running += daily[day];
      cumulative.add(running);
    }
    return SizedBox(
      height: 190,
      width: double.infinity,
      child: CustomPaint(
        painter: _ForecastPainter(
          cumulative: cumulative,
          forecast: forecast,
        ),
      ),
    );
  }
}

class _ForecastPainter extends CustomPainter {
  const _ForecastPainter({required this.cumulative, required this.forecast});

  final List<double> cumulative;
  final MonthEndForecast forecast;

  @override
  void paint(Canvas canvas, Size size) {
    final maxValue = math.max(
      math.max(forecast.high, forecast.budget),
      forecast.spentSoFar,
    );
    if (maxValue <= 0) return;
    const topPad = 10.0;
    const bottomPad = 6.0;
    final chartHeight = size.height - topPad - bottomPad;

    double xForDay(int day) =>
        forecast.daysInMonth <= 1
            ? 0
            : size.width * (day - 1) / (forecast.daysInMonth - 1);
    double yForValue(double value) =>
        topPad + chartHeight * (1 - value / maxValue);

    // Grid lines.
    final grid = Paint()
      ..color = AppColors.emerald.withValues(alpha: 0.14)
      ..strokeWidth = 1;
    for (var i = 1; i <= 3; i++) {
      final y = topPad + chartHeight * i / 4;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }

    // Budget line, dashed gold.
    if (forecast.budget > 0) {
      final budgetY = yForValue(forecast.budget);
      final budgetPaint = Paint()
        ..color = AppColors.gold
        ..strokeWidth = 2;
      var x = 0.0;
      while (x < size.width) {
        canvas.drawLine(
          Offset(x, budgetY),
          Offset(math.min(x + 9, size.width), budgetY),
          budgetPaint,
        );
        x += 16;
      }
    }

    final todayX = xForDay(forecast.daysElapsed);
    final todayY = yForValue(forecast.spentSoFar);
    final endX = xForDay(forecast.daysInMonth);

    // Confidence band from today to month end.
    final band = Path()
      ..moveTo(todayX, todayY)
      ..lineTo(endX, yForValue(forecast.high))
      ..lineTo(endX, yForValue(forecast.low))
      ..close();
    canvas.drawPath(
      band,
      Paint()..color = AppColors.emerald.withValues(alpha: 0.16),
    );

    // Dashed pace line to the projection.
    final pacePaint = Paint()
      ..color = AppColors.mint
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    const dash = 7.0;
    const gap = 6.0;
    final start = Offset(todayX, todayY);
    final end = Offset(endX, yForValue(forecast.projected));
    final length = (end - start).distance;
    if (length > 0) {
      final direction = (end - start) / length;
      var travelled = 0.0;
      while (travelled < length) {
        final segmentEnd = math.min(travelled + dash, length);
        canvas.drawLine(
          start + direction * travelled,
          start + direction * segmentEnd,
          pacePaint,
        );
        travelled += dash + gap;
      }
    }
    canvas.drawCircle(end, 4.5, Paint()..color = AppColors.mint);
    canvas.drawCircle(end, 2, Paint()..color = Colors.white);

    // Actual cumulative line with a soft fill, matching the
    // momentum line chart in widgets/charts.dart.
    if (cumulative.isNotEmpty) {
      Offset point(int index) => Offset(
            xForDay(index + 1),
            yForValue(cumulative[index]),
          );
      final path = Path()..moveTo(point(0).dx, point(0).dy);
      for (var i = 1; i < cumulative.length; i++) {
        final previous = point(i - 1);
        final current = point(i);
        final controlX = (previous.dx + current.dx) / 2;
        path.cubicTo(
          controlX,
          previous.dy,
          controlX,
          current.dy,
          current.dx,
          current.dy,
        );
      }
      final fill = Path.from(path)
        ..lineTo(todayX, size.height - bottomPad)
        ..lineTo(0, size.height - bottomPad)
        ..close();
      canvas.drawPath(
        fill,
        Paint()
          ..shader = LinearGradient(
            colors: [
              AppColors.emerald.withValues(alpha: 0.30),
              AppColors.emerald.withValues(alpha: 0.02),
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ).createShader(Offset.zero & size),
      );
      canvas.drawPath(
        path,
        Paint()
          ..color = AppColors.emerald
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawCircle(start, 4.5, Paint()..color = AppColors.emerald);
      canvas.drawCircle(start, 2, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(_ForecastPainter oldDelegate) =>
      oldDelegate.cumulative != cumulative ||
      oldDelegate.forecast.projected != forecast.projected ||
      oldDelegate.forecast.spentSoFar != forecast.spentSoFar;
}
