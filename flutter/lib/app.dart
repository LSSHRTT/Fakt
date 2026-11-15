import 'package:flutter/material.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_controller.dart';
import 'features/boot/presentation/boot_splash.dart';

class FaktApp extends StatelessWidget {
  const FaktApp({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ThemeController.instance,
      builder: (context, _) => MaterialApp.router(
        title: 'MyFakt',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        darkTheme: buildDarkAppTheme(),
        themeMode: ThemeController.instance.mode,
        routerConfig: buildRouter(),
        // Accessibilité : les écrans principaux basculent ou défilent lorsque le
        // texte est agrandi. On conserve donc le réglage système jusqu'à 200 %.
        // Le lancement animé (FaktBoot) couvre le premier frame : il s'efface
        // dès que le thème, la session et les notifications sont posés.
        builder: (context, child) {
          final mq = MediaQuery.of(context);
          return MediaQuery(
            data: mq.copyWith(
              textScaler: mq.textScaler.clamp(
                minScaleFactor: 1.0,
                maxScaleFactor: 2.0,
              ),
            ),
            child: FaktBoot(child: child ?? const SizedBox.shrink()),
          );
        },
      ),
    );
  }
}
