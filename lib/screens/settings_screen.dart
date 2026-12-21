import 'package:flutter/material.dart';

import '../services/finance_store.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.store,
    required this.themeMode,
    required this.onThemeModeChanged,
  });

  final FinanceStore store;
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _budgetAlerts = true;
  bool _weeklyReport = true;

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        return ListView(
          padding: const EdgeInsets.fromLTRB(AppSpacing.page, 12, AppSpacing.page, 32),
          children: [
            const GradientHeader(
              title: 'Settings',
              subtitle: 'Currency, alerts, and appearance. '
                  'Your financial data stays on this device.',
            ),
            const SizedBox(height: AppSpacing.sectionGap),
            const SectionHeader(title: 'Appearance'),
            const SizedBox(height: 10),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: SegmentedButton<ThemeMode>(
                  segments: const [
                    ButtonSegment(
                      value: ThemeMode.system,
                      icon: Icon(Icons.brightness_auto_outlined),
                      label: Text('System'),
                    ),
                    ButtonSegment(
                      value: ThemeMode.light,
                      icon: Icon(Icons.light_mode_outlined),
                      label: Text('Light'),
                    ),
                    ButtonSegment(
                      value: ThemeMode.dark,
                      icon: Icon(Icons.dark_mode_outlined),
                      label: Text('Dark'),
                    ),
                  ],
                  selected: {widget.themeMode},
                  onSelectionChanged: (value) =>
                      widget.onThemeModeChanged(value.first),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sectionGap),
            const SectionHeader(title: 'Money preferences'),
            const SizedBox(height: 10),
            Card(
              child: Column(
                children: [
                  ListTile(
                    title: const Text('Currency'),
                    subtitle: Text('Amounts display as ${store.money(12345)}'),
                    trailing: DropdownButton<String>(
                      value: store.currencySymbol,
                      items: const [
                        DropdownMenuItem(value: 'Rs', child: Text('Rs')),
                        DropdownMenuItem(value: '\$', child: Text('USD \$')),
                        DropdownMenuItem(value: '€', child: Text('EUR €')),
                        DropdownMenuItem(value: '£', child: Text('GBP £')),
                      ],
                      onChanged: (value) {
                        if (value != null) store.setCurrency(value);
                      },
                    ),
                  ),
                  ListTile(
                    title: const Text('Monthly income'),
                    subtitle: Text(store.money(store.income)),
                    trailing: const Icon(Icons.edit_outlined),
                  ),
                  ListTile(
                    title: const Text('Monthly budget'),
                    subtitle: Text(store.money(store.monthlyBudget)),
                    trailing: const Icon(Icons.edit_outlined),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sectionGap),
            const SectionHeader(title: 'Alerts and reports'),
            const SizedBox(height: 10),
            Card(
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text('Budget alerts'),
                    subtitle: const Text('Warn at 80 percent of monthly budget'),
                    value: _budgetAlerts,
                    activeThumbColor: AppColors.emerald,
                    onChanged: (value) => setState(() => _budgetAlerts = value),
                  ),
                  SwitchListTile(
                    title: const Text('Weekly money report'),
                    subtitle: const Text('A calm summary every Sunday evening'),
                    value: _weeklyReport,
                    activeThumbColor: AppColors.emerald,
                    onChanged: (value) => setState(() => _weeklyReport = value),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sectionGap),
            const SectionHeader(title: 'About'),
            const SizedBox(height: 10),
            const Card(
              child: ListTile(
                leading: Icon(Icons.account_balance_wallet_outlined, color: AppColors.emerald),
                title: Text('Expense Tracker'),
                subtitle: Text(
                  'Designed and built by Faryal Anum, '
                  'Software Engineer and Graphic Designer.',
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
