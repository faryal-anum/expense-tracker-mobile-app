/// On-device AI coach logic for the Expense Tracker app.
///
/// Pure Dart with zero Flutter imports, like `expense_logic.dart`, so
/// every answer, forecast, and insight can be unit tested without a
/// widget tree.
///
/// Honest labelling matters: this is a deterministic on-device coach.
/// It parses natural language questions with rules and answers them
/// from the user's own recorded expenses. No cloud model is called,
/// no data leaves the phone, and the same question over the same data
/// always produces the same answer. The UI says exactly that.
library;

import 'dart:math' as math;

import 'expense_logic.dart';

/// A recurring charge the coach should plan around, e.g. a
/// subscription or a monthly bill. Kept Flutter free on purpose; the
/// screen maps the store's recurring expenses into this shape.
class RecurringCharge {
  const RecurringCharge({
    required this.title,
    required this.amount,
    required this.dayOfMonth,
  });

  final String title;
  final double amount;

  /// Day of the month the charge lands, 1 to 31.
  final int dayOfMonth;
}

/// Everything the coach needs to answer a question. Immutable input,
/// so answers are reproducible and tests can pin `today`.
class CoachContext {
  const CoachContext({
    required this.expenses,
    required this.income,
    required this.budget,
    required this.today,
    this.recurringCharges = const [],
    this.currencySymbol = 'Rs',
  });

  final List<Expense> expenses;
  final double income;
  final double budget;
  final DateTime today;
  final List<RecurringCharge> recurringCharges;
  final String currencySymbol;

  List<Expense> get thisMonth =>
      expensesInMonth(expenses, today.year, today.month);

  List<Expense> get lastMonth {
    final previous = DateTime(today.year, today.month - 1);
    return expensesInMonth(expenses, previous.year, previous.month);
  }

  double get spentThisMonth => totalSpent(thisMonth);
  double get spentLastMonth => totalSpent(lastMonth);

  double get recurringMonthlyTotal =>
      recurringCharges.fold(0, (sum, charge) => sum + charge.amount);

  int get daysInMonth => DateTime(today.year, today.month + 1, 0).day;

  /// Days left in the month including today.
  int get daysRemaining => daysInMonth - today.day + 1;

  String money(double value) => formatMoney(value, currencySymbol);
}

/// Grouped money formatting shared by coach answers, e.g. `Rs 12,450`.
String formatMoney(double value, String symbol) {
  final rounded = value.round().abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < rounded.length; i++) {
    final fromRight = rounded.length - i;
    buffer.write(rounded[i]);
    if (fromRight > 1 && fromRight % 3 == 1) buffer.write(',');
  }
  final sign = value < 0 ? '-' : '';
  return '$sign$symbol $buffer';
}

// ---------------------------------------------------------------------------
// Natural language questions
// ---------------------------------------------------------------------------

enum CoachIntent {
  categorySpend,
  totalSpend,
  topCategory,
  biggestExpense,
  budgetRemaining,
  savingsRate,
  forecast,
  categoryCompare,
  affordability,
  safeToSpend,
  unknown,
}

class CoachAnswer {
  const CoachAnswer({
    required this.intent,
    required this.headline,
    required this.detail,
    this.value,
    this.category,
  });

  final CoachIntent intent;

  /// Short direct answer, e.g. `Rs 13,650 on Food this month`.
  final String headline;

  /// One or two sentences of supporting context.
  final String detail;

  /// The main number behind the answer, when there is one.
  final double? value;

  final ExpenseCategory? category;
}

/// Example questions the UI offers as suggestion chips. Every one of
/// these is answered by [answerQuestion]; keep them in sync.
const coachSuggestionQuestions = <String>[
  'How much did I spend on food this month?',
  'What is my top category?',
  'Can I afford 15,000?',
  'How much is safe to spend per day?',
  'Am I on track this month?',
  'Compare bills with last month',
  'What was my biggest expense?',
  'How much budget is left?',
];

const _categorySynonyms = <ExpenseCategory, List<String>>{
  ExpenseCategory.food: [
    'food', 'groceries', 'grocery', 'dining', 'restaurant', 'restaurants',
    'eating', 'meals', 'meal', 'lunch', 'dinner', 'breakfast', 'coffee',
  ],
  ExpenseCategory.transport: [
    'transport', 'fuel', 'petrol', 'diesel', 'travel', 'rides', 'ride',
    'car', 'taxi', 'bus', 'commute', 'parking',
  ],
  ExpenseCategory.shopping: [
    'shopping', 'clothes', 'clothing', 'shoes', 'gadgets', 'online orders',
    'purchases',
  ],
  ExpenseCategory.bills: [
    'bills', 'bill', 'utilities', 'utility', 'electricity', 'internet',
    'rent', 'water', 'gas bill', 'phone bill', 'mobile package',
  ],
  ExpenseCategory.health: [
    'health', 'pharmacy', 'medical', 'medicine', 'doctor', 'gym',
    'fitness', 'hospital',
  ],
  ExpenseCategory.education: [
    'education', 'course', 'courses', 'tuition', 'books', 'book', 'classes',
    'training', 'learning',
  ],
  ExpenseCategory.entertainment: [
    'entertainment', 'cinema', 'movies', 'movie', 'fun', 'games', 'gaming',
    'streaming', 'concert',
  ],
  ExpenseCategory.other: ['other'],
};

/// Finds the category a question mentions, or null. Longer synonyms
/// win, so "gas bill" reads as Bills rather than matching inside a
/// shorter word, and matching is on word boundaries so "great" never
/// counts as eating.
ExpenseCategory? detectCategory(String question) {
  final text = question.toLowerCase();
  ExpenseCategory? best;
  var bestLength = 0;
  for (final entry in _categorySynonyms.entries) {
    for (final synonym in entry.value) {
      if (synonym.length <= bestLength) continue;
      final pattern = RegExp(r'\b' + RegExp.escape(synonym) + r'\b');
      if (pattern.hasMatch(text)) {
        best = entry.key;
        bestLength = synonym.length;
      }
    }
  }
  return best;
}

/// Parses a money amount out of a question. Understands plain
/// numbers, thousand separators, and the shorthands people actually
/// type: `15k`, `1.5 lakh`, `2 million`. Returns null when the
/// question carries no amount.
double? parseAmount(String question) {
  final match = RegExp(
    r'(\d[\d,]*(?:\.\d+)?)\s*(lakh|lac|million|thousand|k|m)?\b',
    caseSensitive: false,
  ).firstMatch(question);
  if (match == null) return null;
  final number = double.tryParse(match.group(1)!.replaceAll(',', ''));
  if (number == null || number <= 0) return null;
  final unit = (match.group(2) ?? '').toLowerCase();
  final multiplier = switch (unit) {
    'k' || 'thousand' => 1000.0,
    'lakh' || 'lac' => 100000.0,
    'm' || 'million' => 1000000.0,
    _ => 1.0,
  };
  return number * multiplier;
}

bool _mentionsLastMonth(String text) =>
    text.contains('last month') || text.contains('previous month');

/// Answers one natural language question from the user's own data.
///
/// Intent order matters: affordability and safe-to-spend are checked
/// before generic spending questions, and "largest category" before
/// "largest expense", so overlapping phrasings land on the intent the
/// user meant.
CoachAnswer answerQuestion(String question, CoachContext context) {
  final text = question.toLowerCase().trim();
  final category = detectCategory(text);
  final lastMonth = _mentionsLastMonth(text);

  if (text.isEmpty) return _unknownAnswer();

  // "Can I afford a 15,000 phone?" / "Can I buy this for 5k?"
  if (text.contains('afford') ||
      text.contains('can i buy') ||
      text.contains('can i spend') ||
      text.contains('can i get')) {
    final amount = parseAmount(text);
    if (amount == null) {
      return const CoachAnswer(
        intent: CoachIntent.affordability,
        headline: 'Tell me the amount and I will check.',
        detail: 'Try "Can I afford 15,000?" and I will weigh it against '
            'your remaining budget and upcoming recurring charges.',
      );
    }
    final result = checkAffordability(context, amount);
    final headline = switch (result.verdict) {
      AffordabilityVerdict.comfortable =>
        'Yes, ${context.money(amount)} fits comfortably.',
      AffordabilityVerdict.tight =>
        'Yes, but ${context.money(amount)} makes the month tight.',
      AffordabilityVerdict.no =>
        'Not this month: ${context.money(amount)} breaks the budget.',
    };
    return CoachAnswer(
      intent: CoachIntent.affordability,
      headline: headline,
      detail: 'After it, ${context.money(result.remainingAfter)} of budget '
          'would remain, about ${context.money(result.safePerDayAfter)} '
          'per day for the ${context.daysRemaining} days left.',
      value: amount,
    );
  }

  // "How much is safe to spend per day?"
  if (text.contains('safe to spend') ||
      text.contains('per day') ||
      text.contains('daily limit') ||
      text.contains('each day')) {
    final safe = safeToSpend(context);
    return CoachAnswer(
      intent: CoachIntent.safeToSpend,
      headline: '${context.money(safe.perDay)} per day is safe to spend.',
      detail: 'That spreads your ${context.money(safe.discretionary)} of '
          'remaining budget, after upcoming recurring charges, over the '
          '${safe.daysRemaining} days left this month.',
      value: safe.perDay,
    );
  }

  // "Am I on track?" / "Forecast my month end."
  if (text.contains('forecast') ||
      text.contains('project') ||
      text.contains('on track') ||
      text.contains('end of month') ||
      text.contains('month end') ||
      text.contains('will i spend')) {
    final forecast = forecastMonthEnd(context);
    final over = forecast.projected > context.budget && context.budget > 0;
    return CoachAnswer(
      intent: CoachIntent.forecast,
      headline: 'Month end projects to ${context.money(forecast.projected)}.',
      detail: over
          ? 'That is ${context.money(forecast.projected - context.budget)} '
              'over your ${context.money(context.budget)} budget at the '
              'current pace of ${context.money(forecast.dailyPace)} per day.'
          : 'That keeps you inside your ${context.money(context.budget)} '
              'budget at the current pace of '
              '${context.money(forecast.dailyPace)} per day.',
      value: forecast.projected,
    );
  }

  // "Compare food with last month" / "Food vs last month?"
  if (category != null &&
      (text.contains('compare') ||
          text.contains(' vs ') ||
          text.contains('versus') ||
          text.contains('than last') ||
          text.contains('change'))) {
    final current = _categoryTotal(context.thisMonth, category);
    final previous = _categoryTotal(context.lastMonth, category);
    final diff = current - previous;
    final direction = diff > 0
        ? 'up ${context.money(diff)}'
        : diff < 0
            ? 'down ${context.money(-diff)}'
            : 'unchanged';
    final percent = previous > 0
        ? ' (${(diff / previous * 100).abs().toStringAsFixed(0)} percent)'
        : '';
    return CoachAnswer(
      intent: CoachIntent.categoryCompare,
      headline: '${category.label} is $direction$percent versus last month.',
      detail: '${context.money(current)} this month against '
          '${context.money(previous)} last month.',
      value: diff,
      category: category,
    );
  }

  // "What is my top category?" / "Where does my money go?"
  if (text.contains('top category') ||
      text.contains('biggest category') ||
      text.contains('largest category') ||
      text.contains('most on') ||
      text.contains('money go') ||
      text.contains('money goes')) {
    final month = lastMonth ? context.lastMonth : context.thisMonth;
    final top = topCategory(month);
    if (top == null) {
      return CoachAnswer(
        intent: CoachIntent.topCategory,
        headline: 'No spending recorded ${lastMonth ? 'last' : 'this'} month yet.',
        detail: 'Record an expense and I will rank your categories.',
      );
    }
    final amount = _categoryTotal(month, top);
    final share = totalSpent(month) > 0 ? amount / totalSpent(month) : 0.0;
    return CoachAnswer(
      intent: CoachIntent.topCategory,
      headline: '${top.label} leads at ${context.money(amount)}.',
      detail: 'That is ${(share * 100).toStringAsFixed(0)} percent of '
          '${lastMonth ? 'last' : 'this'} month spending.',
      value: amount,
      category: top,
    );
  }

  // "What was my biggest expense?"
  if (text.contains('biggest') ||
      text.contains('largest') ||
      text.contains('most expensive') ||
      text.contains('highest expense')) {
    final month = lastMonth ? context.lastMonth : context.thisMonth;
    if (month.isEmpty) {
      return CoachAnswer(
        intent: CoachIntent.biggestExpense,
        headline: 'No expenses recorded ${lastMonth ? 'last' : 'this'} month yet.',
        detail: 'Once you record spending, I can point at the biggest item.',
      );
    }
    final biggest = month.reduce((a, b) => a.amount >= b.amount ? a : b);
    return CoachAnswer(
      intent: CoachIntent.biggestExpense,
      headline: '${biggest.title} at ${context.money(biggest.amount)}.',
      detail: 'It sits in ${biggest.category.label}, your largest single '
          'expense ${lastMonth ? 'last' : 'this'} month.',
      value: biggest.amount,
      category: biggest.category,
    );
  }

  // "How much budget is left?"
  if (text.contains('budget') || text.contains('remaining')) {
    final remaining = context.budget - context.spentThisMonth;
    return CoachAnswer(
      intent: CoachIntent.budgetRemaining,
      headline: remaining >= 0
          ? '${context.money(remaining)} of budget remains.'
          : 'Budget exceeded by ${context.money(-remaining)}.',
      detail: 'You have spent ${context.money(context.spentThisMonth)} of '
          '${context.money(context.budget)} with ${context.daysRemaining} '
          'days left in the month.',
      value: remaining,
    );
  }

  // "What is my savings rate?" / "How much did I save?"
  if (text.contains('sav')) {
    final rate = savingsRate(
      income: context.income,
      spent: context.spentThisMonth,
    );
    final saved = context.income - context.spentThisMonth;
    return CoachAnswer(
      intent: CoachIntent.savingsRate,
      headline: 'You are saving ${(rate * 100).toStringAsFixed(0)} percent '
          'of income.',
      detail: 'That is ${context.money(saved)} kept from '
          '${context.money(context.income)} of income so far this month. '
          'A 20 percent rate is a healthy target.',
      value: rate,
    );
  }

  // "How much did I spend on food (last month)?"
  if (category != null) {
    final month = lastMonth ? context.lastMonth : context.thisMonth;
    final amount = _categoryTotal(month, category);
    final count = month.where((e) => e.category == category).length;
    return CoachAnswer(
      intent: CoachIntent.categorySpend,
      headline: '${context.money(amount)} on ${category.label} '
          '${lastMonth ? 'last' : 'this'} month.',
      detail: count == 0
          ? 'No ${category.label} expenses recorded in that period.'
          : 'Across $count ${count == 1 ? 'expense' : 'expenses'}'
              '${lastMonth ? '' : ', with ${context.daysRemaining} days of the month still to go'}.',
      value: amount,
      category: category,
    );
  }

  // "How much have I spent in total?"
  if (text.contains('spent') ||
      text.contains('spend') ||
      text.contains('total')) {
    final amount = lastMonth ? context.spentLastMonth : context.spentThisMonth;
    return CoachAnswer(
      intent: CoachIntent.totalSpend,
      headline: '${context.money(amount)} spent '
          '${lastMonth ? 'last' : 'this'} month.',
      detail: lastMonth
          ? 'That was the full month total across every category.'
          : 'Against a budget of ${context.money(context.budget)} and '
              'income of ${context.money(context.income)}.',
      value: amount,
    );
  }

  return _unknownAnswer();
}

CoachAnswer _unknownAnswer() {
  return const CoachAnswer(
    intent: CoachIntent.unknown,
    headline: 'I answer questions about your recorded money.',
    detail: 'Ask about a category, your budget, savings, a forecast, '
        'whether you can afford something, or what is safe to spend '
        'per day. Everything is worked out on this device.',
  );
}

double _categoryTotal(List<Expense> expenses, ExpenseCategory category) =>
    expenses
        .where((e) => e.category == category)
        .fold(0, (sum, e) => sum + e.amount);

// ---------------------------------------------------------------------------
// Forecast with confidence band
// ---------------------------------------------------------------------------

class MonthEndForecast {
  const MonthEndForecast({
    required this.spentSoFar,
    required this.projected,
    required this.low,
    required this.high,
    required this.dailyPace,
    required this.daysElapsed,
    required this.daysInMonth,
    required this.budget,
  });

  final double spentSoFar;

  /// Linear projection: current daily pace carried to month end.
  final double projected;

  /// Confidence band around [projected], from how variable daily
  /// spending has been so far. Wider when spending is spiky.
  final double low;
  final double high;

  final double dailyPace;
  final int daysElapsed;
  final int daysInMonth;
  final double budget;

  int get daysRemaining => daysInMonth - daysElapsed;
  bool get overBudget => budget > 0 && projected > budget;
  double get overBudgetBy => projected - budget;
}

/// Projects month end spending with an honest uncertainty band.
///
/// The projection is the daily pace so far carried forward. The band
/// uses the standard deviation of daily totals: steady spenders get
/// a narrow band, spiky spenders a wide one, instead of a single
/// number pretending to be certain.
MonthEndForecast forecastMonthEnd(CoachContext context) {
  final today = context.today;
  final daysInMonth = context.daysInMonth;
  final elapsed = today.day;
  final spent = context.spentThisMonth;
  final pace = elapsed == 0 ? 0.0 : spent / elapsed;
  final projected = pace * daysInMonth;
  final remaining = daysInMonth - elapsed;

  var margin = 0.0;
  if (remaining > 0 && spent > 0) {
    final dailyTotals = List<double>.filled(elapsed, 0);
    for (final expense in context.thisMonth) {
      if (expense.date.day >= 1 && expense.date.day <= elapsed) {
        dailyTotals[expense.date.day - 1] += expense.amount;
      }
    }
    final mean = spent / elapsed;
    var variance = 0.0;
    for (final dayTotal in dailyTotals) {
      variance += (dayTotal - mean) * (dayTotal - mean);
    }
    variance /= elapsed;
    final deviation = math.sqrt(variance);
    // 1.28 standard deviations of the remaining-days sum, roughly an
    // 80 percent band. Perfectly even spending still earns a small
    // band, because the future is never perfectly even.
    margin = deviation == 0
        ? projected * 0.10
        : 1.28 * deviation * math.sqrt(remaining);
  }

  return MonthEndForecast(
    spentSoFar: spent,
    projected: projected,
    low: math.max(spent, projected - margin),
    high: projected + margin,
    dailyPace: pace,
    daysElapsed: elapsed,
    daysInMonth: daysInMonth,
    budget: context.budget,
  );
}

// ---------------------------------------------------------------------------
// Safe to spend and affordability
// ---------------------------------------------------------------------------

class SafeToSpend {
  const SafeToSpend({
    required this.discretionary,
    required this.perDay,
    required this.perWeek,
    required this.daysRemaining,
    required this.upcomingRecurring,
  });

  /// Budget left after spending so far and recurring charges still
  /// due this month. Can be negative when the month is over budget.
  final double discretionary;

  /// [discretionary] spread over the days left, never below zero.
  final double perDay;
  final double perWeek;
  final int daysRemaining;

  /// Recurring charges still due later this month.
  final double upcomingRecurring;
}

/// Recurring charges that have not landed yet this month.
double upcomingRecurringTotal(CoachContext context) {
  return context.recurringCharges
      .where((charge) => charge.dayOfMonth > context.today.day)
      .fold(0, (sum, charge) => sum + charge.amount);
}

/// The daily amount that keeps the month inside budget, after
/// reserving money for recurring charges still to come. This is the
/// number people actually ask a finance coach for.
SafeToSpend safeToSpend(CoachContext context) {
  final upcoming = upcomingRecurringTotal(context);
  final discretionary = context.budget - context.spentThisMonth - upcoming;
  final days = context.daysRemaining;
  final perDay = discretionary <= 0 ? 0.0 : discretionary / days;
  return SafeToSpend(
    discretionary: discretionary,
    perDay: perDay,
    perWeek: discretionary <= 0 ? 0 : math.min(discretionary, perDay * 7),
    daysRemaining: days,
    upcomingRecurring: upcoming,
  );
}

enum AffordabilityVerdict { comfortable, tight, no }

class Affordability {
  const Affordability({
    required this.amount,
    required this.verdict,
    required this.remainingAfter,
    required this.safePerDayAfter,
  });

  final double amount;
  final AffordabilityVerdict verdict;

  /// Discretionary budget left after the purchase.
  final double remainingAfter;
  final double safePerDayAfter;

  bool get affordable => verdict != AffordabilityVerdict.no;
}

/// Weighs a possible purchase against the budget that is genuinely
/// free: what remains after spending so far and recurring charges
/// still due. Keeping a 10 percent of budget buffer counts as
/// comfortable; landing exactly on zero counts as tight.
Affordability checkAffordability(CoachContext context, double amount) {
  final safe = safeToSpend(context);
  final remainingAfter = safe.discretionary - amount;
  final verdict = amount <= 0
      ? AffordabilityVerdict.comfortable
      : remainingAfter < 0
          ? AffordabilityVerdict.no
          : remainingAfter >= context.budget * 0.10
              ? AffordabilityVerdict.comfortable
              : AffordabilityVerdict.tight;
  return Affordability(
    amount: amount,
    verdict: verdict,
    remainingAfter: remainingAfter,
    safePerDayAfter: remainingAfter <= 0
        ? 0
        : remainingAfter / context.daysRemaining,
  );
}

// ---------------------------------------------------------------------------
// Recurring burden
// ---------------------------------------------------------------------------

enum BurdenLevel { light, moderate, heavy }

class RecurringBurden {
  const RecurringBurden({
    required this.monthlyTotal,
    required this.annualTotal,
    required this.incomeShare,
    required this.budgetShare,
    required this.level,
    required this.chargeCount,
  });

  final double monthlyTotal;
  final double annualTotal;

  /// Fraction of income committed before the month even starts.
  final double incomeShare;
  final double budgetShare;
  final BurdenLevel level;
  final int chargeCount;
}

/// How heavy subscriptions and recurring bills sit on the month.
/// Under 10 percent of income is light, 10 to 20 moderate, above 20
/// heavy: the point where cancelling one charge moves the budget.
RecurringBurden recurringBurden(CoachContext context) {
  final monthly = context.recurringMonthlyTotal;
  final incomeShare = context.income <= 0 ? 0.0 : monthly / context.income;
  final level = incomeShare > 0.20
      ? BurdenLevel.heavy
      : incomeShare >= 0.10
          ? BurdenLevel.moderate
          : BurdenLevel.light;
  return RecurringBurden(
    monthlyTotal: monthly,
    annualTotal: monthly * 12,
    incomeShare: incomeShare,
    budgetShare: context.budget <= 0 ? 0 : monthly / context.budget,
    level: level,
    chargeCount: context.recurringCharges.length,
  );
}

// ---------------------------------------------------------------------------
// Anomaly detection
// ---------------------------------------------------------------------------

enum AnomalyKind { categorySpike, largeExpense }

class SpendingAnomaly {
  const SpendingAnomaly({
    required this.kind,
    required this.message,
    required this.ratio,
    required this.currentValue,
    required this.baselineValue,
    this.category,
    this.expense,
  });

  final AnomalyKind kind;
  final String message;

  /// How many times the baseline the current value is.
  final double ratio;
  final double currentValue;
  final double baselineValue;
  final ExpenseCategory? category;
  final Expense? expense;
}

double _median(List<double> values) {
  if (values.isEmpty) return 0;
  final sorted = [...values]..sort();
  final middle = sorted.length ~/ 2;
  return sorted.length.isOdd
      ? sorted[middle]
      : (sorted[middle - 1] + sorted[middle]) / 2;
}

/// Flags spending that breaks the user's own pattern:
///
/// * a category running at 1.5x or more of last month, and
/// * a single expense at 3x or more of the median expense.
///
/// [minDelta] keeps tiny amounts from crying wolf. Results are
/// ranked by ratio, strongest break first.
List<SpendingAnomaly> detectAnomalies(
  CoachContext context, {
  double minDelta = 500,
}) {
  final anomalies = <SpendingAnomaly>[];
  final current = totalsByCategory(context.thisMonth);
  final previous = totalsByCategory(context.lastMonth);

  for (final category in ExpenseCategory.values) {
    final now = current[category] ?? 0;
    final before = previous[category] ?? 0;
    if (before > 0 && now >= before * 1.5 && now - before >= minDelta) {
      anomalies.add(
        SpendingAnomaly(
          kind: AnomalyKind.categorySpike,
          category: category,
          currentValue: now,
          baselineValue: before,
          ratio: now / before,
          message: '${category.label} is running at '
              '${(now / before).toStringAsFixed(1)}x last month: '
              '${context.money(now)} against ${context.money(before)}.',
        ),
      );
    }
  }

  if (context.expenses.length >= 5) {
    final median = _median([for (final e in context.expenses) e.amount]);
    if (median > 0) {
      for (final expense in context.thisMonth) {
        if (expense.amount >= median * 3 && expense.amount >= minDelta) {
          anomalies.add(
            SpendingAnomaly(
              kind: AnomalyKind.largeExpense,
              category: expense.category,
              expense: expense,
              currentValue: expense.amount,
              baselineValue: median,
              ratio: expense.amount / median,
              message: '${expense.title} at ${context.money(expense.amount)} '
                  'is ${(expense.amount / median).toStringAsFixed(1)}x your '
                  'typical expense of ${context.money(median)}.',
            ),
          );
        }
      }
    }
  }

  anomalies.sort((a, b) => b.ratio.compareTo(a.ratio));
  return anomalies;
}

// ---------------------------------------------------------------------------
// Financial health score
// ---------------------------------------------------------------------------

class HealthScore {
  const HealthScore({
    required this.score,
    required this.grade,
    required this.savingsPoints,
    required this.budgetPoints,
    required this.recurringPoints,
    required this.stabilityPoints,
  });

  /// 0 to 100.
  final int score;
  final String grade;

  /// Component points, so the UI can explain the score instead of
  /// presenting a mystery number: savings of 40, budget pace of 35,
  /// recurring burden of 15, spending stability of 10.
  final double savingsPoints;
  final double budgetPoints;
  final double recurringPoints;
  final double stabilityPoints;
}

/// A transparent 0 to 100 health score. Every component is a simple
/// rule over recorded data, and the breakdown is returned alongside
/// the total so the score can always be explained.
HealthScore financialHealthScore(CoachContext context) {
  // Savings rate, 40 points: a 30 percent rate earns full marks.
  final double savingsPoints;
  if (context.income <= 0) {
    savingsPoints = 20;
  } else {
    final rate = savingsRate(
      income: context.income,
      spent: context.spentThisMonth,
    );
    savingsPoints = (rate / 0.30).clamp(0, 1).toDouble() * 40;
  }

  // Budget pace, 35 points: full marks while the forecast stays at
  // or under 85 percent of budget, zero at 115 percent.
  final double budgetPoints;
  if (context.budget <= 0) {
    budgetPoints = 17.5;
  } else {
    final forecastFraction = forecastMonthEnd(context).projected /
        context.budget;
    budgetPoints = forecastFraction <= 0.85
        ? 35
        : forecastFraction >= 1.15
            ? 0
            : 35 * (1.15 - forecastFraction) / 0.30;
  }

  // Recurring burden, 15 points: full marks at or under 10 percent
  // of income, zero at 30 percent.
  final burden = recurringBurden(context);
  final double recurringPoints;
  if (context.income <= 0) {
    recurringPoints = 7.5;
  } else if (burden.incomeShare <= 0.10) {
    recurringPoints = 15;
  } else if (burden.incomeShare >= 0.30) {
    recurringPoints = 0;
  } else {
    recurringPoints = 15 * (0.30 - burden.incomeShare) / 0.20;
  }

  // Stability, 10 points: each anomaly costs 3.
  final anomalies = detectAnomalies(context);
  final stabilityPoints =
      (10 - anomalies.length * 3).clamp(0, 10).toDouble();

  final total =
      savingsPoints + budgetPoints + recurringPoints + stabilityPoints;
  final score = total.round().clamp(0, 100);
  final grade = score >= 80
      ? 'Excellent'
      : score >= 65
          ? 'Healthy'
          : score >= 50
              ? 'Fair'
              : score >= 35
                  ? 'At risk'
                  : 'Critical';

  return HealthScore(
    score: score,
    grade: grade,
    savingsPoints: savingsPoints,
    budgetPoints: budgetPoints,
    recurringPoints: recurringPoints,
    stabilityPoints: stabilityPoints,
  );
}

// ---------------------------------------------------------------------------
// Ranked insight cards
// ---------------------------------------------------------------------------

enum InsightSeverity { positive, info, warning, critical }

class CoachInsight {
  const CoachInsight({
    required this.id,
    required this.severity,
    required this.title,
    required this.message,
    required this.priority,
  });

  final String id;
  final InsightSeverity severity;
  final String title;
  final String message;

  /// Higher sorts first. Risks outrank praise, always.
  final double priority;
}

/// Builds the coach insight feed: budget risk first, then anomalies,
/// then habits worth keeping. Ranked, capped at [limit], and every
/// card is derived from recorded data only.
List<CoachInsight> generateInsights(CoachContext context, {int limit = 6}) {
  final insights = <CoachInsight>[];
  final spent = context.spentThisMonth;
  final forecast = forecastMonthEnd(context);
  final safe = safeToSpend(context);
  final burden = recurringBurden(context);
  final anomalies = detectAnomalies(context);
  final rate = savingsRate(income: context.income, spent: spent);

  if (context.thisMonth.isEmpty) {
    return const [
      CoachInsight(
        id: 'empty',
        severity: InsightSeverity.info,
        title: 'Your coach is ready',
        message: 'Record your first expense this month and I will start '
            'spotting patterns, forecasting month end, and answering '
            'questions about your money.',
        priority: 10,
      ),
    ];
  }

  if (context.budget > 0 && spent > context.budget) {
    insights.add(
      CoachInsight(
        id: 'budget-exceeded',
        severity: InsightSeverity.critical,
        title: 'Budget exceeded',
        message: 'Spending is ${context.money(spent - context.budget)} over '
            'the ${context.money(context.budget)} budget with '
            '${context.daysRemaining} days still to go.',
        priority: 100 + (spent / context.budget - 1) * 50,
      ),
    );
  } else if (forecast.overBudget) {
    insights.add(
      CoachInsight(
        id: 'forecast-over',
        severity: InsightSeverity.warning,
        title: 'Pace breaks the budget',
        message: 'At ${context.money(forecast.dailyPace)} per day, month '
            'end lands near ${context.money(forecast.projected)}, about '
            '${context.money(forecast.overBudgetBy)} over budget. '
            'Holding to ${context.money(safe.perDay)} per day fixes it.',
        priority: 80,
      ),
    );
  } else if (context.budget > 0 && spent / context.budget >= 0.8) {
    insights.add(
      CoachInsight(
        id: 'budget-warning',
        severity: InsightSeverity.warning,
        title: 'Close to the budget limit',
        message: '${(spent / context.budget * 100).toStringAsFixed(0)} '
            'percent of the budget is used with ${context.daysRemaining} '
            'days left. Safe pace: ${context.money(safe.perDay)} per day.',
        priority: 70,
      ),
    );
  }

  if (safe.discretionary <= 0 &&
      context.budget > 0 &&
      spent <= context.budget) {
    insights.add(
      CoachInsight(
        id: 'recurring-squeeze',
        severity: InsightSeverity.warning,
        title: 'Recurring charges use the rest',
        message: 'Upcoming recurring charges of '
            '${context.money(safe.upcomingRecurring)} claim everything '
            'left in the budget. New discretionary spending needs a '
            'trade-off this month.',
        priority: 75,
      ),
    );
  }

  for (final anomaly in anomalies.take(2)) {
    insights.add(
      CoachInsight(
        id: 'anomaly-${anomaly.kind.name}-${anomaly.category?.name}',
        severity: anomaly.kind == AnomalyKind.categorySpike
            ? InsightSeverity.warning
            : InsightSeverity.info,
        title: anomaly.kind == AnomalyKind.categorySpike
            ? '${anomaly.category!.label} spike'
            : 'Unusually large expense',
        message: anomaly.message,
        priority: 55 + math.min(anomaly.ratio, 5) * 2,
      ),
    );
  }

  if (burden.level == BurdenLevel.heavy) {
    insights.add(
      CoachInsight(
        id: 'recurring-heavy',
        severity: InsightSeverity.warning,
        title: 'Subscriptions weigh heavy',
        message: 'Recurring charges commit '
            '${context.money(burden.monthlyTotal)} every month, '
            '${(burden.incomeShare * 100).toStringAsFixed(0)} percent of '
            'income and ${context.money(burden.annualTotal)} a year. '
            'Cancelling one charge moves the whole budget.',
        priority: 65,
      ),
    );
  }

  if (context.income > 0 && rate < 0) {
    insights.add(
      CoachInsight(
        id: 'savings-negative',
        severity: InsightSeverity.critical,
        title: 'Spending passes income',
        message: 'This month spends ${context.money(-rate * context.income)} '
            'more than income brings in. The forecast and safe-to-spend '
            'numbers above show the fastest way back.',
        priority: 90,
      ),
    );
  } else if (context.income > 0 && rate < 0.10) {
    insights.add(
      CoachInsight(
        id: 'savings-thin',
        severity: InsightSeverity.warning,
        title: 'Savings cushion is thin',
        message: 'Only ${(rate * 100).toStringAsFixed(0)} percent of income '
            'is being kept. Lifting that toward 20 percent builds the '
            'emergency fund far faster.',
        priority: 50,
      ),
    );
  } else if (context.income > 0 && rate >= 0.20) {
    insights.add(
      CoachInsight(
        id: 'savings-strong',
        severity: InsightSeverity.positive,
        title: 'Savings habit is strong',
        message: 'Keeping ${(rate * 100).toStringAsFixed(0)} percent of '
            'income beats the healthy 20 percent target. Goals will feel '
            'this pace.',
        priority: 30,
      ),
    );
  }

  final shares = categoryShares(context.thisMonth);
  if (shares.isNotEmpty && shares.first.value >= 0.40) {
    insights.add(
      CoachInsight(
        id: 'category-concentration',
        severity: InsightSeverity.info,
        title: '${shares.first.key.label} dominates',
        message: '${shares.first.key.label} takes '
            '${(shares.first.value * 100).toStringAsFixed(0)} percent of '
            'all spending this month. Small trims there beat cuts '
            'everywhere else.',
        priority: 40,
      ),
    );
  }

  if (!forecast.overBudget &&
      context.budget > 0 &&
      spent <= context.budget &&
      rate >= 0.20) {
    insights.add(
      CoachInsight(
        id: 'on-track',
        severity: InsightSeverity.positive,
        title: 'On track this month',
        message: 'Forecast ${context.money(forecast.projected)} against a '
            '${context.money(context.budget)} budget, with '
            '${context.money(safe.perDay)} per day still safe to spend.',
        priority: 25,
      ),
    );
  }

  if (burden.level == BurdenLevel.light && burden.chargeCount > 0) {
    insights.add(
      CoachInsight(
        id: 'recurring-light',
        severity: InsightSeverity.positive,
        title: 'Recurring load is light',
        message: '${burden.chargeCount} recurring charges total '
            '${context.money(burden.monthlyTotal)} a month, only '
            '${(burden.incomeShare * 100).toStringAsFixed(0)} percent of '
            'income. Most of the month stays flexible.',
        priority: 20,
      ),
    );
  }

  insights.sort((a, b) => b.priority.compareTo(a.priority));
  return insights.take(limit).toList();
}
