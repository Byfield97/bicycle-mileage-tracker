import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:uuid/uuid.dart';

import 'tables.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [Bikes, Components, ServiceEvents, Rides, SyncTombstones])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
      : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 5;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) async {
          await m.createAll();
        },
        onUpgrade: (Migrator m, int from, int to) async {
          if (from < 2) {
            // SQLite forbids ALTER TABLE ... ADD COLUMN with non-constant
            // defaults like strftime('%s', CURRENT_TIMESTAMP). Use literal
            // constant defaults and idempotent column checks so existing v1
            // databases upgrade cleanly.
            final nowSeconds =
                DateTime.now().toUtc().millisecondsSinceEpoch ~/ 1000;

            await _addColumnIfMissing(
              'bikes',
              'sync_id',
              "TEXT NOT NULL DEFAULT ''",
            );
            await _addColumnIfMissing(
              'bikes',
              'photo_file_name',
              'TEXT NULL',
            );
            await _addColumnIfMissing(
              'bikes',
              'updated_at',
              'INTEGER NOT NULL DEFAULT $nowSeconds',
            );

            await _addColumnIfMissing(
              'components',
              'sync_id',
              "TEXT NOT NULL DEFAULT ''",
            );
            await _addColumnIfMissing(
              'components',
              'updated_at',
              'INTEGER NOT NULL DEFAULT $nowSeconds',
            );

            await _addColumnIfMissing(
              'service_events',
              'sync_id',
              "TEXT NOT NULL DEFAULT ''",
            );
            await _addColumnIfMissing(
              'service_events',
              'updated_at',
              'INTEGER NOT NULL DEFAULT $nowSeconds',
            );

            await _addColumnIfMissing(
              'rides',
              'sync_id',
              "TEXT NOT NULL DEFAULT ''",
            );
            await _addColumnIfMissing(
              'rides',
              'updated_at',
              'INTEGER NOT NULL DEFAULT $nowSeconds',
            );

            await customStatement('''
              CREATE TABLE IF NOT EXISTS "sync_tombstones" (
                "sync_id" TEXT NOT NULL,
                "entity_type" TEXT NOT NULL,
                "deleted_at" INTEGER NOT NULL,
                PRIMARY KEY ("sync_id")
              )
            ''');
          }

          if (from < 3) {
            await _addColumnIfMissing('bikes', 'model_year', 'INTEGER NULL');
            await _addColumnIfMissing(
              'bikes',
              'brand',
              "TEXT NOT NULL DEFAULT ''",
            );
            await _addColumnIfMissing(
              'bikes',
              'model',
              "TEXT NOT NULL DEFAULT ''",
            );
            await _addColumnIfMissing(
              'bikes',
              'serial_number',
              "TEXT NOT NULL DEFAULT ''",
            );
          }

          if (from < 4) {
            await _addColumnIfMissing('bikes', 'icon_style', 'TEXT NULL');
            await _addColumnIfMissing('bikes', 'icon_companion', 'TEXT NULL');
          }

          if (from < 5) {
            await _addColumnIfMissing('bikes', 'accent_color_hex', 'TEXT NULL');
          }
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
          if (!details.wasCreated) {
            await _backfillMissingSyncIds();
          }
        },
      );

  Future<void> _addColumnIfMissing(
    String table,
    String column,
    String definition,
  ) async {
    final rows = await customSelect('PRAGMA table_info("$table")').get();
    final exists = rows.any((row) => row.read<String>('name') == column);
    if (!exists) {
      await customStatement(
        'ALTER TABLE "$table" ADD COLUMN "$column" $definition',
      );
    }
  }

  Future<void> _backfillMissingSyncIds() async {
    const uuid = Uuid();
    final now = DateTime.now().toUtc();

    final missingBikes = await (select(bikes)
          ..where((t) => t.syncId.equals('')))
        .get();
    for (final row in missingBikes) {
      await (update(bikes)..where((t) => t.id.equals(row.id))).write(
        BikesCompanion(syncId: Value(uuid.v4()), updatedAt: Value(now)),
      );
    }

    final missingComponents = await (select(components)
          ..where((t) => t.syncId.equals('')))
        .get();
    for (final row in missingComponents) {
      await (update(components)..where((t) => t.id.equals(row.id))).write(
        ComponentsCompanion(syncId: Value(uuid.v4()), updatedAt: Value(now)),
      );
    }

    final missingServices = await (select(serviceEvents)
          ..where((t) => t.syncId.equals('')))
        .get();
    for (final row in missingServices) {
      await (update(serviceEvents)..where((t) => t.id.equals(row.id))).write(
        ServiceEventsCompanion(syncId: Value(uuid.v4()), updatedAt: Value(now)),
      );
    }

    final missingRides = await (select(rides)
          ..where((t) => t.syncId.equals('')))
        .get();
    for (final row in missingRides) {
      await (update(rides)..where((t) => t.id.equals(row.id))).write(
        RidesCompanion(syncId: Value(uuid.v4()), updatedAt: Value(now)),
      );
    }
  }

  static QueryExecutor _openConnection() {
    return driftDatabase(name: 'bicycle_mileage_tracker');
  }
}
