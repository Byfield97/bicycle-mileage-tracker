import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'ui/platform/window_chrome.dart';
import 'ui/shell/app_shell.dart';
import 'ui/theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    const ProviderScope(
      child: BicycleMileageTrackerApp(),
    ),
  );
}

class BicycleMileageTrackerApp extends ConsumerWidget {
  const BicycleMileageTrackerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accent = ref.watch(effectiveAppAccentColorProvider);
    final platform = defaultTargetPlatform;
    return MaterialApp(
      title: 'Bicycle Mileage Tracker',
      debugShowCheckedModeBanner: false,
      // Transparent root so native macOS sidebar vibrancy can show through.
      color: Colors.transparent,
      theme: AppTheme.light(accent: accent, platform: platform),
      darkTheme: AppTheme.dark(accent: accent, platform: platform),
      themeMode: ThemeMode.system,
      home: const AppShell(),
    );
  }
}
