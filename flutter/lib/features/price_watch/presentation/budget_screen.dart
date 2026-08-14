import 'package:flutter/material.dart';

import 'price_alerts_screen.dart';

/// Budget is the user-facing destination for savings, deadlines and alerts.
/// The underlying repository/feed remains shared until its sections are split
/// into dedicated budget widgets.
class BudgetScreen extends StatelessWidget {
  const BudgetScreen({
    super.key,
    this.alertCount = 0,
    this.isPremium = false,
    this.onGoPremium,
  });

  final int alertCount;

  /// Statut d'abonnement : masque l'ancre de conversion quand actif.
  final bool isPremium;

  /// Ouvre le paywall (ancre de conversion affichée si non premium).
  final VoidCallback? onGoPremium;

  @override
  Widget build(BuildContext context) {
    return PriceAlertsScreen(
      embedded: true,
      alertCount: alertCount,
      isPremium: isPremium,
      onGoPremium: onGoPremium,
    );
  }
}
