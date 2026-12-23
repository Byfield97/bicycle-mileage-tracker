import '../../data/database/app_database.dart';
import 'distance_unit.dart';

class ComponentCategoryPreset {
  const ComponentCategoryPreset({
    required this.name,
    this.suggestedIntervalMiles,
  });

  final String name;
  final double? suggestedIntervalMiles;

  double? get suggestedIntervalMeters => suggestedIntervalMiles == null
      ? null
      : DistanceUnit.miles.toMeters(suggestedIntervalMiles!);
}

const List<String> kBikeTypes = [
  'Road',
  'Gravel',
  'Mountain',
  'Cargo Bike',
  'E-Cargo Bike',
  'E-Bike',
  'Commuter',
  'Hybrid',
  'Touring',
  'Time Trial / Tri',
  'Track',
  'Indoor Trainer',
  'Other',
];

/// Model years offered in the bicycle configurator dropdown (next model year
/// back to 1950 to accommodate classic/vintage bicycles).
List<int> getBikeModelYears() {
  final maxYear = DateTime.now().year + 1;
  return [for (var y = maxYear; y >= 1950; y--) y];
}

/// Formats a bicycle's Year / Brand / Model cleanly, falling back to legacy
/// `brandModel` when structured fields are empty.
String formatBikeMakeModel(Bike bike) {
  final parts = <String>[
    if (bike.modelYear != null) '${bike.modelYear}',
    if (bike.brand.trim().isNotEmpty) bike.brand.trim(),
    if (bike.model.trim().isNotEmpty) bike.model.trim(),
  ];
  if (parts.isNotEmpty) {
    return parts.join(' ');
  }
  return bike.brandModel.trim();
}

const List<ComponentCategoryPreset> kComponentCategories = [
  ComponentCategoryPreset(name: 'Chain', suggestedIntervalMiles: 2000),
  ComponentCategoryPreset(name: 'Cassette', suggestedIntervalMiles: 6000),
  ComponentCategoryPreset(name: 'Chainrings', suggestedIntervalMiles: 10000),
  ComponentCategoryPreset(name: 'Front Tire', suggestedIntervalMiles: 3500),
  ComponentCategoryPreset(name: 'Rear Tire', suggestedIntervalMiles: 2500),
  ComponentCategoryPreset(name: 'Brake Pads', suggestedIntervalMiles: 1500),
  ComponentCategoryPreset(name: 'Brake Rotors', suggestedIntervalMiles: 8000),
  ComponentCategoryPreset(name: 'Tubeless Sealant', suggestedIntervalMiles: 1000),
  ComponentCategoryPreset(name: 'Fork', suggestedIntervalMiles: 1000),
  ComponentCategoryPreset(name: 'Rear Shock', suggestedIntervalMiles: 1000),
  ComponentCategoryPreset(name: 'Bottom Bracket', suggestedIntervalMiles: 5000),
  ComponentCategoryPreset(name: 'Headset', suggestedIntervalMiles: 6000),
  ComponentCategoryPreset(name: 'Cables & Housing', suggestedIntervalMiles: 4000),
  ComponentCategoryPreset(name: 'Bar Tape / Grips', suggestedIntervalMiles: 2500),
  ComponentCategoryPreset(name: 'Wheelset', suggestedIntervalMiles: 10000),
  ComponentCategoryPreset(name: 'Saddle', suggestedIntervalMiles: null),
  ComponentCategoryPreset(name: 'Pedals', suggestedIntervalMiles: 6000),
  ComponentCategoryPreset(name: 'Derailleur', suggestedIntervalMiles: 5000),
  ComponentCategoryPreset(name: 'Other', suggestedIntervalMiles: null),
];

ComponentCategoryPreset? findCategoryPreset(String category) {
  for (final preset in kComponentCategories) {
    if (preset.name.toLowerCase() == category.toLowerCase()) {
      return preset;
    }
  }
  return null;
}
