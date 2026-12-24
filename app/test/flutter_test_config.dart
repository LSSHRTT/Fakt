import 'dart:async';

import 'package:fakt/ui/fete.dart';

/// Les tests se passent en juin : le mode fêtes ne doit pas les changer en décembre.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  Fete.horloge = () => DateTime(2026, 6, 15, 10);
  await testMain();
}
