import 'package:bicycle_mileage_tracker/data/database/app_database.dart';
import 'package:bicycle_mileage_tracker/data/repositories/tracker_repository.dart';
import 'package:bicycle_mileage_tracker/domain/models/distance_unit.dart';
import 'package:bicycle_mileage_tracker/main.dart';
import 'package:bicycle_mileage_tracker/state/providers.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('renders dashboard, tracks component mileage, and switches units',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 860);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final db = AppDatabase(NativeDatabase.memory());
    final repo = TrackerRepository(db);

    // Seed a bike with a long name, component, and ride via repository
    final bikeId = await repo.addBike(
      name: 'Tarran T1 Pro e-Cargo Bike',
      modelYear: 2026,
      brand: 'Tarran',
      model: 'T1 Pro',
      serialNumber: 'SN-12345',
      bikeType: 'E-Cargo Bike',
      initialDistanceMeters: DistanceUnit.miles.toMeters(100),
    );
    await repo.addComponent(
      bikeId: bikeId,
      name: 'SRAM Force Chain',
      category: 'Chain',
      description: 'Flattop 12-speed chain',
      installedAt: DateTime(2026, 1, 1),
      serviceIntervalMeters: DistanceUnit.miles.toMeters(2000),
    );
    await repo.addManualRide(
      bikeId: bikeId,
      name: 'Morning Gravel Loop',
      rideDate: DateTime(2026, 2, 10, 8, 30),
      distanceMeters: DistanceUnit.miles.toMeters(50),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
        ],
        child: const BicycleMileageTrackerApp(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // Dashboard shows fleet distance = 150.0 mi (100 baseline + 50 ride)
    expect(find.text('Garage Overview'), findsOneWidget);
    expect(find.text('150.0 mi'), findsWidgets);
    expect(find.text('Tarran T1 Pro e-Cargo Bike'), findsOneWidget);

    // Navigate to Rides tab to verify long bike names never overflow the Bicycle filter dropdown
    await tester.tap(find.text('Rides'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.text('Rides Log'), findsOneWidget);

    // Navigate to Bicycles tab and verify component, S/N & description display
    await tester.tap(find.text('Bicycles'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));

    expect(find.text('SRAM Force Chain'), findsOneWidget);
    expect(find.text('Flattop 12-speed chain'), findsOneWidget);
    expect(find.textContaining('S/N: SN-12345'), findsOneWidget);
    expect(find.text('50.0 mi'), findsOneWidget);

    // Navigate to Import CSV tab and verify desktop dropzone renders cleanly
    await tester.tap(find.text('Import CSV'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.text('Drop your Strava activities.csv here'), findsOneWidget);

    // Navigate to Settings and switch to Kilometers
    await tester.tap(find.text('Settings'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));

    await tester.tap(find.text('Kilometers (km / m)'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));

    // Return to Dashboard and verify conversion: 150 mi ≈ 241.4 km
    await tester.tap(find.text('Dashboard'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));

    expect(find.text('241.4 km'), findsWidgets);

    // Unmount widget tree and flush Drift's stream cleanup timers before closing DB
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
    await db.close();
  });
}
