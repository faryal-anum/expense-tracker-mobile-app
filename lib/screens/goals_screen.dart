import 'package:flutter/material.dart';

import '../services/finance_store.dart';
import '../theme/app_theme.dart';
import '../widgets/charts.dart';
import '../widgets/common.dart';

class GoalsScreen extends StatelessWidget {
  const GoalsScreen({super.key, required this.store});

  final FinanceStore store;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final totalSaved = store.goals.fold<double>(0, (s, g) => s + g.saved);
        final totalTarget = store.goals.fold<double>(0, (s, g) => s + g.target);

        return ListView(
          padding: const EdgeInsets.fromLTRB(AppSpacing.page, 12, AppSpacing.page, 32),
          children: [
            GradientHeader(
              title: store.money(totalSaved),
              subtitle: 'Saved towards ${store.goals.length} goals '
                  'worth ${store.money(totalTarget)} in total.',
              trailing: ProgressRing(
                fraction: totalTarget <= 0 ? 0 : totalSaved / totalTarget,
                label: 'funded',
                size: 104,
                color: AppColors.emerald,
              ),
            ),
            const SizedBox(height: AppSpacing.sectionGap),
            const SectionHeader(title: 'Savings goals'),
            const SizedBox(height: 10),
            for (final goal in store.goals)
              Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: goal.color.withValues(alpha: 0.16),
                            child: Icon(goal.icon, color: goal.color, size: 20),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              goal.title,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                          Chip(label: Text('${goal.daysLeft} days left')),
                        ],
                      ),
                      const SizedBox(height: 14),
                      LinearProgressIndicator(
                        value: goal.fraction,
                        minHeight: 10,
                        borderRadius: BorderRadius.circular(99),
                        color: goal.color,
                        backgroundColor: goal.color.withValues(alpha: 0.14),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '${store.money(goal.saved)} saved of '
                        '${store.money(goal.target)} · '
                        '${store.money(goal.remaining)} to go',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: AppSpacing.sectionGap),
            const SectionHeader(title: 'Monthly budget health'),
            const SizedBox(height: 10),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Budget used: '
                      '${(store.summary.budgetUsedFraction * 100).toStringAsFixed(0)} percent',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 12),
                    LinearProgressIndicator(
                      value: store.summary.budgetUsedFraction
                          .clamp(0, 1)
                          .toDouble(),
                      minHeight: 10,
                      borderRadius: BorderRadius.circular(99),
                      color: AppColors.emerald,
                      backgroundColor: AppColors.emerald.withValues(alpha: 0.14),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Protecting the remaining '
                      '${store.money(store.summary.remainingBudget)} keeps '
                      'every goal on schedule this month.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
