# Expense Tracker: Design Notes

## Design goal

Money apps fail when they feel like accounting homework. This design makes the monthly position readable in five seconds: spent, remaining, and whether the budget is safe.

## Colour palette

| Role | Colour | Use |
|---|---|---|
| Background ink | `#0E1A17` | App background, deep green black |
| Surface | `#18302A` | Cards and dialogs |
| Emerald | `#2FBF8F` | Primary actions, progress, on track state |
| Gold | `#D9A441` | Warning state, secondary accents |
| Coral | `#FF7A6B` | Exceeded budget, expense amounts |

Emerald signals growth and safety for money; gold and coral are reserved strictly for budget risk, so colour always means something.

## UX decisions

- **One budget card first.** Total spent, progress bar, remaining amount, and savings rate sit together because they are one decision.
- **Alerts are words, not only colours.** The chip reads On track, Close to budget limit, or Budget exceeded.
- **Category bars beat pie charts on mobile.** Horizontal share bars compare categories accurately at small widths and keep labels readable.
- **Icons speed up scanning.** Each expense row carries a category icon so repeat spending patterns are visible at a glance.
- **Validation before saving.** Empty titles and non positive amounts are rejected in the dialog, keeping the data clean for every calculation.
- **Newest first, always.** Recent expenses mirror how people remember spending.

## Typography and spacing

Material 3 type scale, 20px page padding, 18px card radius, and a single extended floating action button for the one action users repeat daily.

## Future design work

Month switcher, income editing, recurring expenses, category colour coding, and exportable monthly reports.

## Screen architecture

Five destinations in a bottom navigation bar: Dashboard, Transactions, Analytics, Goals, Settings. Screen changes animate with a short fade and slide. Each screen owns one job: position (Dashboard), record (Transactions), understand (Analytics), aim (Goals), tune (Settings).

Account cards scroll horizontally with per account gradients, mirroring physical wallet cards. Charts are hand painted with CustomPainter: a donut for category share, bars for six month spending, and a smooth line for momentum, all in the app palette with no chart dependency.

Light theme mirrors the dark palette on warm paper surfaces, keeping emerald, gold, and coral meanings identical across themes.
