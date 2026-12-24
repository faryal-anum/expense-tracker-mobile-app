# Expense Tracker

**A flagship Flutter finance app with an on-device AI coach you can ask about your money, accounts and wallets, category budgets, recurring expenses, savings goals, custom painted analytics charts, and a premium dark and light design system.**

![Flutter](https://img.shields.io/badge/Flutter-Material%203-02569B?logo=flutter)
![Dart](https://img.shields.io/badge/Dart-3.3%2B-0175C2?logo=dart)
![Architecture](https://img.shields.io/badge/Architecture-Layered%20%7C%20Pure%20Dart%20Logic-2FBF8F)
![Charts](https://img.shields.io/badge/Charts-CustomPainter%20%7C%20Zero%20Dependencies-D9A441)
![Tests](https://img.shields.io/badge/Tests-51%20Unit%20Tests-5FD3B3)
![AI Coach](https://img.shields.io/badge/AI%20Coach-On--Device%20%7C%20Natural%20Language-2FBF8F)

Expense Tracker makes a monthly financial position readable in five seconds: total balance across accounts, spending against budget, where the money goes, and whether savings goals stay on schedule. Its AI Coach goes further and answers plain-language questions about your money, forecasts month end with an honest confidence band, and flags spending that breaks your own pattern. Every calculation lives in pure Dart and is unit tested; every chart is hand painted with `CustomPainter`, so the app carries no chart package dependency.

## Feature matrix

| Area | Features |
|---|---|
| Dashboard | Gradient balance header with budget ring, alert chip, spent / saved / savings rate stat cards, horizontal account and wallet cards, recent transactions |
| Transactions | Search, category filter chips, swipe to delete, recurring expenses list, add expense bottom sheet with validation |
| Analytics | Category donut chart with legend, six month spending bar chart, momentum line chart, per category budget bars, smart insights |
| AI Coach | Ask questions in plain words, transparent 0 to 100 health score with explained components, safe-to-spend per day and week, month end forecast with confidence band, anomaly alerts, ranked insight cards |
| Goals | Savings goals with progress bars, deadlines, remaining amounts, total funded ring, budget health card |
| Settings | System / light / dark theme, currency selection with live formatting, income and budget, budget alerts and weekly report toggles |
| Logic engine | Monthly summaries, category totals and shares, budget alerts at 80 and 100 percent, savings rate, daily average, month end projection |
| Coach engine | Natural-language question parsing with category synonyms and amount shorthands (15k, 1.5 lakh), affordability checks, recurring burden ratio, category spike and outlier detection, ranked insights |
| Design system | Emerald and gold palette, typography scale, rounded cards, gradients, empty states, currency formatting with thousand separators |

## Screens

![Expense Tracker screens: dashboard, transactions, and analytics](assets/screens.svg)

- **Dashboard:** total balance across bank, cash, savings, and freelance accounts, the budget ring with alert state, and recent transactions.
- **Transactions:** the full month with search and category filters, swipe to delete, recurring commitments, and a validated add expense flow.
- **Analytics:** where money goes by category, how spending trends over six months, budget health per category, and written insights.
- **AI Coach:** health score ring, ask-a-question box with suggestion chips, safe-to-spend cards, forecast chart, anomaly alerts, and ranked insights.
- **Goals:** laptop fund, emergency fund, and studio setup goals with funded percentages and days remaining.
- **Settings:** theme, currency, income, budget, and alert preferences.

![Expense Tracker AI Coach screens: coach home, ask and answer, forecast and anomalies](assets/coach-screens.svg)

Screen designs above reflect the implemented interface: dashboard, list, analytics, and AI Coach flows in the app's dark design system.

## AI Coach

The coach answers questions in plain words, entirely on device. It is a deterministic rule-based coach over your recorded expenses, honestly labelled as such in the app: no cloud model is called, no data leaves the phone, and the same question over the same data always gives the same answer.

Questions it understands include category spending this or last month ("How much did I spend on food?"), top category, biggest expense, budget remaining, savings rate, month end forecast ("Am I on track?"), category comparison against last month, affordability ("Can I afford 15,000?", including shorthands like 5k and 1.5 lakh), and safe-to-spend per day. Suggestion chips in the app offer ready-made questions, and every chip is covered by a unit test.

Around the answers sit four always-on tools:

- **Health score:** a transparent 0 to 100 score (savings rate 40, budget pace 35, recurring load 15, spending stability 10) with every component shown, so the number can always be explained.
- **Safe to spend:** remaining budget after reserving upcoming recurring charges, spread over the days left, per day and per week. Affordability checks use the same genuinely-free budget and answer comfortable, tight, or no.
- **Forecast with confidence band:** daily pace carried to month end, shaded by how variable your daily spending has been. Steady spenders get a narrow band, spiky spenders a wide one, instead of one number pretending to be certain.
- **Anomaly alerts and ranked insights:** categories running at 1.5x last month, single expenses at 3x your median expense, subscription burden as a share of income, and an insight feed ranked risks first, habits worth keeping last.

All of it lives in `lib/coach_logic.dart`, pure Dart with zero Flutter imports, covered by 44 unit tests in `test/coach_logic_test.dart` (51 tests across the app).

## Architecture

```mermaid
flowchart TD
    subgraph UI[Presentation]
        Nav[Bottom navigation shell]
        Dash[Dashboard]
        Tx[Transactions]
        Analytics[Analytics]
        Coach[AI Coach]
        Goals[Goals]
        Settings[Settings]
    end
    subgraph Design[Design system]
        Theme[lib/theme/app_theme.dart]
        Widgets[lib/widgets common and charts]
    end
    subgraph Core[Core]
        Store[FinanceStore<br/>lib/services]
        Models[Accounts, budgets, recurring, goals<br/>lib/models]
        Logic[Pure Dart logic<br/>lib/expense_logic.dart]
        CoachLogic[On-device coach engine<br/>lib/coach_logic.dart]
    end
    Nav --> Dash & Tx & Analytics & Coach & Goals & Settings
    Dash & Tx & Analytics & Coach & Goals & Settings --> Store
    Dash & Analytics & Coach & Goals --> Widgets
    Widgets --> Theme
    Store --> Models
    Store --> Logic
    Coach --> CoachLogic
    CoachLogic --> Logic
    Tests[51 unit tests] --> Logic & CoachLogic
```

Layer rules: screens render and forward actions; the store owns state, accounts, budgets, goals, insights, and currency formatting; models describe the domain; logic and the coach engine are pure Dart with zero Flutter imports and unit tested totals, alerts, savings, projections, question answering, forecasts, and anomaly detection.

## Project structure

```
lib/
  main.dart                 app entry, theme mode, navigation shell
  expense_logic.dart        pure Dart money engine
  coach_logic.dart          on-device AI coach: questions, forecast, anomalies, insights
  theme/
    app_theme.dart          palette, typography, spacing, light and dark themes
  models/
    finance_models.dart     accounts, category budgets, recurring, savings goals
  services/
    finance_store.dart      state, sample data, insights, currency formatting
  widgets/
    charts.dart             donut, bar, line charts and progress ring (CustomPainter)
    common.dart             gradient header, stat cards, empty states, legends
  screens/
    dashboard_screen.dart
    transactions_screen.dart
    analytics_screen.dart
    coach_screen.dart
    goals_screen.dart
    settings_screen.dart
test/
  expense_logic_test.dart   7 tests: summaries, alerts, savings, projection
  coach_logic_test.dart     44 tests: questions, forecast band, safe to spend, anomalies, health score, insights
assets/
  screens.svg               dashboard, transactions, analytics screen board
  coach-screens.svg         AI Coach screen board
docs/
  design.md                 design system and UX decisions
```

## Setup and run

```bash
flutter pub get
flutter run
flutter test
```

Requires the Flutter SDK with Dart 3.3 or newer. No third party packages beyond the Flutter SDK and lints.

## Design system

Deep green ink surfaces, emerald for growth and safety, gold reserved for budget warnings, and coral strictly for exceeded budgets and money out. Material 3 type scale, 20px page padding, 20px card radius, gradient balance header, and animated screen transitions. Full rationale in [docs/design.md](docs/design.md).

## Roadmap

- Local persistence behind the existing store interface
- Income tracking alongside expenses
- Coach follow-up questions and month-over-month answer history
- Receipt scanning with on device OCR
- Exportable monthly PDF and CSV reports
- Shared household budgets

## Author

Faryal Anum, Software Engineer and Graphic Designer. More work at [github.com/faryal-anum](https://github.com/faryal-anum).
