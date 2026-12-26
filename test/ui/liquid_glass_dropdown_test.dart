import 'package:bicycle_mileage_tracker/ui/theme/app_theme.dart';
import 'package:bicycle_mileage_tracker/ui/widgets/liquid_glass_dropdown.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('LiquidGlassDropdown opens popover, shows checkmark, and selects value',
      (tester) async {
    int? selected = 1;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(platform: TargetPlatform.macOS),
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 240,
              child: StatefulBuilder(
                builder: (context, setState) => LiquidGlassDropdown<int?>(
                  label: 'Favorite Bike',
                  value: selected,
                  items: const [
                    LiquidGlassMenuItem<int?>(
                      value: null,
                      label: 'None (Default Road Bike)',
                    ),
                    LiquidGlassMenuItem<int?>(
                      value: 1,
                      label: 'Classic Touring Rig',
                    ),
                    LiquidGlassMenuItem<int?>(
                      value: 2,
                      label: 'Family Cargo Hauler',
                    ),
                  ],
                  onChanged: (v) => setState(() => selected = v),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.text('Favorite Bike'), findsOneWidget);
    expect(find.text('Classic Touring Rig'), findsOneWidget);

    // Open glass popover menu
    await tester.tap(find.text('Classic Touring Rig'));
    await tester.pumpAndSettle();

    expect(find.text('Family Cargo Hauler'), findsOneWidget);
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);

    // Select a different option
    await tester.tap(find.text('Family Cargo Hauler'));
    await tester.pumpAndSettle();

    expect(selected, 2);
    expect(find.text('Family Cargo Hauler'), findsOneWidget);

    // Re-open and choose the nullable option
    await tester.tap(find.text('Family Cargo Hauler'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('None (Default Road Bike)'));
    await tester.pumpAndSettle();

    expect(selected, isNull);
    expect(find.text('None (Default Road Bike)'), findsOneWidget);
  });

  testWidgets('LiquidGlassPopupMenuButton invokes action callback',
      (tester) async {
    String? chosen;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(platform: TargetPlatform.macOS),
        home: Scaffold(
          body: Center(
            child: LiquidGlassPopupMenuButton<String>(
              items: const [
                LiquidGlassMenuItem(
                  value: 'edit',
                  label: 'Edit Bicycle',
                  icon: Icons.edit_outlined,
                ),
                LiquidGlassMenuItem(
                  value: 'delete',
                  label: 'Delete Bicycle',
                  icon: Icons.delete_outline,
                  dividerBefore: true,
                ),
              ],
              onSelected: (v) => chosen = v,
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byIcon(Icons.more_vert_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Edit Bicycle'), findsOneWidget);
    expect(find.text('Delete Bicycle'), findsOneWidget);

    await tester.tap(find.text('Edit Bicycle'));
    await tester.pumpAndSettle();

    expect(chosen, 'edit');
  });
}
