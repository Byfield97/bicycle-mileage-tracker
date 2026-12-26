import 'package:bicycle_mileage_tracker/data/database/app_database.dart';
import 'package:bicycle_mileage_tracker/data/repositories/tracker_repository.dart';
import 'package:bicycle_mileage_tracker/domain/models/bike_bar_style.dart';
import 'package:bicycle_mileage_tracker/state/providers.dart';
import 'package:bicycle_mileage_tracker/ui/platform/window_chrome.dart';
import 'package:bicycle_mileage_tracker/ui/theme/app_theme.dart';
import 'package:bicycle_mileage_tracker/ui/widgets/bicycle_app_icon.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('resolvedAppIconConfigProvider matches favorite bike model and color modes',
      () async {
    final db = AppDatabase(NativeDatabase.memory());
    final repo = TrackerRepository(db);

    final cargoId = await repo.addBike(
      name: 'Tarran T1 Pro',
      bikeType: 'E-Cargo Bike',
      iconStyle: BikeBarStyle.tarranT1Pro.storageKey,
      iconCompanion: BikeBarCompanion.dog.storageKey,
      accentColorHex: '#FF2D55',
    );
    final mtbId = await repo.addBike(
      name: 'Stumpjumper',
      bikeType: 'Mountain',
      iconStyle: BikeBarStyle.mtb.storageKey,
    );

    final bikes = await repo.watchAllBikes().first;
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        bikesStreamProvider.overrideWith((ref) => Stream.value(bikes)),
      ],
    );
    final bikesSub = container.listen(bikesStreamProvider, (_, _) {});
    final iconSub = container.listen(resolvedAppIconConfigProvider, (_, _) {});
    addTearDown(() async {
      iconSub.close();
      bikesSub.close();
      container.dispose();
      await db.close();
    });

    // Wait for initial bikes stream emission.
    await container.read(bikesStreamProvider.future);

    // Default: Road silhouette + Apple system blue (app accent default).
    var cfg = container.read(resolvedAppIconConfigProvider);
    expect(cfg.style, BikeBarStyle.road);
    expect(cfg.companion, BikeBarCompanion.none);
    expect(cfg.backgroundColor.toARGB32(), AppTheme.systemBlue.toARGB32());
    expect(cfg.favoriteBikeName, isNull);

    // Custom app accent updates icon background when color mode is appAccent.
    await container
        .read(customAppAccentColorProvider.notifier)
        .setColor(const Color(0xFF34C759));
    cfg = container.read(resolvedAppIconConfigProvider);
    expect(cfg.backgroundColor.toARGB32(), const Color(0xFF34C759).toARGB32());

    // Star the cargo bike -> silhouette + companion match it; background still app accent.
    await container.read(favoriteBikeIdProvider.notifier).setBikeId(cargoId);
    cfg = container.read(resolvedAppIconConfigProvider);
    expect(cfg.style, BikeBarStyle.tarranT1Pro);
    expect(cfg.companion, BikeBarCompanion.dog);
    expect(cfg.favoriteBikeName, 'Tarran T1 Pro');
    expect(cfg.backgroundColor.toARGB32(), const Color(0xFF34C759).toARGB32());

    // Switch color mode to favoriteBikeColor -> picks up #FF2D55.
    await container
        .read(appIconColorModeProvider.notifier)
        .setMode(AppIconColorMode.favoriteBikeColor);
    cfg = container.read(resolvedAppIconConfigProvider);
    expect(cfg.backgroundColor.toARGB32(), const Color(0xFFFF2D55).toARGB32());

    // Star MTB (no custom accent) -> falls back to custom app accent.
    await container.read(favoriteBikeIdProvider.notifier).setBikeId(mtbId);
    cfg = container.read(resolvedAppIconConfigProvider);
    expect(cfg.style, BikeBarStyle.mtb);
    expect(cfg.companion, BikeBarCompanion.none);
    expect(cfg.backgroundColor.toARGB32(), const Color(0xFF34C759).toARGB32());

    // Switch bike mode to defaultBike & color mode to defaultBlue.
    await container
        .read(appIconBikeModeProvider.notifier)
        .setMode(AppIconBikeMode.defaultBike);
    await container
        .read(appIconColorModeProvider.notifier)
        .setMode(AppIconColorMode.defaultBlue);
    cfg = container.read(resolvedAppIconConfigProvider);
    expect(cfg.style, BikeBarStyle.road);
    expect(cfg.backgroundColor.toARGB32(), AppTheme.systemBlue.toARGB32());
  });

  testWidgets('renderAppIconPngBytes produces a valid PNG', (tester) async {
    final bytes = await tester.runAsync(
      () => renderAppIconPngBytes(
        style: BikeBarStyle.tarranT1Pro,
        companion: BikeBarCompanion.dog,
        backgroundColor: const Color(0xFFFF6B35),
        pixelSize: 128,
      ),
    );

    expect(bytes, isNotNull);
    expect(bytes!.length, greaterThan(500));
    // PNG magic header: 89 50 4E 47
    expect(bytes.sublist(0, 4), [0x89, 0x50, 0x4E, 0x47]);
  });
}
