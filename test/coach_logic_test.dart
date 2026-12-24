import 'package:flutter_test/flutter_test.dart';
import 'package:expense_tracker_mobile_app/coach_logic.dart';
import 'package:expense_tracker_mobile_app/expense_logic.dart';

void main() {
  Expense expense(
    String id,
    String title,
    double amount,
    ExpenseCategory category,
    int day, {
    int month = 12,
  }) {
    return Expense(
      id: id,
      title: title,
      amount: amount,
      category: category,
      date: DateTime(2026, month, day),
    );
  }

  // December 2026, pinned at the 15th: 15 days elapsed, 17 remaining
  // including today. December total 46,199; November total 22,000.
  final expenses = [
    expense('d1', 'Weekly groceries', 8000, ExpenseCategory.food, 2),
    expense('d2', 'Dinner with family', 5650, ExpenseCategory.food, 9),
    expense('d3', 'Electricity bill', 11200, ExpenseCategory.bills, 3),
    expense('d4', 'Internet bill', 3500, ExpenseCategory.bills, 8),
    expense('d5', 'Fuel refill', 6000, ExpenseCategory.transport, 4),
    expense('d6', 'Design software', 2800, ExpenseCategory.shopping, 6),
    expense('d7', 'Pharmacy', 1650, ExpenseCategory.health, 7),
    expense('d8', 'Cinema tickets', 2400, ExpenseCategory.entertainment, 10),
    expense('d9', 'Flutter course', 4999, ExpenseCategory.education, 5),
    expense('n1', 'Groceries', 9000, ExpenseCategory.food, 10, month: 11),
    expense('n2', 'Utility bills', 7000, ExpenseCategory.bills, 5, month: 11),
    expense('n3', 'Fuel', 4100, ExpenseCategory.transport, 12, month: 11),
    expense('n4', 'Shoes', 1900, ExpenseCategory.shopping, 15, month: 11),
  ];

  CoachContext context({
    List<Expense>? withExpenses,
    double income = 180000,
    double budget = 110000,
    DateTime? today,
    List<RecurringCharge> recurring = const [
      RecurringCharge(title: 'Mobile package', amount: 1500, dayOfMonth: 1),
      RecurringCharge(title: 'Internet bill', amount: 3500, dayOfMonth: 5),
      RecurringCharge(title: 'Design software', amount: 2800, dayOfMonth: 12),
      RecurringCharge(title: 'Gym membership', amount: 4000, dayOfMonth: 20),
    ],
  }) {
    return CoachContext(
      expenses: withExpenses ?? expenses,
      income: income,
      budget: budget,
      today: today ?? DateTime(2026, 12, 15),
      recurringCharges: recurring,
    );
  }

  group('money formatting', () {
    test('groups thousands and handles sign and symbol', () {
      expect(formatMoney(1234567, 'Rs'), 'Rs 1,234,567');
      expect(formatMoney(999, 'Rs'), 'Rs 999');
      expect(formatMoney(-500, 'Rs'), '-Rs 500');
      expect(formatMoney(1500, r'$'), r'$ 1,500');
    });
  });

  group('amount parsing', () {
    test('plain, grouped, and shorthand amounts', () {
      expect(parseAmount('can i afford 15000'), 15000);
      expect(parseAmount('can i afford 15,000?'), 15000);
      expect(parseAmount('a phone for 5k'), 5000);
      expect(parseAmount('1.5 lakh laptop'), 150000);
      expect(parseAmount('2 million house'), 2000000);
    });

    test('no amount returns null', () {
      expect(parseAmount('can i afford a phone'), isNull);
      expect(parseAmount('afford 0'), isNull);
    });
  });

  group('category detection', () {
    test('synonyms map to categories', () {
      expect(detectCategory('spend on groceries'), ExpenseCategory.food);
      expect(detectCategory('my gas bill'), ExpenseCategory.bills);
      expect(detectCategory('cinema this month'), ExpenseCategory.entertainment);
      expect(detectCategory('course fees'), ExpenseCategory.education);
      expect(detectCategory('fuel costs'), ExpenseCategory.transport);
    });

    test('word boundaries avoid false matches', () {
      expect(detectCategory('great month overall'), isNull);
      expect(detectCategory('how is the weather'), isNull);
    });
  });

  group('question answering', () {
    test('category spend this month', () {
      final answer = answerQuestion(
        'How much did I spend on food this month?',
        context(),
      );
      expect(answer.intent, CoachIntent.categorySpend);
      expect(answer.category, ExpenseCategory.food);
      expect(answer.value, 13650);
      expect(answer.headline, contains('13,650'));
    });

    test('category spend last month', () {
      final answer = answerQuestion(
        'How much did I spend on food last month?',
        context(),
      );
      expect(answer.value, 9000);
      expect(answer.headline, contains('last month'));
    });

    test('top category', () {
      final answer = answerQuestion('What is my top category?', context());
      expect(answer.intent, CoachIntent.topCategory);
      expect(answer.category, ExpenseCategory.bills);
      expect(answer.value, 14700);
    });

    test('biggest expense is not confused with biggest category', () {
      final answer = answerQuestion('What was my biggest expense?', context());
      expect(answer.intent, CoachIntent.biggestExpense);
      expect(answer.value, 11200);
      expect(answer.headline, contains('Electricity bill'));
    });

    test('budget remaining', () {
      final answer = answerQuestion('How much budget is left?', context());
      expect(answer.intent, CoachIntent.budgetRemaining);
      expect(answer.value, 110000 - 46199);
    });

    test('savings rate', () {
      final answer = answerQuestion('What is my savings rate?', context());
      expect(answer.intent, CoachIntent.savingsRate);
      expect(answer.value, closeTo((180000 - 46199) / 180000, 0.0001));
    });

    test('forecast question', () {
      final answer = answerQuestion('Am I on track this month?', context());
      expect(answer.intent, CoachIntent.forecast);
      expect(answer.value, closeTo(46199 / 15 * 31, 0.01));
    });

    test('compare category with last month', () {
      final answer = answerQuestion('Compare bills with last month', context());
      expect(answer.intent, CoachIntent.categoryCompare);
      expect(answer.value, 14700 - 7000);
      expect(answer.headline, contains('up'));
    });

    test('compare with no last month baseline', () {
      final answer = answerQuestion('Compare health with last month', context());
      expect(answer.value, 1650);
      expect(answer.headline, contains('up'));
    });

    test('affordability with amount', () {
      final answer = answerQuestion('Can I afford 15,000?', context());
      expect(answer.intent, CoachIntent.affordability);
      expect(answer.value, 15000);
      expect(answer.headline, contains('comfortably'));
    });

    test('affordability without amount asks for one', () {
      final answer = answerQuestion('Can I afford a new phone?', context());
      expect(answer.intent, CoachIntent.affordability);
      expect(answer.value, isNull);
      expect(answer.headline, contains('Tell me the amount'));
    });

    test('safe to spend per day', () {
      final answer = answerQuestion(
        'How much is safe to spend per day?',
        context(),
      );
      expect(answer.intent, CoachIntent.safeToSpend);
      // (110,000 - 46,199 - 4,000 upcoming gym) over 17 days.
      expect(answer.value, closeTo(59801 / 17, 0.01));
    });

    test('total spend this and last month', () {
      expect(
        answerQuestion('How much have I spent in total?', context()).value,
        46199,
      );
      expect(
        answerQuestion('How much did I spend last month?', context()).value,
        22000,
      );
    });

    test('unknown question falls back helpfully', () {
      final answer = answerQuestion('What is the weather today?', context());
      expect(answer.intent, CoachIntent.unknown);
      expect(answer.detail, contains('on this device'));
    });

    test('every suggestion chip is answerable', () {
      for (final question in coachSuggestionQuestions) {
        expect(
          answerQuestion(question, context()).intent,
          isNot(CoachIntent.unknown),
          reason: question,
        );
      }
    });

    test('empty month answers gracefully', () {
      final empty = context(withExpenses: const []);
      final answer = answerQuestion('What is my top category?', empty);
      expect(answer.headline, contains('No spending recorded'));
    });
  });

  group('forecast', () {
    test('projection, pace, and band ordering', () {
      final forecast = forecastMonthEnd(context());
      expect(forecast.spentSoFar, 46199);
      expect(forecast.dailyPace, closeTo(46199 / 15, 0.01));
      expect(forecast.projected, closeTo(46199 / 15 * 31, 0.01));
      expect(forecast.low, greaterThanOrEqualTo(forecast.spentSoFar));
      expect(forecast.low, lessThan(forecast.projected));
      expect(forecast.high, greaterThan(forecast.projected));
      expect(forecast.overBudget, isFalse);
      expect(forecast.daysRemaining, 16);
    });

    test('even spending earns a ten percent band', () {
      final even = [
        for (var day = 1; day <= 10; day++)
          expense('e$day', 'Daily', 1000, ExpenseCategory.food, day),
      ];
      final forecast = forecastMonthEnd(
        context(withExpenses: even, today: DateTime(2026, 12, 10)),
      );
      expect(forecast.projected, 31000);
      expect(forecast.low, closeTo(27900, 0.01));
      expect(forecast.high, closeTo(34100, 0.01));
    });

    test('last day of month projects exactly what was spent', () {
      final forecast = forecastMonthEnd(
        context(today: DateTime(2026, 12, 31)),
      );
      expect(forecast.projected, 46199);
      expect(forecast.low, 46199);
      expect(forecast.high, 46199);
    });

    test('no spending forecasts zero', () {
      final forecast = forecastMonthEnd(context(withExpenses: const []));
      expect(forecast.projected, 0);
      expect(forecast.dailyPace, 0);
    });
  });

  group('safe to spend and affordability', () {
    test('upcoming recurring reserves only future charges', () {
      expect(upcomingRecurringTotal(context()), 4000);
      final onTheDay = context(today: DateTime(2026, 12, 20));
      expect(upcomingRecurringTotal(onTheDay), 0);
    });

    test('safe amounts spread discretionary budget', () {
      final safe = safeToSpend(context());
      expect(safe.discretionary, 59801);
      expect(safe.perDay, closeTo(59801 / 17, 0.01));
      expect(safe.perWeek, closeTo(59801 / 17 * 7, 0.01));
      expect(safe.daysRemaining, 17);
    });

    test('per week never exceeds what is left', () {
      final safe = safeToSpend(
        context(
          withExpenses: [
            expense('x', 'Big shop', 9000, ExpenseCategory.shopping, 1),
          ],
          budget: 10000,
          today: DateTime(2026, 12, 29),
          recurring: const [],
        ),
      );
      expect(safe.discretionary, 1000);
      expect(safe.perWeek, 1000);
    });

    test('over budget means nothing is safe to spend', () {
      final safe = safeToSpend(
        context(
          withExpenses: [
            expense('x', 'Splurge', 120000, ExpenseCategory.shopping, 3),
          ],
          recurring: const [],
        ),
      );
      expect(safe.discretionary, lessThan(0));
      expect(safe.perDay, 0);
      expect(safe.perWeek, 0);
    });

    test('affordability verdicts: comfortable, tight, no', () {
      expect(
        checkAffordability(context(), 15000).verdict,
        AffordabilityVerdict.comfortable,
      );
      final tight = checkAffordability(context(), 55000);
      expect(tight.verdict, AffordabilityVerdict.tight);
      expect(tight.affordable, isTrue);
      expect(tight.remainingAfter, 4801);
      final no = checkAffordability(context(), 70000);
      expect(no.verdict, AffordabilityVerdict.no);
      expect(no.affordable, isFalse);
      expect(no.safePerDayAfter, 0);
    });

    test('zero amount is trivially comfortable', () {
      expect(
        checkAffordability(context(), 0).verdict,
        AffordabilityVerdict.comfortable,
      );
    });
  });

  group('recurring burden', () {
    test('light burden with annual total', () {
      final burden = recurringBurden(context());
      expect(burden.monthlyTotal, 11800);
      expect(burden.annualTotal, 141600);
      expect(burden.incomeShare, closeTo(11800 / 180000, 0.0001));
      expect(burden.level, BurdenLevel.light);
      expect(burden.chargeCount, 4);
    });

    test('moderate and heavy thresholds', () {
      final moderate = recurringBurden(
        context(
          recurring: const [
            RecurringCharge(title: 'Rent share', amount: 25000, dayOfMonth: 1),
          ],
        ),
      );
      expect(moderate.level, BurdenLevel.moderate);
      final heavy = recurringBurden(
        context(
          recurring: const [
            RecurringCharge(title: 'Everything', amount: 50000, dayOfMonth: 1),
          ],
        ),
      );
      expect(heavy.level, BurdenLevel.heavy);
    });
  });

  group('anomalies', () {
    test('category spikes ranked by ratio', () {
      final anomalies = detectAnomalies(context());
      expect(anomalies.length, 2);
      expect(anomalies.first.category, ExpenseCategory.bills);
      expect(anomalies.first.ratio, closeTo(14700 / 7000, 0.001));
      expect(anomalies.last.category, ExpenseCategory.food);
    });

    test('tiny spikes are ignored by the minimum delta', () {
      final small = context(
        withExpenses: [
          expense('a', 'Snack', 200, ExpenseCategory.food, 2),
          expense('b', 'Snack', 100, ExpenseCategory.food, 2, month: 11),
        ],
      );
      expect(detectAnomalies(small), isEmpty);
    });

    test('unusually large single expense versus median', () {
      final withOutlier = context(
        withExpenses: [
          expense('a', 'Tea', 100, ExpenseCategory.food, 1),
          expense('b', 'Tea', 120, ExpenseCategory.food, 2),
          expense('c', 'Tea', 110, ExpenseCategory.food, 3),
          expense('d', 'Tea', 90, ExpenseCategory.food, 4),
          expense('e', 'Tea', 130, ExpenseCategory.food, 5),
          expense('f', 'New phone', 5000, ExpenseCategory.shopping, 6),
        ],
      );
      final anomalies = detectAnomalies(withOutlier);
      expect(anomalies.length, 1);
      expect(anomalies.first.kind, AnomalyKind.largeExpense);
      expect(anomalies.first.expense!.title, 'New phone');
      expect(anomalies.first.baselineValue, 115);
    });
  });

  group('health score', () {
    test('strong month scores excellent with explained parts', () {
      final health = financialHealthScore(context());
      expect(health.savingsPoints, 40);
      expect(health.recurringPoints, 15);
      expect(health.stabilityPoints, 4); // two anomalies at 3 points each
      expect(health.score, inInclusiveRange(85, 100));
      expect(health.grade, 'Excellent');
    });

    test('overspending month scores critical', () {
      final health = financialHealthScore(
        context(
          withExpenses: [
            expense('x', 'Everything', 60000, ExpenseCategory.shopping, 3),
          ],
          income: 50000,
          budget: 40000,
          recurring: const [
            RecurringCharge(title: 'Loans', amount: 20000, dayOfMonth: 1),
          ],
        ),
      );
      expect(health.savingsPoints, 0);
      expect(health.budgetPoints, 0);
      expect(health.recurringPoints, 0);
      expect(health.score, 10);
      expect(health.grade, 'Critical');
    });

    test('score stays inside 0 to 100 with no income or budget', () {
      final health = financialHealthScore(
        context(income: 0, budget: 0, recurring: const []),
      );
      expect(health.score, inInclusiveRange(0, 100));
    });
  });

  group('insights', () {
    test('ranked feed for a healthy month', () {
      final insights = generateInsights(context());
      expect(insights.first.id, startsWith('anomaly-categorySpike'));
      expect(
        insights.map((i) => i.id),
        containsAll(['savings-strong', 'on-track', 'recurring-light']),
      );
      final priorities = insights.map((i) => i.priority).toList();
      final sorted = [...priorities]..sort((a, b) => b.compareTo(a));
      expect(priorities, sorted);
    });

    test('budget exceeded outranks everything', () {
      final insights = generateInsights(
        context(
          withExpenses: [
            expense('x', 'Splurge', 120000, ExpenseCategory.shopping, 3),
          ],
          income: 100000,
          recurring: const [],
        ),
      );
      expect(insights.first.id, 'budget-exceeded');
      expect(insights.first.severity, InsightSeverity.critical);
      expect(
        insights.map((i) => i.id),
        contains('savings-negative'),
      );
    });

    test('forecast over budget warns before it happens', () {
      final insights = generateInsights(
        context(
          withExpenses: [
            expense('x', 'Early splurge', 60000, ExpenseCategory.shopping, 2),
          ],
          recurring: const [],
        ),
      );
      expect(insights.map((i) => i.id), contains('forecast-over'));
    });

    test('empty month gets a single starter insight', () {
      final insights = generateInsights(context(withExpenses: const []));
      expect(insights.length, 1);
      expect(insights.first.id, 'empty');
    });

    test('limit caps the feed', () {
      expect(generateInsights(context(), limit: 2).length, 2);
    });
  });
}
