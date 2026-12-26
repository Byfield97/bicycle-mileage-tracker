import 'package:intl/intl.dart';

enum DistanceUnit {
  miles(
    label: 'Miles',
    shortLabel: 'mi',
    metersPerUnit: 1609.344,
    storageKey: 'miles',
  ),
  kilometers(
    label: 'Kilometers',
    shortLabel: 'km',
    metersPerUnit: 1000.0,
    storageKey: 'kilometers',
  );

  const DistanceUnit({
    required this.label,
    required this.shortLabel,
    required this.metersPerUnit,
    required this.storageKey,
  });

  final String label;
  final String shortLabel;
  final double metersPerUnit;
  final String storageKey;

  double fromMeters(double meters) => meters / metersPerUnit;

  double toMeters(double valueInUnit) => valueInUnit * metersPerUnit;

  String format(double meters, {int decimals = 1, bool includeUnit = true}) {
    final value = fromMeters(meters);
    final pattern = decimals <= 0
        ? '#,##0'
        : '#,##0.${List.filled(decimals, '0').join()}';
    final formatted = NumberFormat(pattern).format(value);
    return includeUnit ? '$formatted $shortLabel' : formatted;
  }

  String get elevationShortLabel => this == DistanceUnit.miles ? 'ft' : 'm';

  double elevationFromMeters(double meters) =>
      this == DistanceUnit.miles ? meters * 3.280839895 : meters;

  double elevationToMeters(double valueInUnit) =>
      this == DistanceUnit.miles ? valueInUnit / 3.280839895 : valueInUnit;

  String formatElevation(double meters) {
    final val = elevationFromMeters(meters);
    return '${NumberFormat('#,##0').format(val)} $elevationShortLabel';
  }

  static DistanceUnit fromStorageKey(String? key) {
    return DistanceUnit.values.firstWhere(
      (u) => u.storageKey == key,
      orElse: () => DistanceUnit.miles,
    );
  }
}
