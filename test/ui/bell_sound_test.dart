import 'package:bicycle_mileage_tracker/data/database/app_database.dart';
import 'package:bicycle_mileage_tracker/data/repositories/tracker_repository.dart';
import 'package:bicycle_mileage_tracker/domain/models/bike_bar_style.dart';
import 'package:bicycle_mileage_tracker/state/providers.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('resolvedBellSoundProvider follows favorite bike and respects custom overrides',
      () async {
    final db = AppDatabase(NativeDatabase.memory());
    final repo = TrackerRepository(db);

    final cargoId = await repo.addBike(
      name: 'Family Cargo Hauler',
      bikeType: 'E-Cargo Bike',
      iconStyle: BikeBarStyle.tarranT1Pro.storageKey,
    );
    final touringId = await repo.addBike(
      name: 'Classic Touring Rig',
      bikeType: 'Touring',
      iconStyle: BikeBarStyle.univegaGranTurismo.storageKey,
    );

    final bikes = await repo.watchAllBikes().first;
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        bikesStreamProvider.overrideWith((ref) => Stream.value(bikes)),
      ],
    );
    final bikesSub = container.listen(bikesStreamProvider, (_, _) {});
    final bellSub = container.listen(resolvedBellSoundProvider, (_, _) {});
    addTearDown(() async {
      bellSub.close();
      bikesSub.close();
      container.dispose();
      await db.close();
    });

    await container.read(bikesStreamProvider.future);

    // No favorite set & no override -> defaults to Classic Bright Brass Ding
    var resolved = container.read(resolvedBellSoundProvider);
    expect(resolved.style, BikeBarStyle.classic);
    expect(resolved.isCustomOverride, isFalse);
    expect(resolved.isSilent, isFalse);
    expect(resolved.channelKey, 'classic');

    // Star Tarran T1 Pro -> follows Electric Smart Chime
    await container.read(favoriteBikeIdProvider.notifier).setBikeId(cargoId);
    resolved = container.read(resolvedBellSoundProvider);
    expect(resolved.style, BikeBarStyle.tarranT1Pro);
    expect(resolved.favoriteBikeName, 'Family Cargo Hauler');
    expect(resolved.channelKey, 'tarranT1Pro');

    // Star Univega -> switches to Vintage 70s Steel Ding
    await container.read(favoriteBikeIdProvider.notifier).setBikeId(touringId);
    resolved = container.read(resolvedBellSoundProvider);
    expect(resolved.style, BikeBarStyle.univegaGranTurismo);
    expect(resolved.channelKey, 'univegaGranTurismo');

    // Custom override to MTB -> ignores favorite bike
    await container
        .read(notificationBellOverrideProvider.notifier)
        .setOverride(BikeBarStyle.mtb.storageKey);
    resolved = container.read(resolvedBellSoundProvider);
    expect(resolved.style, BikeBarStyle.mtb);
    expect(resolved.isCustomOverride, isTrue);
    expect(resolved.isSilent, isFalse);
    expect(resolved.channelKey, 'mtb');

    // Silent override -> mutes bell sound
    await container
        .read(notificationBellOverrideProvider.notifier)
        .setOverride(kBellSoundSilentKey);
    resolved = container.read(resolvedBellSoundProvider);
    expect(resolved.style, isNull);
    expect(resolved.isSilent, isTrue);
    expect(resolved.channelKey, kBellSoundSilentKey);

    // Clear override -> resumes following Univega favorite bike
    await container
        .read(notificationBellOverrideProvider.notifier)
        .setOverride(null);
    resolved = container.read(resolvedBellSoundProvider);
    expect(resolved.style, BikeBarStyle.univegaGranTurismo);
    expect(resolved.isCustomOverride, isFalse);
    expect(resolved.isSilent, isFalse);
  });
}
