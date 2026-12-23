import 'dart:io';

import 'package:bicycle_mileage_tracker/domain/services/strava_csv_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('StravaCsvParser', () {
    test('parses duplicate Distance columns, filters non-cycling, and deduplicates', () {
      const sampleCsv = '''
Activity ID,Activity Date,Activity Name,Activity Type,Elapsed Time,Distance,Activity Gear,Moving Time,Distance,Elevation Gain,Bike
101,"Jan 12, 2026, 2:15:00 PM",Morning Loop,Ride,3600,32.19,Tarmac SL7,3400,32186.9,410.5,111
102,"Jan 13, 2026, 7:00:00 AM",Easy 5K,Run,1500,5.00,,1480,5000.0,30.0,
103,"Jan 15, 2026, 4:30:00 PM",Gravel Grind,Gravel Ride,5400,48.28,Canyon Grail,5100,48280.3,820.0,222
104,"Jan 18, 2026, 9:00:00 AM",Already Imported,Ride,3000,25.00,Tarmac SL7,2900,25000.0,200.0,111
''';

      final result = StravaCsvParser.parse(
        sampleCsv,
        existingStravaActivityIds: {'104'},
      );

      expect(result.usedDuplicateDistanceColumn, isTrue);
      expect(result.detectedDistanceUnit, CsvDistanceUnit.meters);
      expect(result.skippedNonCyclingCount, 1);
      expect(result.skippedNonCyclingByType['Run'], 1);
      expect(result.activities.length, 3);
      expect(result.newActivities.length, 2);
      expect(result.duplicateCount, 1);

      final first = result.activities.first;
      expect(first.activityId, '101');
      expect(first.gearName, 'Tarmac SL7');
      expect(first.distanceMeters(result.detectedDistanceUnit), closeTo(32186.9, 0.01));
      expect(first.elevationGainMeters, closeTo(410.5, 0.01));

      final gearSummaries = result.buildGearSummaries();
      expect(gearSummaries.length, 2);
      final tarmacGroup =
          gearSummaries.firstWhere((g) => g.gearKey == 'Tarmac SL7');
      expect(tarmacGroup.newRideCount, 1);
      expect(tarmacGroup.duplicateRideCount, 1);
    });

    test('falls back to Bike column when Activity Gear is blank and infers km for single small-value column', () {
      const csv = '''
Activity ID,Activity Date,Activity Name,Activity Type,Distance,Activity Gear,Bike
201,2026-03-01 08:30:00,Commute,Ride,14.5,,987654
202,2026-03-02 08:30:00,Commute Return,Ride,15.2,,
''';

      final result = StravaCsvParser.parse(csv);

      expect(result.usedDuplicateDistanceColumn, isFalse);
      expect(result.detectedDistanceUnit, CsvDistanceUnit.kilometers);
      expect(result.activities.length, 2);
      expect(result.activities[0].gearName, '987654');
      expect(result.activities[1].gearName, '');
      expect(
        result.activities[0].distanceMeters(result.detectedDistanceUnit),
        closeTo(14500.0, 0.01),
      );
    });

    test('parses bundled sample_data/sample_strava_activities.csv fixture', () {
      final file = File('sample_data/sample_strava_activities.csv');
      expect(file.existsSync(), isTrue);

      final result = StravaCsvParser.parse(file.readAsStringSync());
      expect(result.usedDuplicateDistanceColumn, isTrue);
      expect(result.detectedDistanceUnit, CsvDistanceUnit.meters);
      expect(result.skippedNonCyclingCount, 1); // 1 Run row skipped
      expect(result.newActivities.length, 6); // 6 cycling activities
      expect(result.buildGearSummaries().length, 3); // 3 unique bikes
    });
  });
}
