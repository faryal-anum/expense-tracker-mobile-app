import 'package:flutter/material.dart';

import '../expense_logic.dart';

export '../expense_logic.dart'
    show Expense, ExpenseCategory, ExpenseCategoryLabel, BudgetAlert, MonthlySummary;

class Account {
  const Account({
    required this.name,
    required this.type,
    required this.balance,
    required this.color,
    required this.icon,
  });

  final String name;
  final String type;
  final double balance;
  final Color color;
  final IconData icon;
}

class CategoryBudget {
  const CategoryBudget({required this.category, required this.limit});

  final ExpenseCategory category;
  final double limit;
}

class RecurringExpense {
  const RecurringExpense({
    required this.title,
    required this.amount,
    required this.category,
    required this.dayOfMonth,
    this.active = true,
  });

  final String title;
  final double amount;
  final ExpenseCategory category;
  final int dayOfMonth;
  final bool active;

  String get scheduleLabel => 'Every month on day $dayOfMonth';
}

class SavingsGoal {
  const SavingsGoal({
    required this.title,
    required this.target,
    required this.saved,
    required this.deadline,
    required this.icon,
    required this.color,
  });

  final String title;
  final double target;
  final double saved;
  final DateTime deadline;
  final IconData icon;
  final Color color;

  double get fraction => target <= 0 ? 0 : (saved / target).clamp(0, 1).toDouble();
  double get remaining => target - saved;
  int get daysLeft => deadline.difference(DateTime.now()).inDays;
}
