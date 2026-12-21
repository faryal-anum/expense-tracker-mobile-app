import 'package:flutter/material.dart';

import '../expense_logic.dart';
import '../services/finance_store.dart';
import '../theme/app_theme.dart';
import '../widgets/charts.dart';
import '../widgets/common.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, required this.store, required this.onOpenTransactions});

  final FinanceStore store;
  final VoidCallback onOpenTransactions;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final summary = store.summary;
        final alertColor = switch (store.alert) {
          BudgetAlert.ok => AppColors.emerald,
          BudgetAlert.warning => AppColors.gold,
          BudgetAlert.exceeded => AppColors.coral,
        };
        final alertText = switch (store.alert) {
          BudgetAlert.ok => 'On track',
          BudgetAlert.warning => 'Close to budget limit',
          BudgetAlert.exceeded => 'Budget exceeded',
        };
        final now = DateTime.now();
        final recent = expensesInMonth(store.expenses, now.year, now.month).take(4);

        return ListView(
          padding: const EdgeInsets.fromLTRB(AppSpacing.page, 12, AppSpacing.page, 32),
          children: [
            GradientHeader(
              title: store.money(store.totalBalance),
              subtitle: 'Total balance across ${store.accounts.length} accounts. '
                  'Spent ${store.money(summary.totalSpent)} this month, '
                  '${store.money(summary.remainingBudget)} of budget remaining.',
              trailing: ProgressRing(
                fraction: summary.budgetUsedFraction,
                label: 'of budget',
                size: 104,
                color: alertColor,
              ),
            ),
            const SizedBox(height: 14),
            Align(
              alignment: Alignment.centerLeft,
              child: Chip(
                avatar: Icon(Icons.insights_outlined, size: 18, color: alertColor),
                label: Text(alertText),
                backgroundColor: alertColor.withValues(alpha: 0.14),
                labelStyle: TextStyle(color: alertColor, fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(height: AppSpacing.sectionGap),
            Row(
              children: [
                Expanded(
                  child: StatCard(
                    icon: Icons.trending_down_outlined,
                    value: store.money(summary.totalSpent),
                    label: 'Spent this month',
                    color: AppColors.coral,
                  ),
                ),
                const SizedBox(width: AppSpacing.gap),
                Expanded(
                  child: StatCard(
                    icon: Icons.savings_outlined,
                    value: store.money(summary.savings),
                    label: 'Saved this month',
                    color: AppColors.emerald,
                  ),
                ),
                const SizedBox(width: AppSpacing.gap),
                Expanded(
                  child: StatCard(
                    icon: Icons.percent_outlined,
                    value: '${(savingsRate(income: store.income, spent: summary.totalSpent) * 100).toStringAsFixed(0)}%',
                    label: 'Savings rate',
                    color: AppColors.gold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sectionGap),
            const SectionHeader(title: 'Accounts and wallets'),
            const SizedBox(height: 10),
            SizedBox(
              height: 132,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: store.accounts.length,
                separatorBuilder: (context, index) => const SizedBox(width: 12),
                itemBuilder: (context, index) {
                  final account = store.accounts[index];
                  return Container(
                    width: 210,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          account.color.withValues(alpha: 0.85),
                          account.color.withValues(alpha: 0.45),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(account.icon, color: Colors.white),
                        const Spacer(),
                        Text(
                          store.money(account.balance),
                          style: Theme.of(context)
                              .textTheme
                              .titleLarge
                              ?.copyWith(color: Colors.white),
                        ),
                        Text(
                          '${account.name} · ${account.type}',
                          style: const TextStyle(color: Colors.white70),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: AppSpacing.sectionGap),
            SectionHeader(
              title: 'Recent transactions',
              actionLabel: 'View all',
              onAction: onOpenTransactions,
            ),
            const SizedBox(height: 10),
            if (recent.isEmpty)
              const EmptyState(
                icon: Icons.receipt_long_outlined,
                title: 'No transactions yet',
                message: 'Add your first expense and it will appear here instantly.',
              )
            else
              for (final expense in recent)
                Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: store
                          .colorForCategory(expense.category)
                          .withValues(alpha: 0.16),
                      child: Icon(
                        store.iconForCategory(expense.category),
                        color: store.colorForCategory(expense.category),
                        size: 20,
                      ),
                    ),
                    title: Text(expense.title),
                    subtitle: Text(expense.category.label),
                    trailing: Text(
                      '- ${store.money(expense.amount)}',
                      style: const TextStyle(
                        color: AppColors.coral,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
          ],
        );
      },
    );
  }
}
