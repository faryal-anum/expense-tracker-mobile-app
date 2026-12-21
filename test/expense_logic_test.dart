import 'package:flutter_test/flutter_test.dart';
import 'package:expense_tracker_mobile_app/expense_logic.dart';

void main() {
  Expense expense(
    String id,
    double amount,
    ExpenseCategory category,
    int day, {
    int month = 12,
  }) {
    return Expense(
      id: id,
      title: 'Expense $id',
      amount: amount,
      category: category,
      date: DateTime(2026, month, day),
    );
  }

  final expenses = [
    expense('a', 1200, ExpenseCategory.food, 2),
    expense('b', 800, ExpenseCategory.food, 5),
    expense('c', 1500, ExpenseCategory.transport, 6),
    expense('d', 3000, ExpenseCategory.bills, 1),
    expense('old', 9999, ExpenseCategory.shopping, 15, month: 11),
  ];

  group('monthly filtering', () {
    test('only the selected month counts, newest first', () {
      final december = expensesInMonth(expenses, 2026, 12);
      expect(december.map((e) => e.id), ['c', 'b', 'a', 'd']);
      expect(totalSpent(december), 6500);
    });
  });

  group('categories', () {
    test('totals, shares, and top category', () {
      final december = expensesInMonth(expenses, 2026, 12);
      expect(totalsByCategory(december)[ExpenseCategory.food], 2000);
      expect(topCategory(december), ExpenseCategory.bills);
      final shares = categoryShares(december);
      expect(shares.first.key, ExpenseCategory.bills);
      expect(
        shares.fold<double>(0, (sum, e) => sum + e.value),
        closeTo(1, 0.0001),
      );
      expect(topCategory(const []), isNull);
    });
  });

  group('summary and budget', () {
    test('monthly summary values', () {
      final summary = monthlySummary(
        expenses,
        year: 2026,
        month: 12,
        income: 10000,
        budget: 8000,
      );
      expect(summary.totalSpent, 6500);
      expect(summary.remainingBudget, 1500);
      expect(summary.savings, 3500);
      expect(summary.expenseCount, 4);
      expect(summary.budgetUsedFraction, closeTo(0.8125, 0.0001));
    });

    test('budget alert thresholds', () {
      expect(budgetAlert(spent: 5000, budget: 8000), BudgetAlert.ok);
      expect(budgetAlert(spent: 6500, budget: 8000), BudgetAlert.warning);
      expect(budgetAlert(spent: 8100, budget: 8000), BudgetAlert.exceeded);
      expect(budgetAlert(spent: 100, budget: 0), BudgetAlert.ok);
    });

    test('savings rate can go negative', () {
      expect(savingsRate(income: 10000, spent: 6500), closeTo(0.35, 0.0001));
      expect(savingsRate(income: 10000, spent: 12000), closeTo(-0.2, 0.0001));
      expect(savingsRate(income: 0, spent: 100), 0);
    });
  });

  group('averages and projection', () {
    test('daily average uses days in month', () {
      expect(dailyAverage(expenses, 2026, 12), closeTo(6500 / 31, 0.0001));
    });

    test('projection scales spending so far', () {
      final projected = projectedMonthEnd(
        expenses,
        today: DateTime(2026, 12, 10),
      );
      // Only expenses up to the month count; 6500 over 10 days, 31 days.
      expect(projected, closeTo(6500 / 10 * 31, 0.0001));
    });
  });
}
