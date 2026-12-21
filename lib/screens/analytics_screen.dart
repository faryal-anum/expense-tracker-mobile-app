import 'package:flutter/material.dart';

import '../expense_logic.dart';
import '../services/finance_store.dart';
import '../theme/app_theme.dart';
import '../widgets/charts.dart';
import '../widgets/common.dart';

class AnalyticsScreen extends StatelessWidget {
  const AnalyticsScreen({super.key, required this.store});

  final FinanceStore store;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final now = DateTime.now();
        final monthExpenses = expensesInMonth(store.expenses, now.year, now.month);
        final shares = categoryShares(monthExpenses);
        final segments = [
          for (final share in shares)
            ChartSegment(
              label: share.key.label,
              value: store.spentInCategory(share.key),
              color: store.colorForCategory(share.key),
            ),
        ];
        final trend = store.sixMonthTrend;
        const monthLabels = ['Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

        return ListView(
          padding: const EdgeInsets.fromLTRB(AppSpacing.page, 12, AppSpacing.page, 32),
          children: [
            const SectionHeader(title: 'Analytics'),
            const SizedBox(height: 4),
            Text(
              'Where the money goes, and where it is heading.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Spending by category',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 16),
                    if (segments.isEmpty)
                      const EmptyState(
                        icon: Icons.pie_chart_outline,
                        title: 'No spending yet',
                        message: 'Record an expense to see the category breakdown.',
                      )
                    else
                      Row(
                        children: [
                          DonutChart(
                            segments: segments,
                            centerLabel: '${store.money(store.summary.totalSpent)}\nspent',
                          ),
                          const SizedBox(width: 20),
                          Expanded(
                            child: Column(
                              children: [
                                for (var i = 0; i < segments.length; i++)
                                  LegendRow(
                                    color: segments[i].color,
                                    label: segments[i].label,
                                    value:
                                        '${(shares[i].value * 100).toStringAsFixed(0)}%',
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.gap),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Monthly spending, last six months',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 16),
                    BarChart(
                      values: trend,
                      labels: monthLabels,
                      color: AppColors.emerald,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.gap),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Spending momentum',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 16),
                    LineChart(values: trend, color: AppColors.gold),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sectionGap),
            const SectionHeader(title: 'Budgets by category'),
            const SizedBox(height: 10),
            for (final budget in store.categoryBudgets)
              Builder(
                builder: (context) {
                  final spent = store.spentInCategory(budget.category);
                  final fraction = budget.limit <= 0
                      ? 0.0
                      : (spent / budget.limit).clamp(0, 1).toDouble();
                  final over = spent > budget.limit;
                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(budget.category.label),
                              Text(
                                '${store.money(spent)} of ${store.money(budget.limit)}',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: over ? AppColors.coral : null,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          LinearProgressIndicator(
                            value: fraction,
                            minHeight: 9,
                            borderRadius: BorderRadius.circular(99),
                            color: over
                                ? AppColors.coral
                                : store.colorForCategory(budget.category),
                            backgroundColor: store
                                .colorForCategory(budget.category)
                                .withValues(alpha: 0.14),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            const SizedBox(height: AppSpacing.sectionGap),
            const SectionHeader(title: 'Smart insights'),
            const SizedBox(height: 10),
            for (final insight in store.insights)
              Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: const Icon(Icons.auto_awesome, color: AppColors.gold),
                  title: Text(insight),
                ),
              ),
          ],
        );
      },
    );
  }
}
