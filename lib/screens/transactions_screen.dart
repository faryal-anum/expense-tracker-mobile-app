import 'package:flutter/material.dart';

import '../expense_logic.dart';
import '../services/finance_store.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key, required this.store});

  final FinanceStore store;

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  ExpenseCategory? _filter;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final now = DateTime.now();
        var items = expensesInMonth(store.expenses, now.year, now.month);
        if (_filter != null) {
          items = items.where((e) => e.category == _filter).toList();
        }
        if (_query.isNotEmpty) {
          items = items
              .where((e) => e.title.toLowerCase().contains(_query.toLowerCase()))
              .toList();
        }

        return Scaffold(
          body: ListView(
            padding: const EdgeInsets.fromLTRB(AppSpacing.page, 12, AppSpacing.page, 96),
            children: [
              const SectionHeader(title: 'Transactions'),
              const SizedBox(height: 12),
              TextField(
                decoration: const InputDecoration(
                  hintText: 'Search transactions',
                  prefixIcon: Icon(Icons.search),
                ),
                onChanged: (value) => setState(() => _query = value),
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    ChoiceChip(
                      label: const Text('All'),
                      selected: _filter == null,
                      onSelected: (_) => setState(() => _filter = null),
                    ),
                    const SizedBox(width: 8),
                    for (final category in ExpenseCategory.values) ...[
                      ChoiceChip(
                        label: Text(category.label),
                        selected: _filter == category,
                        onSelected: (_) => setState(() => _filter = category),
                      ),
                      const SizedBox(width: 8),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (items.isEmpty)
                const EmptyState(
                  icon: Icons.search_off_outlined,
                  title: 'Nothing matches',
                  message: 'Try a different search or category filter.',
                )
              else
                for (final expense in items)
                  Dismissible(
                    key: ValueKey(expense.id),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 20),
                      decoration: BoxDecoration(
                        color: AppColors.coral.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Icon(Icons.delete_outline, color: AppColors.coral),
                    ),
                    onDismissed: (_) => store.removeExpense(expense.id),
                    child: Card(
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
                        subtitle: Text(
                          '${expense.category.label} · '
                          '${expense.date.day}/${expense.date.month}/${expense.date.year}',
                        ),
                        trailing: Text(
                          '- ${store.money(expense.amount)}',
                          style: const TextStyle(
                            color: AppColors.coral,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
              const SizedBox(height: AppSpacing.sectionGap),
              const SectionHeader(title: 'Recurring expenses'),
              const SizedBox(height: 10),
              for (final recurring in store.recurring)
                Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    leading: const Icon(Icons.autorenew_outlined, color: AppColors.emerald),
                    title: Text(recurring.title),
                    subtitle: Text(
                      '${recurring.scheduleLabel} · ${recurring.category.label}',
                    ),
                    trailing: Text(
                      store.money(recurring.amount),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _showAddExpense(context),
            backgroundColor: AppColors.emerald,
            foregroundColor: AppColors.ink,
            icon: const Icon(Icons.add),
            label: const Text('Add expense'),
          ),
        );
      },
    );
  }

  Future<void> _showAddExpense(BuildContext context) async {
    final store = widget.store;
    final titleController = TextEditingController();
    final amountController = TextEditingController();
    var category = ExpenseCategory.food;

    final created = await showModalBottomSheet<Expense>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                24, 24, 24, MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'New expense',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: titleController,
                    decoration: const InputDecoration(
                      labelText: 'Title',
                      hintText: 'e.g. Weekly groceries',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: amountController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Amount (${store.currencySymbol})',
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<ExpenseCategory>(
                    value: category,
                    decoration: const InputDecoration(labelText: 'Category'),
                    items: [
                      for (final value in ExpenseCategory.values)
                        DropdownMenuItem(value: value, child: Text(value.label)),
                    ],
                    onChanged: (value) {
                      if (value != null) setSheetState(() => category = value);
                    },
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () {
                        final amount = double.tryParse(amountController.text);
                        if (titleController.text.trim().isEmpty ||
                            amount == null ||
                            amount <= 0) {
                          return;
                        }
                        Navigator.pop(
                          context,
                          Expense(
                            id: DateTime.now().microsecondsSinceEpoch.toString(),
                            title: titleController.text.trim(),
                            amount: amount,
                            category: category,
                            date: DateTime.now(),
                          ),
                        );
                      },
                      child: const Text('Save expense'),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    if (created != null) store.addExpense(created);
  }
}
