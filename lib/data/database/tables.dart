import 'package:drift/drift.dart';

@DataClassName('Bike')
class Bikes extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get syncId => text().withDefault(const Constant(''))();
  TextColumn get name => text().withLength(min: 1, max: 120)();
  IntColumn get modelYear => integer().nullable()();
  TextColumn get brand => text().withDefault(const Constant(''))();
  TextColumn get model => text().withDefault(const Constant(''))();
  TextColumn get brandModel => text().withDefault(const Constant(''))();
  TextColumn get serialNumber => text().withDefault(const Constant(''))();
  TextColumn get bikeType => text().withDefault(const Constant('Road'))();
  TextColumn get stravaGearName => text().nullable()();
  RealColumn get initialDistanceMeters =>
      real().withDefault(const Constant(0.0))();
  TextColumn get notes => text().withDefault(const Constant(''))();
  TextColumn get photoFileName => text().nullable()();
  TextColumn get iconStyle => text().nullable()();
  TextColumn get iconCompanion => text().nullable()();
  TextColumn get accentColorHex => text().nullable()();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

@DataClassName('BikeComponent')
class Components extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get syncId => text().withDefault(const Constant(''))();
  IntColumn get bikeId =>
      integer().references(Bikes, #id, onDelete: KeyAction.cascade)();
  TextColumn get name => text().withLength(min: 1, max: 160)();
  TextColumn get category => text().withDefault(const Constant('Other'))();
  TextColumn get description => text().withDefault(const Constant(''))();
  DateTimeColumn get installedAt => dateTime()();
  DateTimeColumn get retiredAt => dateTime().nullable()();
  RealColumn get initialDistanceMeters =>
      real().withDefault(const Constant(0.0))();
  RealColumn get serviceIntervalMeters => real().nullable()();
  TextColumn get notes => text().withDefault(const Constant(''))();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

@DataClassName('ServiceEvent')
class ServiceEvents extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get syncId => text().withDefault(const Constant(''))();
  IntColumn get componentId =>
      integer().references(Components, #id, onDelete: KeyAction.cascade)();
  DateTimeColumn get servicedAt => dateTime()();
  TextColumn get description => text().withDefault(const Constant(''))();
  BoolColumn get resetsServiceCounter =>
      boolean().withDefault(const Constant(true))();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

@DataClassName('Ride')
class Rides extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get syncId => text().withDefault(const Constant(''))();
  IntColumn get bikeId =>
      integer().references(Bikes, #id, onDelete: KeyAction.cascade)();
  TextColumn get stravaActivityId => text().nullable().unique()();
  TextColumn get name => text().withDefault(const Constant('Ride'))();
  TextColumn get activityType => text().withDefault(const Constant('Ride'))();
  DateTimeColumn get rideDate => dateTime()();
  RealColumn get distanceMeters => real()();
  IntColumn get movingTimeSeconds => integer().nullable()();
  RealColumn get elevationGainMeters => real().nullable()();
  TextColumn get source => text().withDefault(const Constant('manual'))();
  TextColumn get notes => text().withDefault(const Constant(''))();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

@DataClassName('SyncTombstone')
class SyncTombstones extends Table {
  TextColumn get syncId => text()();
  TextColumn get entityType => text()();
  DateTimeColumn get deletedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {syncId};
}
