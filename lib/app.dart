import 'package:clerk_flutter/clerk_flutter.dart';
import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/config/app_config.dart';
import 'core/l10n/app_localizations.dart';
import 'core/providers/app_providers.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';

class MeditimelyApp extends ConsumerWidget {
  const MeditimelyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final profile = ref.watch(userProfileProvider).valueOrNull;
    final locale = ref.watch(localeProvider);
    final themeMode = ref.watch(themeModeProvider);
    final highContrast = profile?.highContrast ?? false;

    final app = DynamicColorBuilder(
      builder: (lightDynamic, darkDynamic) {
        return MaterialApp.router(
          title: (profile?.discreetMode ?? false)
              ? AppConfig.discreetAppName
              : AppConfig.appName,
          debugShowCheckedModeBanner: false,
          routerConfig: router,
          locale: locale,
          supportedLocales: const [Locale('en'), Locale('sw')],
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          themeMode: themeMode,
          theme: AppTheme.light(
            dynamicScheme: lightDynamic,
            highContrast: highContrast,
          ),
          darkTheme: AppTheme.dark(
            dynamicScheme: darkDynamic,
            highContrast: highContrast,
          ),
        );
      },
    );

    if (!AppConfig.isClerkConfigured) {
      return app;
    }

    return ClerkAuth(
      config: ClerkAuthConfig(
        publishableKey: AppConfig.clerkPublishableKey,
      ),
      child: app,
    );
  }
}
