# Expense Tracker

**A flagship Flutter finance app with accounts and wallets, category budgets, recurring expenses, savings goals, custom painted analytics charts, and a premium dark and light design system.**

![Flutter](https://img.shields.io/badge/Flutter-Material%203-02569B?logo=flutter)
![Dart](https://img.shields.io/badge/Dart-3.3%2B-0175C2?logo=dart)
![Architecture](https://img.shields.io/badge/Architecture-Layered%20%7C%20Pure%20Dart%20Logic-2FBF8F)
![Charts](https://img.shields.io/badge/Charts-CustomPainter%20%7C%20Zero%20Dependencies-D9A441)
![Tests](https://img.shields.io/badge/Tests-Unit%20Tested%20Logic-5FD3B3)

Expense Tracker makes a monthly financial position readable in five seconds: total balance across accounts, spending against budget, where the money goes, and whether savings goals stay on schedule. Every calculation lives in pure Dart and is unit tested; every chart is hand painted with `CustomPainter`, so the app carries no chart package dependency.

## Feature matrix

| Area | Features |
|---|---|
| Dashboard | Gradient balance header with budget ring, alert chip, spent / saved / savings rate stat cards, horizontal account and wallet cards, recent transactions |
| Transactions | Search, category filter chips, swipe to delete, recurring expenses list, add expense bottom sheet with validation |
| Analytics | Category donut chart with legend, six month spending bar chart, momentum line chart, per category budget bars, smart insights |
| Goals | Savings goals with progress bars, deadlines, remaining amounts, total funded ring, budget health card |
| Settings | System / light / dark theme, currency selection with live formatting, income and budget, budget alerts and weekly report toggles |
| Logic engine | Monthly summaries, category totals and shares, budget alerts at 80 and 100 percent, savings rate, daily average, month end projection |
| Design system | Emerald and gold palette, typography scale, rounded cards, gradients, empty states, currency formatting with thousand separators |

## Screens

![Expense Tracker screens: dashboard, transactions, and analytics](assets/screens.svg)

- **Dashboard:** total balance across bank, cash, savings, and freelance accounts, the budget ring with alert state, and recent transactions.
- **Transactions:** the full month with search and category filters, swipe to delete, recurring commitments, and a validated add expense flow.
- **Analytics:** where money goes by category, how spending trends over six months, budget health per category, and written insights.
- **Goals:** laptop fund, emergency fund, and studio setup goals with funded percentages and days remaining.
- **Settings:** theme, currency, income, budget, and alert preferences.

Screen designs above reflect the implemented interface: dashboard, list, and analytics flows in the app's dark design system.

## Architecture

```mermaid
flowchart TD
    subgraph UI[Presentation]
        Nav[Bottom navigation shell]
        Dash[Dashboard]
        Tx[Transactions]
        Analytics[Analytics]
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
    end
    Nav --> Dash & Tx & Analytics & Goals & Settings
    Dash & Tx & Analytics & Goals & Settings --> Store
    Dash & Analytics & Goals --> Widgets
    Widgets --> Theme
    Store --> Models
    Store --> Logic
    Tests[Unit tests] --> Logic
```

Layer rules: screens render and forward actions; the store owns state, accounts, budgets, goals, insights, and currency formatting; models describe the domain; logic is pure Dart with zero Flutter imports and unit tested totals, alerts, savings, and projections.

## Project structure

```
lib/
  main.dart                 app entry, theme mode, navigation shell
  expense_logic.dart        pure Dart money engine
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
    goals_screen.dart
    settings_screen.dart
test/
  expense_logic_test.dart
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
- Income tracking and cash flow forecasting
- Receipt scanning with on device OCR
- Exportable monthly PDF and CSV reports
- Shared household budgets

## Author

Faryal Anum, Software Engineer and Graphic Designer. More work at [github.com/faryal-anum](https://github.com/faryal-anum).
