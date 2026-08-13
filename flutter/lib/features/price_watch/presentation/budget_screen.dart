import 'package:flutter/material.dart';

import 'price_alerts_screen.dart';

/// Budget is the user-facing destination for savings, deadlines and alerts.
/// The underlying repository/feed remains shared until its sections are split
/// into dedicated budget widgets.
class BudgetScreen extends StatelessWidget {
  const BudgetScreen({super.key, this.alertCount = 0});

  final int alertCount;

  @override
  Widget build(BuildContext context) {
    return PriceAlertsScreen(
      embedded: true,
      alertCount: alertCount,
    );
  }
}
