import '../../data/database/app_database.dart';

/// Bicycle icon, workshop diagram & bell sound styles ported 1:1 from Mac BikeBar.
enum BikeBarStyle {
  classic(
    storageKey: 'classic',
    displayName: 'Classic',
    bellDisplayName: 'Bright Brass Ding',
    bellDescription: 'Original bright brass single "ding!"',
    designWidth: 30.0,
    designHeight: 18.0,
    supportsCompanion: false,
    hasLandingGear: false,
  ),
  road(
    storageKey: 'road',
    displayName: 'Road Bike',
    bellDisplayName: 'Titanium Ting-Ting',
    bellDescription: 'Minimalist high-pitched crystalline double "ting-ting!"',
    designWidth: 30.0,
    designHeight: 18.0,
    supportsCompanion: false,
    hasLandingGear: false,
  ),
  mtb(
    storageKey: 'mtb',
    displayName: 'MTB',
    bellDisplayName: 'Trail Brass Clink-Clink',
    bellDescription: 'Rugged brass trail bell with warm beating overtones',
    designWidth: 32.0,
    designHeight: 18.0,
    supportsCompanion: false,
    hasLandingGear: false,
  ),
  longTailCargo(
    storageKey: 'longTailCargo',
    displayName: 'Long-Tail Cargo',
    bellDisplayName: 'Cruiser Twin Ding-Dong',
    bellDescription: 'Oversized C6 → G#5 major-third twin brass domes',
    designWidth: 36.0,
    designHeight: 18.0,
    supportsCompanion: true,
    hasLandingGear: false,
  ),
  tarranT1Pro(
    storageKey: 'tarranT1Pro',
    displayName: 'Tarran T1 Pro',
    bellDisplayName: 'Electric Smart Chime',
    bellDescription: 'Clean ascending E6 → B6 fifth with glassy shimmer',
    designWidth: 38.0,
    designHeight: 18.0,
    supportsCompanion: true,
    hasLandingGear: true,
  ),
  univegaGranTurismo(
    storageKey: 'univegaGranTurismo',
    displayName: 'Univega Gran Turismo',
    bellDisplayName: 'Vintage 70s Steel Ding',
    bellDescription: 'Warm aged-brass sidepull "ding-DING!" shimmer',
    designWidth: 34.0,
    designHeight: 18.0,
    supportsCompanion: false,
    hasLandingGear: false,
  );

  const BikeBarStyle({
    required this.storageKey,
    required this.displayName,
    required this.bellDisplayName,
    required this.bellDescription,
    required this.designWidth,
    required this.designHeight,
    required this.supportsCompanion,
    required this.hasLandingGear,
  });

  final String storageKey;
  final String displayName;
  final String bellDisplayName;
  final String bellDescription;
  final double designWidth;
  final double designHeight;
  final bool supportsCompanion;
  final bool hasLandingGear;

  static BikeBarStyle? tryFromStorageKey(String? key) {
    if (key == null || key.trim().isEmpty) return null;
    for (final s in BikeBarStyle.values) {
      if (s.storageKey == key) return s;
    }
    return null;
  }
}

/// Cargo loads and companions supported on Long-Tail Cargo and Tarran T1 Pro.
enum BikeBarCompanion {
  none('none', 'None'),
  dog('dog', 'Dog'),
  cat('cat', 'Cat'),
  dogAndCat('dogAndCat', 'Dog & Cat'),
  kid('kid', 'Kid'),
  groceries('groceries', 'Groceries'),
  cargoBoxes('cargoBoxes', 'Cargo Boxes');

  const BikeBarCompanion(this.storageKey, this.displayName);

  final String storageKey;
  final String displayName;

  static BikeBarCompanion fromStorageKey(String? key) {
    if (key == null || key.trim().isEmpty) return BikeBarCompanion.none;
    for (final c in BikeBarCompanion.values) {
      if (c.storageKey == key) return c;
    }
    return BikeBarCompanion.none;
  }
}

/// Resolves a bike's configured [BikeBarStyle], falling back to intelligent
/// auto-detection from the bike's name, brand, model, or bike type so existing
/// bikes automatically get their best matching BikeBar silhouette.
BikeBarStyle resolveBikeBarStyle(Bike bike) {
  final explicit = BikeBarStyle.tryFromStorageKey(bike.iconStyle);
  if (explicit != null) return explicit;
  return inferBikeBarStyle(
    name: bike.name,
    brand: bike.brand,
    model: bike.model,
    bikeType: bike.bikeType,
  );
}

BikeBarStyle inferBikeBarStyle({
  String name = '',
  String brand = '',
  String model = '',
  String bikeType = '',
}) {
  final combined = '$name $brand $model'.toLowerCase();
  final typeLower = bikeType.toLowerCase();

  if (combined.contains('tarran') || combined.contains('t1 pro')) {
    return BikeBarStyle.tarranT1Pro;
  }
  if (combined.contains('univega') || combined.contains('gran turismo')) {
    return BikeBarStyle.univegaGranTurismo;
  }
  if (typeLower.contains('e-cargo') || combined.contains('front-load') || combined.contains('urban arrow')) {
    return BikeBarStyle.tarranT1Pro;
  }
  if (typeLower.contains('cargo') || combined.contains('long-tail') || combined.contains('xtracycle')) {
    return BikeBarStyle.longTailCargo;
  }
  if (typeLower.contains('mountain') || combined.contains('mtb') || combined.contains('trail')) {
    return BikeBarStyle.mtb;
  }
  if (typeLower.contains('road') ||
      typeLower.contains('gravel') ||
      typeLower.contains('time trial') ||
      typeLower.contains('track')) {
    return BikeBarStyle.road;
  }
  if (typeLower.contains('touring')) {
    return BikeBarStyle.univegaGranTurismo;
  }
  return BikeBarStyle.classic;
}

BikeBarCompanion resolveBikeBarCompanion(Bike bike) {
  final style = resolveBikeBarStyle(bike);
  if (!style.supportsCompanion) return BikeBarCompanion.none;
  return BikeBarCompanion.fromStorageKey(bike.iconCompanion);
}
