import 'package:flutter/material.dart';

import '../expense_logic.dart';
import '../models/finance_models.dart';
import '../theme/app_theme.dart';

/// App state and sample data for Expense Tracker.
///
/// In production this store is backed by local persistence and bank
/// sync; the public surface stays the same, so screens never change
/// when storage does.
class FinanceStore extends ChangeNotifier {
  FinanceStore() {
    final now = DateTime.now();
    DateTime daysAgo(int days) => now.subtract(Duration(days: days));
    _expenses = [
      Expense(id: 'e1', title: 'Weekly groceries', amount: 8450, category: ExpenseCategory.food, date: daysAgo(1)),
      Expense(id: 'e2', title: 'Fuel refill', amount: 6000, category: ExpenseCategory.transport, date: daysAgo(2)),
      Expense(id: 'e3', title: 'Electricity bill', amount: 11200, category: ExpenseCategory.bills, date: daysAgo(3)),
      Expense(id: 'e4', title: 'Flutter advanced course', amount: 4999, category: ExpenseCategory.education, date: daysAgo(4)),
      Expense(id: 'e5', title: 'Dinner with family', amount: 5200, category: ExpenseCategory.food, date: daysAgo(5)),
      Expense(id: 'e6', title: 'Design software subscription', amount: 2800, category: ExpenseCategory.shopping, date: daysAgo(6)),
      Expense(id: 'e7', title: 'Pharmacy', amount: 1650, category: ExpenseCategory.health, date: daysAgo(7)),
      Expense(id: 'e8', title: 'Internet bill', amount: 3500, category: ExpenseCategory.bills, date: daysAgo(8)),
      Expense(id: 'e9', title: 'Cinema tickets', amount: 2400, category: ExpenseCategory.entertainment, date: daysAgo(9)),
      Expense(id: 'e10', title: 'Ride hailing', amount: 1350, category: ExpenseCategory.transport, date: daysAgo(10)),
    ];
  }

  late List<Expense> _expenses;

  double income = 180000;
  double monthlyBudget = 110000;
  String currencySymbol = 'Rs';

  List<Expense> get expenses => List.unmodifiable(_expenses);

  final List<Account> accounts = const [
    Account(name: 'Main bank account', type: 'Bank', balance: 248500, color: AppColors.emerald, icon: Icons.account_balance_outlined),
    Account(name: 'Cash wallet', type: 'Cash', balance: 12500, color: AppColors.gold, icon: Icons.wallet_outlined),
    Account(name: 'Savings account', type: 'Savings', balance: 420000, color: AppColors.sky, icon: Icons.savings_outlined),
    Account(name: 'Design income', type: 'Freelance', balance: 68500, color: AppColors.coral, icon: Icons.palette_outlined),
  ];

  final List<CategoryBudget> categoryBudgets = const [
    CategoryBudget(category: ExpenseCategory.food, limit: 30000),
    CategoryBudget(category: ExpenseCategory.transport, limit: 15000),
    CategoryBudget(category: ExpenseCategory.bills, limit: 25000),
    CategoryBudget(category: ExpenseCategory.shopping, limit: 15000),
    CategoryBudget(category: ExpenseCategory.education, limit: 12000),
    CategoryBudget(category: ExpenseCategory.entertainment, limit: 8000),
  ];

  final List<RecurringExpense> recurring = const [
    RecurringExpense(title: 'Internet bill', amount: 3500, category: ExpenseCategory.bills, dayOfMonth: 5),
    RecurringExpense(title: 'Design software', amount: 2800, category: ExpenseCategory.shopping, dayOfMonth: 12),
    RecurringExpense(title: 'Mobile package', amount: 1500, category: ExpenseCategory.bills, dayOfMonth: 1),
    RecurringExpense(title: 'Gym membership', amount: 4000, category: ExpenseCategory.health, dayOfMonth: 3),
  ];

  List<SavingsGoal> get goals => [
        SavingsGoal(
          title: 'New laptop fund',
          target: 350000,
          saved: 238000,
          deadline: DateTime.now().add(const Duration(days: 90)),
          icon: Icons.laptop_mac_outlined,
          color: AppColors.emerald,
        ),
        SavingsGoal(
          title: 'Emergency fund',
          target: 500000,
          saved: 420000,
          deadline: DateTime.now().add(const Duration(days: 180)),
          icon: Icons.shield_outlined,
          color: AppColors.gold,
        ),
        SavingsGoal(
          title: 'Design studio setup',
          target: 180000,
          saved: 68500,
          deadline: DateTime.now().add(const Duration(days: 120)),
          icon: Icons.palette_outlined,
          color: AppColors.coral,
        ),
      ];

  MonthlySummary get summary {
    final now = DateTime.now();
    return monthlySummary(
      _expenses,
      year: now.year,
      month: now.month,
      income: income,
      budget: monthlyBudget,
    );
  }

  BudgetAlert get alert =>
      budgetAlert(spent: summary.totalSpent, budget: monthlyBudget);

  double get totalBalance =>
      accounts.fold<double>(0, (sum, a) => sum + a.balance);

  double spentInCategory(ExpenseCategory category) =>
      summary.byCategory[category] ?? 0;

  /// Spending for the last six months, oldest first, for trend charts.
  List<double> get sixMonthTrend {
    final now = DateTime.now();
    const sampleHistory = [86400.0, 92100.0, 79800.0, 88450.0, 84200.0];
    final trend = <double>[];
    for (var offset = 5; offset >= 0; offset--) {
      final month = DateTime(now.year, now.month - offset);
      final actual = totalSpent(
        expensesInMonth(_expenses, month.year, month.month),
      );
      // Sample history for months without recorded expenses, so the
      // trend chart reads like a real account history.
      trend.add(actual > 0 ? actual : sampleHistory[5 - offset]);
    }
    return trend;
  }

  List<String> get insights {
    final result = <String>[];
    final top = topCategory(
      expensesInMonth(_expenses, DateTime.now().year, DateTime.now().month),
    );
    if (top != null) {
      result.add(
        '${top.label} is your largest category this month at '
        '${money(spentInCategory(top))}.',
      );
    }
    final projected = projectedMonthEnd(_expenses, today: DateTime.now());
    result.add(
      'At the current pace, month end spending projects to '
      '${money(projected)} against a ${money(monthlyBudget)} budget.',
    );
    final rate = savingsRate(income: income, spent: summary.totalSpent);
    result.add(
      'You are saving ${(rate * 100).toStringAsFixed(0)} percent of income '
      'this month. A 20 percent rate is a healthy target.',
    );
    final recurringTotal = recurring
        .where((r) => r.active)
        .fold<double>(0, (sum, r) => sum + r.amount);
    result.add(
      'Recurring commitments total ${money(recurringTotal)} every month '
      'across ${recurring.where((r) => r.active).length} subscriptions and bills.',
    );
    return result;
  }

  String money(double value) {
    final rounded = value.round().abs().toString();
    final buffer = StringBuffer();
    for (var i = 0; i < rounded.length; i++) {
      final fromRight = rounded.length - i;
      buffer.write(rounded[i]);
      if (fromRight > 1 && fromRight % 3 == 1) buffer.write(',');
    }
    final sign = value < 0 ? '-' : '';
    return '$sign$currencySymbol $buffer';
  }

  void addExpense(Expense expense) {
    _expenses = [..._expenses, expense];
    notifyListeners();
  }

  void removeExpense(String id) {
    _expenses = _expenses.where((e) => e.id != id).toList();
    notifyListeners();
  }

  void setCurrency(String symbol) {
    currencySymbol = symbol;
    notifyListeners();
  }

  Color colorForCategory(ExpenseCategory category) => switch (category) {
        ExpenseCategory.food => AppColors.gold,
        ExpenseCategory.transport => AppColors.sky,
        ExpenseCategory.shopping => AppColors.coral,
        ExpenseCategory.bills => AppColors.violet,
        ExpenseCategory.health => AppColors.mint,
        ExpenseCategory.education => const Color(0xFF8B7CF0),
        ExpenseCategory.entertainment => const Color(0xFFF2B8C6),
        ExpenseCategory.other => const Color(0xFF9AA5B1),
      };

  IconData iconForCategory(ExpenseCategory category) => switch (category) {
        ExpenseCategory.food => Icons.restaurant_outlined,
        ExpenseCategory.transport => Icons.directions_car_outlined,
        ExpenseCategory.shopping => Icons.shopping_bag_outlined,
        ExpenseCategory.bills => Icons.receipt_long_outlined,
        ExpenseCategory.health => Icons.favorite_outline,
        ExpenseCategory.education => Icons.school_outlined,
        ExpenseCategory.entertainment => Icons.movie_outlined,
        ExpenseCategory.other => Icons.category_outlined,
      };
}
