import 'package:bicycle_mileage_tracker/data/database/app_database.dart';
import 'package:bicycle_mileage_tracker/data/repositories/tracker_repository.dart';
import 'package:bicycle_mileage_tracker/domain/models/distance_unit.dart';
import 'package:bicycle_mileage_tracker/main.dart';
import 'package:bicycle_mileage_tracker/state/providers.dart';
import 'package:bicycle_mileage_tracker/ui/shell/ios_bottom_bar.dart';
import 'package:bicycle_mileage_tracker/ui/widgets/liquid_glass.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<TrackerRepository> _seedRealisticGarage(AppDatabase db) async {
  final repo = TrackerRepository(db);

  final univegaId = await repo.addBike(
    name: "'79 Univega Gran Turismo",
    modelYear: 1979,
    brand: 'Univega',
    model: 'Gran Turismo',
    serialNumber: 'UGT-79410',
    bikeType: 'Road Bike',
    iconStyle: 'univega',
    initialDistanceMeters: DistanceUnit.miles.toMeters(420),
  );
  await repo.addComponent(
    bikeId: univegaId,
    name: 'KMC X10 Chain',
    category: 'Chain',
    description: '10-speed silver/black drivetrain chain',
    installedAt: DateTime(2025, 1, 1),
    serviceIntervalMeters: DistanceUnit.miles.toMeters(1200),
    initialDistanceMeters: DistanceUnit.miles.toMeters(1100),
  );
  await repo.addComponent(
    bikeId: univegaId,
    name: 'Panaracer Pasela 32c Rear',
    category: 'Rear Tire',
    description: 'Tanwall folding touring tire',
    installedAt: DateTime(2025, 3, 1),
    serviceIntervalMeters: DistanceUnit.miles.toMeters(2000),
    initialDistanceMeters: DistanceUnit.miles.toMeters(1650),
  );
  await repo.addManualRide(
    bikeId: univegaId,
    name: 'Coastal Touring Century Loop',
    rideDate: DateTime(2026, 4, 12, 7, 30),
    distanceMeters: DistanceUnit.miles.toMeters(185),
    elevationGainMeters: 1450,
  );
  await repo.addManualRide(
    bikeId: univegaId,
    name: 'Autumn Foothills Ride',
    rideDate: DateTime(2025, 10, 4, 9, 0),
    distanceMeters: DistanceUnit.miles.toMeters(74),
    elevationGainMeters: 820,
  );

  final tarranId = await repo.addBike(
    name: 'Tarran T1 Pro e-Cargo Bike',
    modelYear: 2026,
    brand: 'Tarran',
    model: 'T1 Pro',
    serialNumber: 'TT1-2026-88',
    bikeType: 'E-Cargo Bike',
    iconStyle: 'tarran',
    iconCompanion: 'dog',
    initialDistanceMeters: DistanceUnit.miles.toMeters(120),
  );
  await repo.addComponent(
    bikeId: tarranId,
    name: 'Magura MT5e Front Pads',
    category: 'Brake Pads',
    description: '4-piston e-cargo sintered pads',
    installedAt: DateTime(2026, 1, 10),
    serviceIntervalMeters: DistanceUnit.miles.toMeters(1000),
  );
  await repo.addManualRide(
    bikeId: tarranId,
    name: 'Farmers Market & Dog Park Run',
    rideDate: DateTime(2026, 5, 2, 10, 15),
    distanceMeters: DistanceUnit.miles.toMeters(14.6),
    elevationGainMeters: 140,
  );

  await repo.addBike(
    name: 'Trail Hardtail 29er',
    modelYear: 2024,
    brand: 'Santa Cruz',
    model: 'Chameleon',
    bikeType: 'Mountain Bike',
    iconStyle: 'mtb',
    initialDistanceMeters: DistanceUnit.miles.toMeters(210),
  );

  return repo;
}

Future<void> _pumpApp(
  WidgetTester tester,
  AppDatabase db, {
  required Size size,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
      ],
      child: const BicycleMileageTrackerApp(),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 200));
}

Future<void> _cleanupDb(WidgetTester tester, AppDatabase db) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(seconds: 1));
  await db.close();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('iPhone 16 Pro (390x844) full iOS workshop flow has zero overflows',
      (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    await _seedRealisticGarage(db);
    await _pumpApp(tester, db, size: const Size(390, 844));

    // 1. iOS Liquid Glass Floating Dock + Dashboard Hero + Swipeable Quiver Carousel
    expect(find.byType(IOSWorkshopBottomBar), findsOneWidget);
    expect(find.byType(LiquidGlassSurface), findsWidgets);
    expect(find.text('Garage Overview'), findsOneWidget);
    expect(find.text('Your Quiver'), findsOneWidget);
    expect(find.text('1 / 3'), findsOneWidget);

    // 2. Detached Coral '+' Orb -> Add Bicycle draggable Liquid Glass sheet
    await tester.tap(find.bySemanticsLabel('Quick Action'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('QUICK WORKSHOP ACTION'), findsOneWidget);
    expect(find.text('Log Ride'), findsOneWidget);
    expect(find.text('Log Service'), findsWidgets);
    expect(find.text('Add Bicycle'), findsOneWidget);
    expect(find.text('Import CSV'), findsOneWidget);

    await tester.tap(find.text('Add Bicycle'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Bicycle Photo'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    // 3. Detached '+' Orb -> Quick Log Service picker sheet
    await tester.tap(find.bySemanticsLabel('Quick Action'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    await tester.tap(find.text('Log Service').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Select Component to Service'), findsOneWidget);
    expect(find.text('KMC X10 Chain'), findsWidgets);
    await tester.tap(find.byIcon(Icons.close));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    // 4. Bicycles tab -> Drill into Bike Detail + Interactive Diagram + Pin Legend
    await tester.tap(find.text('Bicycles'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text("'79 Univega Gran Turismo"), findsOneWidget);

    await tester.tap(find.text("'79 Univega Gran Turismo"));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.textContaining('WORKSHOP DIAGRAM'), findsOneWidget);
    expect(find.text('KMC X10 Chain'), findsWidgets);

    // Pop back to Bicycles list
    await tester.pageBack();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    // 5. Rides tab -> Compact filters + 2x2 telemetry strip + swipeable rides
    await tester.tap(find.text('Rides'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Rides Log'), findsOneWidget);
    expect(find.text('Coastal Touring Century Loop'), findsOneWidget);

    // 6. Detached '+' Orb -> Import CSV (Apple Files copy on compact)
    await tester.tap(find.bySemanticsLabel('Quick Action'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    await tester.tap(find.text('Import CSV'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Import from Apple Files'), findsOneWidget);

    // 7. Settings tab -> Liquid Glass units segmented control & cloud cards
    await tester.tap(find.text('Settings'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(LiquidGlassSegmentedControl<DistanceUnit>), findsOneWidget);
    expect(find.text('Miles (mi)'), findsOneWidget);
    expect(find.text('Kilometers (km)'), findsOneWidget);
    expect(find.text('iCloud Sync (macOS & iOS)'), findsOneWidget);

    await _cleanupDb(tester, db);
  });

  testWidgets('iPhone SE (375x667) compact screens render with zero overflows',
      (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    await _seedRealisticGarage(db);
    await _pumpApp(tester, db, size: const Size(375, 667));

    expect(find.byType(IOSWorkshopBottomBar), findsOneWidget);
    expect(find.text('Garage Overview'), findsOneWidget);

    // Scroll Dashboard down to verify Maintenance Queue & Annual Breakdown
    await tester.drag(
      find.byType(SingleChildScrollView).first,
      const Offset(0, -420),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));

    // Check Bicycles & Bike Detail on narrow 375pt width
    await tester.tap(find.text('Bicycles'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('Tarran T1 Pro e-Cargo Bike'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.textContaining('WORKSHOP DIAGRAM'), findsOneWidget);

    await tester.pageBack();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    // Check Rides & Settings on 375pt width
    await tester.tap(find.text('Rides'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Rides Log'), findsOneWidget);

    await tester.tap(find.text('Settings'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Display Units'), findsOneWidget);

    await _cleanupDb(tester, db);
  });
}
