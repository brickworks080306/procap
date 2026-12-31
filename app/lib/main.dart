import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/language.dart';
import 'core/preferences.dart';
import 'core/router.dart';
import 'core/tap_recorder.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_mode.dart';
import 'core/widgets/procap_intro.dart';
import 'core/page_frame.dart';
import 'core/app_update/app_update.dart';
import 'features/auth/secure_session_storage.dart';
import 'features/auth/sign_in_return.dart';
import 'features/notifications/in_app_push.dart';
import 'features/levels/badge_celebration.dart';
import 'l10n/app_localizations.dart';

// Set at build time: flutter run --dart-define-from-file=env/local.json (see README).
const _supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const _supabasePublishableKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (_supabaseUrl.isEmpty || _supabasePublishableKey.isEmpty) {
    throw StateError('Missing Supabase settings. Run with --dart-define-from-file=env/local.json');
  }
  await Supabase.initialize(
    url: _supabaseUrl,
    publishableKey: _supabasePublishableKey,
    authOptions: const FlutterAuthClientOptions(localStorage: SecureSessionStorage()),
  );
  final preferences = await SharedPreferences.getInstance();
  runApp(
    ProviderScope(overrides: [sharedPreferencesProvider.overrideWithValue(preferences)], child: const ProCapApp(intro: true)),
  );
}

class ProCapApp extends ConsumerWidget {
  const ProCapApp({super.key, this.intro = false});

  /// Plays the opening intro once, when the app starts. Off in tests, which start the app many times.
  final bool intro;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The web app moves to each new version by itself, without asking (see appUpdateProvider).
    ref.watch(appUpdateProvider);
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appName,
      debugShowCheckedModeBanner: false,
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: ref.watch(themeModeProvider),
      // Blending the whole theme rebuilds every screen on each frame, which stutters on low-cost phones, and our own
      // colours can only jump halfway through anyway. Day and night switch in one frame instead.
      themeAnimationStyle: AnimationStyle.noAnimation,
      locale: ref.watch(languageProvider)?.locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: ref.watch(routerProvider),
      // New badges are celebrated on top of every screen; taps on every screen can feed the tap heatmaps.
      // One app for every screen: phones as designed, tablets and computers with a side menu and a centred column.
      builder: (context, child) {
        final app = InAppPushBanner(
          child: SignInReturnMessage(
            child: TapRecorder(
              child: PageFrame(child: BadgeCelebrations(child: child!)),
            ),
          ),
        );
        return intro ? ProcapIntro(child: app) : app;
      },
    );
  }
}
