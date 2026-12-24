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

Six destinations in a bottom navigation bar: Dashboard, Transactions, Analytics, Coach, Goals, Settings. The coach earned a first-class destination rather than a card buried in Analytics, because asking a question is a primary action, not a report. Screen changes animate with a short fade and slide. Each screen owns one job: position (Dashboard), record (Transactions), understand (Analytics), ask (Coach), aim (Goals), tune (Settings).

Account cards scroll horizontally with per account gradients, mirroring physical wallet cards. Charts are hand painted with CustomPainter: a donut for category share, bars for six month spending, and a smooth line for momentum, all in the app palette with no chart dependency.

Light theme mirrors the dark palette on warm paper surfaces, keeping emerald, gold, and coral meanings identical across themes.

## AI Coach design

The coach screen reuses the same gradient header, cards, and hand-painted charts as the rest of the app, so the new feature feels native rather than bolted on. The health score ring sits in the header where the budget ring sits on the dashboard: the headline number first, its explanation immediately below. Every component of the score is shown with its points, because a finance score nobody can explain is a score nobody trusts.

Honesty is part of the interface. The header states that answers are worked out on the device from recorded expenses. The coach is deterministic rules over the user's own data, and the design never implies a cloud model: no typing dots, no fake thinking state, answers appear instantly with the question echoed above them.

Suggestion chips do the teaching. Instead of documenting a query language, the chips show eight questions that all work, and tapping one fills the input so the phrasing can be edited. Colour keeps its meaning from the rest of the app: emerald for safe and positive, gold for caution, coral only for real risk such as a category spike or an exceeded budget. The forecast chart draws the confidence band as a soft emerald wash and the budget as a dashed gold line, so "will I break the budget" is answered by where the band crosses the line, not by reading numbers.
