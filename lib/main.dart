import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/config/app_config.dart';
import 'core/providers/app_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase Core for FCM (never Firebase Auth — Clerk handles identity)
  try {
    await Firebase.initializeApp();
  } catch (_) {}

  final container = ProviderContainer();

  // Initialize Supabase with Clerk JWT third-party accessToken bridge
  if (AppConfig.isSupabaseConfigured) {
    try {
      await Supabase.initialize(
        url: AppConfig.supabaseUrl,
        publishableKey: AppConfig.supabaseAnonKey,
        accessToken: () => container.read(clerkJwtGetterProvider)(),
      );
    } catch (_) {}
  }

  // Initialize local notifications & timezone database
  await container.read(notificationServiceProvider).initialize();

  // Restore last active user ID & check app lock requirement
  final savedUserId =
      await container.read(authRepositoryProvider).getActiveUserId();
  if (savedUserId != null) {
    container.read(activeUserIdProvider.notifier).state = savedUserId;
    final lockEnabled =
        await container.read(appLockServiceProvider).isLockEnabled();
    container.read(appUnlockedProvider.notifier).state = !lockEnabled;
  }

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const MeditimelyApp(),
    ),
  );
}
