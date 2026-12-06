import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/config.dart';
import 'core/theme.dart';
import 'core/ux.dart';
import 'demo/demo_data.dart';
import 'router.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting();
  // Edge-to-edge: app inachora nyuma ya status bar na home bar; SafeArea/Scaffold
  // zinahakikisha maudhui hayafunikwi na notch au home indicator.
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  if (demoMode) {
    await Supabase.initialize(url: 'https://demo.supabase.co', publishableKey: 'demo');
    runApp(ProviderScope(overrides: demoOverrides(), child: const OfisiApp()));
    return;
  }
  if (!AppConfig.isConfigured) {
    runApp(const _NotConfiguredApp());
    return;
  }
  await Supabase.initialize(url: AppConfig.supabaseUrl, publishableKey: AppConfig.supabaseAnonKey);
  runApp(const ProviderScope(child: OfisiApp()));
}

class OfisiApp extends ConsumerWidget {
  const OfisiApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      routerConfig: ref.watch(routerProvider),
      // Chembe za karatasi juu ya kila skrini (mtindo wa tactile print).
      builder: (context, child) => Stack(
        children: [
          if (child != null) child,
          const Positioned.fill(child: PaperGrain()),
        ],
      ),
    );
  }
}

class _NotConfiguredApp extends StatelessWidget {
  const _NotConfiguredApp();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      home: const Scaffold(
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'App haijaunganishwa na Supabase.\n\n'
              'Jenga upya kwa:\n--dart-define=SUPABASE_URL=...\n--dart-define=SUPABASE_ANON_KEY=...',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
}
