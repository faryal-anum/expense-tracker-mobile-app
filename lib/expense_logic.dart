/// Pure Dart money logic for the Expense Tracker app.
///
/// Kept free of Flutter imports so every calculation can be unit
/// tested without a widget tree.
library;

enum ExpenseCategory {
  food,
  transport,
  shopping,
  bills,
  health,
  education,
  entertainment,
  other,
}

extension ExpenseCategoryLabel on ExpenseCategory {
  String get label => switch (this) {
        ExpenseCategory.food => 'Food',
        ExpenseCategory.transport => 'Transport',
        ExpenseCategory.shopping => 'Shopping',
        ExpenseCategory.bills => 'Bills',
        ExpenseCategory.health => 'Health',
        ExpenseCategory.education => 'Education',
        ExpenseCategory.entertainment => 'Entertainment',
        ExpenseCategory.other => 'Other',
      };
}

class Expense {
  const Expense({
    required this.id,
    required this.title,
    required this.amount,
    required this.category,
    required this.date,
  });

  final String id;
  final String title;
  final double amount;
  final ExpenseCategory category;
  final DateTime date;
}

enum BudgetAlert { ok, warning, exceeded }

class MonthlySummary {
  const MonthlySummary({
    required this.totalSpent,
    required this.income,
    required this.budget,
    required this.byCategory,
    required this.expenseCount,
  });

  final double totalSpent;
  final double income;
  final double budget;
  final Map<ExpenseCategory, double> byCategory;
  final int expenseCount;

  double get remainingBudget => budget - totalSpent;
  double get budgetUsedFraction => budget <= 0 ? 0 : totalSpent / budget;
  double get savings => income - totalSpent;
}

bool _inMonth(DateTime date, int year, int month) =>
    date.year == year && date.month == month;

List<Expense> expensesInMonth(List<Expense> expenses, int year, int month) {
  return expenses.where((e) => _inMonth(e.date, year, month)).toList()
    ..sort((a, b) => b.date.compareTo(a.date));
}

double totalSpent(List<Expense> expenses) =>
    expenses.fold(0, (sum, e) => sum + e.amount);

Map<ExpenseCategory, double> totalsByCategory(List<Expense> expenses) {
  final totals = <ExpenseCategory, double>{};
  for (final expense in expenses) {
    totals[expense.category] =
        (totals[expense.category] ?? 0) + expense.amount;
  }
  return totals;
}

/// Share of spending per category, from 0.0 to 1.0, largest first.
List<MapEntry<ExpenseCategory, double>> categoryShares(
  List<Expense> expenses,
) {
  final total = totalSpent(expenses);
  if (total <= 0) return const [];
  final shares = totalsByCategory(expenses)
      .entries
      .map((e) => MapEntry(e.key, e.value / total))
      .toList()
    ..sort((a, b) => b.value.compareTo(a.value));
  return shares;
}

ExpenseCategory? topCategory(List<Expense> expenses) {
  final shares = categoryShares(expenses);
  return shares.isEmpty ? null : shares.first.key;
}

MonthlySummary monthlySummary(
  List<Expense> expenses, {
  required int year,
  required int month,
  required double income,
  required double budget,
}) {
  final monthExpenses = expensesInMonth(expenses, year, month);
  return MonthlySummary(
    totalSpent: totalSpent(monthExpenses),
    income: income,
    budget: budget,
    byCategory: totalsByCategory(monthExpenses),
    expenseCount: monthExpenses.length,
  );
}

/// Fraction of income saved. Negative when spending exceeds income.
double savingsRate({required double income, required double spent}) {
  if (income <= 0) return 0;
  return (income - spent) / income;
}

/// Warning from 80 percent of budget, exceeded above 100 percent.
BudgetAlert budgetAlert({required double spent, required double budget}) {
  if (budget <= 0) return BudgetAlert.ok;
  final fraction = spent / budget;
  if (fraction > 1) return BudgetAlert.exceeded;
  if (fraction >= 0.8) return BudgetAlert.warning;
  return BudgetAlert.ok;
}

double dailyAverage(List<Expense> expenses, int year, int month) {
  final daysInMonth = DateTime(year, month + 1, 0).day;
  return totalSpent(expensesInMonth(expenses, year, month)) / daysInMonth;
}

/// Simple linear projection of month end spending from spending so far.
double projectedMonthEnd(
  List<Expense> expenses, {
  required DateTime today,
}) {
  final spent =
      totalSpent(expensesInMonth(expenses, today.year, today.month));
  if (today.day == 0) return spent;
  final daysInMonth = DateTime(today.year, today.month + 1, 0).day;
  return spent / today.day * daysInMonth;
}
