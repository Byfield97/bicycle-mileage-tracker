import 'package:csv/csv.dart';
import 'package:intl/intl.dart';

enum CsvDistanceUnit {
  meters('Meters (m)'),
  kilometers('Kilometers (km)'),
  miles('Miles (mi)');

  const CsvDistanceUnit(this.label);
  final String label;

  double toMeters(double rawValue) {
    switch (this) {
      case CsvDistanceUnit.meters:
        return rawValue;
      case CsvDistanceUnit.kilometers:
        return rawValue * 1000.0;
      case CsvDistanceUnit.miles:
        return rawValue * 1609.344;
    }
  }
}

class ParsedStravaActivity {
  const ParsedStravaActivity({
    required this.activityId,
    required this.rideDate,
    required this.name,
    required this.activityType,
    required this.rawDistance,
    required this.gearName,
    this.movingTimeSeconds,
    this.elevationGainMeters,
    this.description = '',
    required this.isDuplicate,
  });

  final String activityId;
  final DateTime rideDate;
  final String name;
  final String activityType;
  final double rawDistance;
  final String gearName; // empty string if unassigned in Strava
  final int? movingTimeSeconds;
  final double? elevationGainMeters;
  final String description;
  final bool isDuplicate;

  double distanceMeters(CsvDistanceUnit unit) => unit.toMeters(rawDistance);
}

class StravaGearGroupSummary {
  const StravaGearGroupSummary({
    required this.gearKey,
    required this.displayLabel,
    required this.newRideCount,
    required this.duplicateRideCount,
    required this.totalRawDistance,
  });

  /// Exact gear string from CSV (`''` when Strava had no bike assigned).
  final String gearKey;
  final String displayLabel;
  final int newRideCount;
  final int duplicateRideCount;
  final double totalRawDistance;

  double totalMeters(CsvDistanceUnit unit) => unit.toMeters(totalRawDistance);
}

class StravaCsvParseResult {
  const StravaCsvParseResult({
    required this.activities,
    required this.detectedDistanceUnit,
    required this.totalRowsRead,
    required this.skippedNonCyclingCount,
    required this.skippedInvalidCount,
    required this.skippedNonCyclingByType,
    required this.warnings,
    required this.usedDuplicateDistanceColumn,
  });

  final List<ParsedStravaActivity> activities;
  final CsvDistanceUnit detectedDistanceUnit;
  final int totalRowsRead;
  final int skippedNonCyclingCount;
  final int skippedInvalidCount;
  final Map<String, int> skippedNonCyclingByType;
  final List<String> warnings;
  final bool usedDuplicateDistanceColumn;

  List<ParsedStravaActivity> get newActivities =>
      activities.where((a) => !a.isDuplicate).toList();

  int get duplicateCount => activities.where((a) => a.isDuplicate).length;

  List<StravaGearGroupSummary> buildGearSummaries() {
    final map = <String, List<ParsedStravaActivity>>{};
    for (final act in activities) {
      map.putIfAbsent(act.gearName, () => []).add(act);
    }

    final summaries = map.entries.map((entry) {
      final key = entry.key;
      final list = entry.value;
      final newOnes = list.where((a) => !a.isDuplicate).toList();
      final dupes = list.length - newOnes.length;
      final rawSum = newOnes.fold<double>(0.0, (s, a) => s + a.rawDistance);
      return StravaGearGroupSummary(
        gearKey: key,
        displayLabel: key.isEmpty ? 'Unassigned (No Gear in Strava)' : key,
        newRideCount: newOnes.length,
        duplicateRideCount: dupes,
        totalRawDistance: rawSum,
      );
    }).toList();

    summaries.sort((a, b) {
      if (a.gearKey.isEmpty != b.gearKey.isEmpty) {
        return a.gearKey.isEmpty ? 1 : -1;
      }
      final countCmp = b.newRideCount.compareTo(a.newRideCount);
      if (countCmp != 0) return countCmp;
      return a.displayLabel.toLowerCase().compareTo(b.displayLabel.toLowerCase());
    });
    return summaries;
  }
}

class StravaCsvParser {
  const StravaCsvParser._();

  static const Set<String> cyclingActivityTypes = {
    'ride',
    'gravel ride',
    'mountain bike ride',
    'virtual ride',
    'e-bike ride',
    'e-mountain bike ride',
    'ebikeride',
    'emountainbikeride',
    'velomobile',
    'handcycle',
    'cycling',
    'bike',
  };

  static final List<DateFormat> _stravaDateFormats = [
    DateFormat('MMM d, yyyy, h:mm:ss a', 'en_US'),
    DateFormat('MMM d, yyyy, HH:mm:ss', 'en_US'),
    DateFormat('MMMM d, yyyy, h:mm:ss a', 'en_US'),
    DateFormat('yyyy-MM-dd HH:mm:ss'),
    DateFormat('yyyy-MM-dd'),
    DateFormat('MM/dd/yyyy HH:mm:ss'),
    DateFormat('MM/dd/yyyy'),
  ];

  static StravaCsvParseResult parse(
    String csvContent, {
    Set<String> existingStravaActivityIds = const {},
    bool includeAllActivityTypes = false,
  }) {
    final cleanedContent = _stripBom(csvContent);
    if (cleanedContent.trim().isEmpty) {
      throw const FormatException('The CSV file is empty.');
    }

    final rows = Csv(
      autoDetect: true,
      skipEmptyLines: true,
      dynamicTyping: false,
    ).decode(cleanedContent);

    if (rows.length < 2) {
      throw const FormatException(
        'The CSV file does not contain header and activity rows.',
      );
    }

    final headers = rows.first.map((c) => c.toString().trim()).toList();
    final lowerHeaders = headers.map((h) => h.toLowerCase()).toList();

    final idIndex = _findFirstHeader(lowerHeaders, [
      'activity id',
      'id',
    ]);
    final dateIndex = _findFirstHeader(lowerHeaders, [
      'activity date',
      'date',
      'start date',
      'start_date',
      'start_date_local',
    ]);
    final nameIndex = _findFirstHeader(lowerHeaders, [
      'activity name',
      'name',
      'title',
    ]);
    final typeIndex = _findFirstHeader(lowerHeaders, [
      'activity type',
      'type',
      'sport type',
      'sport_type',
    ]);
    final gearIndex = _findFirstHeader(lowerHeaders, [
      'activity gear',
      'gear',
      'gear name',
    ]);
    final bikeIndex = _findFirstHeader(lowerHeaders, [
      'bike',
      'bike name',
    ]);
    final movingTimeIndex = _findFirstHeader(lowerHeaders, [
      'moving time',
      'moving_time',
      'elapsed time',
    ]);
    final elevationIndex = _findFirstHeader(lowerHeaders, [
      'elevation gain',
      'total_elevation_gain',
      'elevation',
    ]);
    final descriptionIndex = _findFirstHeader(lowerHeaders, [
      'activity description',
      'description',
    ]);

    final distanceIndices = <int>[];
    for (var i = 0; i < lowerHeaders.length; i++) {
      if (lowerHeaders[i] == 'distance') {
        distanceIndices.add(i);
      }
    }

    if (dateIndex == null) {
      throw const FormatException(
        'Missing required "Activity Date" column. Please export activities.csv from Strava.',
      );
    }
    if (distanceIndices.isEmpty) {
      throw const FormatException(
        'Missing required "Distance" column. Please export activities.csv from Strava.',
      );
    }

    final dataRows = rows.skip(1).toList();
    final warnings = <String>[];

    // Resolve Strava's duplicate "Distance" columns:
    // Standard Strava bulk export has column 6 "Distance" (in km, e.g. 32.45)
    // and column ~18 "Distance" (in meters, e.g. 32450.2).
    final distanceSelection = _selectDistanceColumn(dataRows, distanceIndices);
    final chosenDistanceIndex = distanceSelection.columnIndex;
    final detectedUnit = distanceSelection.detectedUnit;
    final usedDuplicate = distanceIndices.length > 1;

    final activities = <ParsedStravaActivity>[];
    var skippedNonCycling = 0;
    var skippedInvalid = 0;
    final skippedByType = <String, int>{};

    for (var rowIdx = 0; rowIdx < dataRows.length; rowIdx++) {
      final row = dataRows[rowIdx];
      final rawType = _cell(row, typeIndex);
      final activityType = rawType.isEmpty ? 'Ride' : rawType;

      if (!includeAllActivityTypes &&
          typeIndex != null &&
          !_isCyclingType(activityType)) {
        skippedNonCycling++;
        skippedByType[activityType] = (skippedByType[activityType] ?? 0) + 1;
        continue;
      }

      final rawDate = _cell(row, dateIndex);
      final parsedDate = parseStravaDate(rawDate);
      if (parsedDate == null) {
        skippedInvalid++;
        if (warnings.length < 5) {
          warnings.add('Row ${rowIdx + 2}: could not parse date "$rawDate".');
        }
        continue;
      }

      final rawDistStr = _cell(row, chosenDistanceIndex);
      final rawDistance = _parseNumber(rawDistStr);
      if (rawDistance == null || rawDistance < 0) {
        skippedInvalid++;
        if (warnings.length < 5) {
          warnings.add(
            'Row ${rowIdx + 2}: invalid distance "$rawDistStr".',
          );
        }
        continue;
      }

      final rawId = _cell(row, idIndex);
      final activityName = _cell(row, nameIndex);
      final effectiveId = rawId.isNotEmpty
          ? rawId
          : 'csv_${parsedDate.toUtc().millisecondsSinceEpoch}_${rawDistance.toStringAsFixed(2)}_${activityName.hashCode}';

      var gearName = _cell(row, gearIndex);
      if (gearName.isEmpty) {
        final fallbackBike = _cell(row, bikeIndex);
        if (fallbackBike.isNotEmpty) {
          gearName = fallbackBike;
        }
      }

      final movingTimeDouble = _parseNumber(_cell(row, movingTimeIndex));
      final elevationDouble = _parseNumber(_cell(row, elevationIndex));
      final description = _cell(row, descriptionIndex);

      activities.add(
        ParsedStravaActivity(
          activityId: effectiveId,
          rideDate: parsedDate,
          name: activityName.isEmpty ? activityType : activityName,
          activityType: activityType,
          rawDistance: rawDistance,
          gearName: gearName,
          movingTimeSeconds: movingTimeDouble?.round(),
          elevationGainMeters: elevationDouble,
          description: description,
          isDuplicate: existingStravaActivityIds.contains(effectiveId),
        ),
      );
    }

    return StravaCsvParseResult(
      activities: activities,
      detectedDistanceUnit: detectedUnit,
      totalRowsRead: dataRows.length,
      skippedNonCyclingCount: skippedNonCycling,
      skippedInvalidCount: skippedInvalid,
      skippedNonCyclingByType: skippedByType,
      warnings: warnings,
      usedDuplicateDistanceColumn: usedDuplicate,
    );
  }

  static _DistanceColumnSelection _selectDistanceColumn(
    List<List<dynamic>> dataRows,
    List<int> distanceIndices,
  ) {
    if (distanceIndices.length >= 2) {
      final firstIdx = distanceIndices.first;
      final secondIdx = distanceIndices[1];
      var metersRatioMatches = 0;
      var checked = 0;

      for (final row in dataRows) {
        final v1 = _parseNumber(_cell(row, firstIdx));
        final v2 = _parseNumber(_cell(row, secondIdx));
        if (v1 != null && v2 != null && v1 > 0.1 && v2 > 10) {
          checked++;
          final ratio = v2 / v1;
          if (ratio > 800 && ratio < 1200) {
            metersRatioMatches++;
          }
          if (checked >= 20) break;
        }
      }

      if (checked > 0 && metersRatioMatches >= (checked / 2)) {
        return _DistanceColumnSelection(
          columnIndex: secondIdx,
          detectedUnit: CsvDistanceUnit.meters,
        );
      }

      // Check reverse just in case a custom export put meters first
      var reverseMatches = 0;
      for (final row in dataRows.take(25)) {
        final v1 = _parseNumber(_cell(row, firstIdx));
        final v2 = _parseNumber(_cell(row, secondIdx));
        if (v1 != null && v2 != null && v2 > 0.1 && v1 > 10) {
          final ratio = v1 / v2;
          if (ratio > 800 && ratio < 1200) {
            reverseMatches++;
          }
        }
      }
      if (reverseMatches > 0) {
        return _DistanceColumnSelection(
          columnIndex: firstIdx,
          detectedUnit: CsvDistanceUnit.meters,
        );
      }
    }

    // Single Distance column: infer meters vs kilometers from median magnitude.
    // Cycling rides in meters are typically > 1,000 (e.g. 25,000 m), while
    // rides in km are typically < 500 (e.g. 25.0 km).
    final idx = distanceIndices.first;
    final sampleValues = <double>[];
    for (final row in dataRows) {
      final v = _parseNumber(_cell(row, idx));
      if (v != null && v > 0) {
        sampleValues.add(v);
        if (sampleValues.length >= 50) break;
      }
    }

    if (sampleValues.isEmpty) {
      return _DistanceColumnSelection(
        columnIndex: idx,
        detectedUnit: CsvDistanceUnit.meters,
      );
    }

    sampleValues.sort();
    final median = sampleValues[sampleValues.length ~/ 2];
    final unit =
        median >= 500 ? CsvDistanceUnit.meters : CsvDistanceUnit.kilometers;
    return _DistanceColumnSelection(columnIndex: idx, detectedUnit: unit);
  }

  static bool _isCyclingType(String type) {
    final normalized = type.trim().toLowerCase();
    if (cyclingActivityTypes.contains(normalized)) return true;
    return normalized.contains('ride') || normalized.contains('cycling');
  }

  static DateTime? parseStravaDate(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

    // Try ISO-8601 first
    final iso = DateTime.tryParse(trimmed);
    if (iso != null) {
      return iso.isUtc ? iso.toLocal() : iso;
    }

    for (final fmt in _stravaDateFormats) {
      try {
        // Strava bulk exports write timestamps in UTC; parse cleanly to local DateTime
        final parsed = fmt.parseLoose(trimmed);
        return parsed;
      } catch (_) {
        // try next format
      }
    }
    return null;
  }

  static int? _findFirstHeader(
    List<String> lowerHeaders,
    List<String> candidates,
  ) {
    for (final candidate in candidates) {
      final index = lowerHeaders.indexOf(candidate);
      if (index != -1) return index;
    }
    return null;
  }

  static String _cell(List<dynamic> row, int? index) {
    if (index == null || index < 0 || index >= row.length) return '';
    return row[index]?.toString().trim() ?? '';
  }

  static double? _parseNumber(String raw) {
    if (raw.isEmpty) return null;
    // Strip thousands commas (e.g. "1,234.5" -> "1234.5")
    final normalized = raw.replaceAll(',', '').trim();
    return double.tryParse(normalized);
  }

  static String _stripBom(String input) {
    if (input.startsWith('\uFEFF')) {
      return input.substring(1);
    }
    return input;
  }
}

class _DistanceColumnSelection {
  const _DistanceColumnSelection({
    required this.columnIndex,
    required this.detectedUnit,
  });

  final int columnIndex;
  final CsvDistanceUnit detectedUnit;
}
