import 'package:bicycle_mileage_tracker/ui/theme/app_theme.dart';
import 'package:bicycle_mileage_tracker/ui/widgets/app_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('AppToastOverlay shows lower-right toast and SidebarNotificationBell lists history',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.dark(platform: TargetPlatform.macOS),
          home: Scaffold(
            body: Stack(
              children: [
                Builder(
                  builder: (context) => Column(
                    children: [
                      const SidebarNotificationBell(),
                      FilledButton(
                        onPressed: () => showAppToast(
                          context,
                          'Synced with Strava (+2).',
                          kind: AppNotificationKind.success,
                        ),
                        child: const Text('Trigger Toast'),
                      ),
                    ],
                  ),
                ),
                const AppToastOverlay(),
              ],
            ),
          ),
        ),
      ),
    );

    // Trigger in-app toast
    await tester.tap(find.text('Trigger Toast'));
    await tester.pumpAndSettle();

    // Lower-right toast displays cleanly and badge increments
    expect(find.text('Synced with Strava (+2).'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);

    // Clicking sidebar bell opens notification center popover & marks read
    await tester.tap(find.byType(SidebarNotificationBell));
    await tester.pumpAndSettle();

    expect(find.text('Notifications'), findsOneWidget);
    expect(find.text('RECENT ACTIVITY'), findsOneWidget);
    expect(find.text('Synced with Strava (+2).'), findsOneWidget);

    // Clearing removes history and shows calm empty state
    await tester.tap(find.text('Clear'));
    await tester.pumpAndSettle();
    expect(find.text('All caught up'), findsOneWidget);

    // Flush timers cleanly
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 5));
  });
}
