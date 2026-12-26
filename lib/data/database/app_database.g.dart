// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $BikesTable extends Bikes with TableInfo<$BikesTable, Bike> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BikesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _syncIdMeta = const VerificationMeta('syncId');
  @override
  late final GeneratedColumn<String> syncId = GeneratedColumn<String>(
    'sync_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 120,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _modelYearMeta = const VerificationMeta(
    'modelYear',
  );
  @override
  late final GeneratedColumn<int> modelYear = GeneratedColumn<int>(
    'model_year',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _brandMeta = const VerificationMeta('brand');
  @override
  late final GeneratedColumn<String> brand = GeneratedColumn<String>(
    'brand',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _modelMeta = const VerificationMeta('model');
  @override
  late final GeneratedColumn<String> model = GeneratedColumn<String>(
    'model',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _brandModelMeta = const VerificationMeta(
    'brandModel',
  );
  @override
  late final GeneratedColumn<String> brandModel = GeneratedColumn<String>(
    'brand_model',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _serialNumberMeta = const VerificationMeta(
    'serialNumber',
  );
  @override
  late final GeneratedColumn<String> serialNumber = GeneratedColumn<String>(
    'serial_number',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _bikeTypeMeta = const VerificationMeta(
    'bikeType',
  );
  @override
  late final GeneratedColumn<String> bikeType = GeneratedColumn<String>(
    'bike_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('Road'),
  );
  static const VerificationMeta _stravaGearNameMeta = const VerificationMeta(
    'stravaGearName',
  );
  @override
  late final GeneratedColumn<String> stravaGearName = GeneratedColumn<String>(
    'strava_gear_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _initialDistanceMetersMeta =
      const VerificationMeta('initialDistanceMeters');
  @override
  late final GeneratedColumn<double> initialDistanceMeters =
      GeneratedColumn<double>(
        'initial_distance_meters',
        aliasedName,
        false,
        type: DriftSqlType.double,
        requiredDuringInsert: false,
        defaultValue: const Constant(0.0),
      );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _photoFileNameMeta = const VerificationMeta(
    'photoFileName',
  );
  @override
  late final GeneratedColumn<String> photoFileName = GeneratedColumn<String>(
    'photo_file_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _iconStyleMeta = const VerificationMeta(
    'iconStyle',
  );
  @override
  late final GeneratedColumn<String> iconStyle = GeneratedColumn<String>(
    'icon_style',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _iconCompanionMeta = const VerificationMeta(
    'iconCompanion',
  );
  @override
  late final GeneratedColumn<String> iconCompanion = GeneratedColumn<String>(
    'icon_companion',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _accentColorHexMeta = const VerificationMeta(
    'accentColorHex',
  );
  @override
  late final GeneratedColumn<String> accentColorHex = GeneratedColumn<String>(
    'accent_color_hex',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isArchivedMeta = const VerificationMeta(
    'isArchived',
  );
  @override
  late final GeneratedColumn<bool> isArchived = GeneratedColumn<bool>(
    'is_archived',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_archived" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    syncId,
    name,
    modelYear,
    brand,
    model,
    brandModel,
    serialNumber,
    bikeType,
    stravaGearName,
    initialDistanceMeters,
    notes,
    photoFileName,
    iconStyle,
    iconCompanion,
    accentColorHex,
    isArchived,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'bikes';
  @override
  VerificationContext validateIntegrity(
    Insertable<Bike> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('sync_id')) {
      context.handle(
        _syncIdMeta,
        syncId.isAcceptableOrUnknown(data['sync_id']!, _syncIdMeta),
      );
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('model_year')) {
      context.handle(
        _modelYearMeta,
        modelYear.isAcceptableOrUnknown(data['model_year']!, _modelYearMeta),
      );
    }
    if (data.containsKey('brand')) {
      context.handle(
        _brandMeta,
        brand.isAcceptableOrUnknown(data['brand']!, _brandMeta),
      );
    }
    if (data.containsKey('model')) {
      context.handle(
        _modelMeta,
        model.isAcceptableOrUnknown(data['model']!, _modelMeta),
      );
    }
    if (data.containsKey('brand_model')) {
      context.handle(
        _brandModelMeta,
        brandModel.isAcceptableOrUnknown(data['brand_model']!, _brandModelMeta),
      );
    }
    if (data.containsKey('serial_number')) {
      context.handle(
        _serialNumberMeta,
        serialNumber.isAcceptableOrUnknown(
          data['serial_number']!,
          _serialNumberMeta,
        ),
      );
    }
    if (data.containsKey('bike_type')) {
      context.handle(
        _bikeTypeMeta,
        bikeType.isAcceptableOrUnknown(data['bike_type']!, _bikeTypeMeta),
      );
    }
    if (data.containsKey('strava_gear_name')) {
      context.handle(
        _stravaGearNameMeta,
        stravaGearName.isAcceptableOrUnknown(
          data['strava_gear_name']!,
          _stravaGearNameMeta,
        ),
      );
    }
    if (data.containsKey('initial_distance_meters')) {
      context.handle(
        _initialDistanceMetersMeta,
        initialDistanceMeters.isAcceptableOrUnknown(
          data['initial_distance_meters']!,
          _initialDistanceMetersMeta,
        ),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('photo_file_name')) {
      context.handle(
        _photoFileNameMeta,
        photoFileName.isAcceptableOrUnknown(
          data['photo_file_name']!,
          _photoFileNameMeta,
        ),
      );
    }
    if (data.containsKey('icon_style')) {
      context.handle(
        _iconStyleMeta,
        iconStyle.isAcceptableOrUnknown(data['icon_style']!, _iconStyleMeta),
      );
    }
    if (data.containsKey('icon_companion')) {
      context.handle(
        _iconCompanionMeta,
        iconCompanion.isAcceptableOrUnknown(
          data['icon_companion']!,
          _iconCompanionMeta,
        ),
      );
    }
    if (data.containsKey('accent_color_hex')) {
      context.handle(
        _accentColorHexMeta,
        accentColorHex.isAcceptableOrUnknown(
          data['accent_color_hex']!,
          _accentColorHexMeta,
        ),
      );
    }
    if (data.containsKey('is_archived')) {
      context.handle(
        _isArchivedMeta,
        isArchived.isAcceptableOrUnknown(data['is_archived']!, _isArchivedMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Bike map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Bike(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      syncId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      modelYear: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}model_year'],
      ),
      brand: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}brand'],
      )!,
      model: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}model'],
      )!,
      brandModel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}brand_model'],
      )!,
      serialNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}serial_number'],
      )!,
      bikeType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bike_type'],
      )!,
      stravaGearName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}strava_gear_name'],
      ),
      initialDistanceMeters: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}initial_distance_meters'],
      )!,
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      )!,
      photoFileName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}photo_file_name'],
      ),
      iconStyle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}icon_style'],
      ),
      iconCompanion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}icon_companion'],
      ),
      accentColorHex: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}accent_color_hex'],
      ),
      isArchived: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_archived'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $BikesTable createAlias(String alias) {
    return $BikesTable(attachedDatabase, alias);
  }
}

class Bike extends DataClass implements Insertable<Bike> {
  final int id;
  final String syncId;
  final String name;
  final int? modelYear;
  final String brand;
  final String model;
  final String brandModel;
  final String serialNumber;
  final String bikeType;
  final String? stravaGearName;
  final double initialDistanceMeters;
  final String notes;
  final String? photoFileName;
  final String? iconStyle;
  final String? iconCompanion;
  final String? accentColorHex;
  final bool isArchived;
  final DateTime createdAt;
  final DateTime updatedAt;
  const Bike({
    required this.id,
    required this.syncId,
    required this.name,
    this.modelYear,
    required this.brand,
    required this.model,
    required this.brandModel,
    required this.serialNumber,
    required this.bikeType,
    this.stravaGearName,
    required this.initialDistanceMeters,
    required this.notes,
    this.photoFileName,
    this.iconStyle,
    this.iconCompanion,
    this.accentColorHex,
    required this.isArchived,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['sync_id'] = Variable<String>(syncId);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || modelYear != null) {
      map['model_year'] = Variable<int>(modelYear);
    }
    map['brand'] = Variable<String>(brand);
    map['model'] = Variable<String>(model);
    map['brand_model'] = Variable<String>(brandModel);
    map['serial_number'] = Variable<String>(serialNumber);
    map['bike_type'] = Variable<String>(bikeType);
    if (!nullToAbsent || stravaGearName != null) {
      map['strava_gear_name'] = Variable<String>(stravaGearName);
    }
    map['initial_distance_meters'] = Variable<double>(initialDistanceMeters);
    map['notes'] = Variable<String>(notes);
    if (!nullToAbsent || photoFileName != null) {
      map['photo_file_name'] = Variable<String>(photoFileName);
    }
    if (!nullToAbsent || iconStyle != null) {
      map['icon_style'] = Variable<String>(iconStyle);
    }
    if (!nullToAbsent || iconCompanion != null) {
      map['icon_companion'] = Variable<String>(iconCompanion);
    }
    if (!nullToAbsent || accentColorHex != null) {
      map['accent_color_hex'] = Variable<String>(accentColorHex);
    }
    map['is_archived'] = Variable<bool>(isArchived);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  BikesCompanion toCompanion(bool nullToAbsent) {
    return BikesCompanion(
      id: Value(id),
      syncId: Value(syncId),
      name: Value(name),
      modelYear: modelYear == null && nullToAbsent
          ? const Value.absent()
          : Value(modelYear),
      brand: Value(brand),
      model: Value(model),
      brandModel: Value(brandModel),
      serialNumber: Value(serialNumber),
      bikeType: Value(bikeType),
      stravaGearName: stravaGearName == null && nullToAbsent
          ? const Value.absent()
          : Value(stravaGearName),
      initialDistanceMeters: Value(initialDistanceMeters),
      notes: Value(notes),
      photoFileName: photoFileName == null && nullToAbsent
          ? const Value.absent()
          : Value(photoFileName),
      iconStyle: iconStyle == null && nullToAbsent
          ? const Value.absent()
          : Value(iconStyle),
      iconCompanion: iconCompanion == null && nullToAbsent
          ? const Value.absent()
          : Value(iconCompanion),
      accentColorHex: accentColorHex == null && nullToAbsent
          ? const Value.absent()
          : Value(accentColorHex),
      isArchived: Value(isArchived),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory Bike.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Bike(
      id: serializer.fromJson<int>(json['id']),
      syncId: serializer.fromJson<String>(json['syncId']),
      name: serializer.fromJson<String>(json['name']),
      modelYear: serializer.fromJson<int?>(json['modelYear']),
      brand: serializer.fromJson<String>(json['brand']),
      model: serializer.fromJson<String>(json['model']),
      brandModel: serializer.fromJson<String>(json['brandModel']),
      serialNumber: serializer.fromJson<String>(json['serialNumber']),
      bikeType: serializer.fromJson<String>(json['bikeType']),
      stravaGearName: serializer.fromJson<String?>(json['stravaGearName']),
      initialDistanceMeters: serializer.fromJson<double>(
        json['initialDistanceMeters'],
      ),
      notes: serializer.fromJson<String>(json['notes']),
      photoFileName: serializer.fromJson<String?>(json['photoFileName']),
      iconStyle: serializer.fromJson<String?>(json['iconStyle']),
      iconCompanion: serializer.fromJson<String?>(json['iconCompanion']),
      accentColorHex: serializer.fromJson<String?>(json['accentColorHex']),
      isArchived: serializer.fromJson<bool>(json['isArchived']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'syncId': serializer.toJson<String>(syncId),
      'name': serializer.toJson<String>(name),
      'modelYear': serializer.toJson<int?>(modelYear),
      'brand': serializer.toJson<String>(brand),
      'model': serializer.toJson<String>(model),
      'brandModel': serializer.toJson<String>(brandModel),
      'serialNumber': serializer.toJson<String>(serialNumber),
      'bikeType': serializer.toJson<String>(bikeType),
      'stravaGearName': serializer.toJson<String?>(stravaGearName),
      'initialDistanceMeters': serializer.toJson<double>(initialDistanceMeters),
      'notes': serializer.toJson<String>(notes),
      'photoFileName': serializer.toJson<String?>(photoFileName),
      'iconStyle': serializer.toJson<String?>(iconStyle),
      'iconCompanion': serializer.toJson<String?>(iconCompanion),
      'accentColorHex': serializer.toJson<String?>(accentColorHex),
      'isArchived': serializer.toJson<bool>(isArchived),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  Bike copyWith({
    int? id,
    String? syncId,
    String? name,
    Value<int?> modelYear = const Value.absent(),
    String? brand,
    String? model,
    String? brandModel,
    String? serialNumber,
    String? bikeType,
    Value<String?> stravaGearName = const Value.absent(),
    double? initialDistanceMeters,
    String? notes,
    Value<String?> photoFileName = const Value.absent(),
    Value<String?> iconStyle = const Value.absent(),
    Value<String?> iconCompanion = const Value.absent(),
    Value<String?> accentColorHex = const Value.absent(),
    bool? isArchived,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => Bike(
    id: id ?? this.id,
    syncId: syncId ?? this.syncId,
    name: name ?? this.name,
    modelYear: modelYear.present ? modelYear.value : this.modelYear,
    brand: brand ?? this.brand,
    model: model ?? this.model,
    brandModel: brandModel ?? this.brandModel,
    serialNumber: serialNumber ?? this.serialNumber,
    bikeType: bikeType ?? this.bikeType,
    stravaGearName: stravaGearName.present
        ? stravaGearName.value
        : this.stravaGearName,
    initialDistanceMeters: initialDistanceMeters ?? this.initialDistanceMeters,
    notes: notes ?? this.notes,
    photoFileName: photoFileName.present
        ? photoFileName.value
        : this.photoFileName,
    iconStyle: iconStyle.present ? iconStyle.value : this.iconStyle,
    iconCompanion: iconCompanion.present
        ? iconCompanion.value
        : this.iconCompanion,
    accentColorHex: accentColorHex.present
        ? accentColorHex.value
        : this.accentColorHex,
    isArchived: isArchived ?? this.isArchived,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  Bike copyWithCompanion(BikesCompanion data) {
    return Bike(
      id: data.id.present ? data.id.value : this.id,
      syncId: data.syncId.present ? data.syncId.value : this.syncId,
      name: data.name.present ? data.name.value : this.name,
      modelYear: data.modelYear.present ? data.modelYear.value : this.modelYear,
      brand: data.brand.present ? data.brand.value : this.brand,
      model: data.model.present ? data.model.value : this.model,
      brandModel: data.brandModel.present
          ? data.brandModel.value
          : this.brandModel,
      serialNumber: data.serialNumber.present
          ? data.serialNumber.value
          : this.serialNumber,
      bikeType: data.bikeType.present ? data.bikeType.value : this.bikeType,
      stravaGearName: data.stravaGearName.present
          ? data.stravaGearName.value
          : this.stravaGearName,
      initialDistanceMeters: data.initialDistanceMeters.present
          ? data.initialDistanceMeters.value
          : this.initialDistanceMeters,
      notes: data.notes.present ? data.notes.value : this.notes,
      photoFileName: data.photoFileName.present
          ? data.photoFileName.value
          : this.photoFileName,
      iconStyle: data.iconStyle.present ? data.iconStyle.value : this.iconStyle,
      iconCompanion: data.iconCompanion.present
          ? data.iconCompanion.value
          : this.iconCompanion,
      accentColorHex: data.accentColorHex.present
          ? data.accentColorHex.value
          : this.accentColorHex,
      isArchived: data.isArchived.present
          ? data.isArchived.value
          : this.isArchived,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Bike(')
          ..write('id: $id, ')
          ..write('syncId: $syncId, ')
          ..write('name: $name, ')
          ..write('modelYear: $modelYear, ')
          ..write('brand: $brand, ')
          ..write('model: $model, ')
          ..write('brandModel: $brandModel, ')
          ..write('serialNumber: $serialNumber, ')
          ..write('bikeType: $bikeType, ')
          ..write('stravaGearName: $stravaGearName, ')
          ..write('initialDistanceMeters: $initialDistanceMeters, ')
          ..write('notes: $notes, ')
          ..write('photoFileName: $photoFileName, ')
          ..write('iconStyle: $iconStyle, ')
          ..write('iconCompanion: $iconCompanion, ')
          ..write('accentColorHex: $accentColorHex, ')
          ..write('isArchived: $isArchived, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    syncId,
    name,
    modelYear,
    brand,
    model,
    brandModel,
    serialNumber,
    bikeType,
    stravaGearName,
    initialDistanceMeters,
    notes,
    photoFileName,
    iconStyle,
    iconCompanion,
    accentColorHex,
    isArchived,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Bike &&
          other.id == this.id &&
          other.syncId == this.syncId &&
          other.name == this.name &&
          other.modelYear == this.modelYear &&
          other.brand == this.brand &&
          other.model == this.model &&
          other.brandModel == this.brandModel &&
          other.serialNumber == this.serialNumber &&
          other.bikeType == this.bikeType &&
          other.stravaGearName == this.stravaGearName &&
          other.initialDistanceMeters == this.initialDistanceMeters &&
          other.notes == this.notes &&
          other.photoFileName == this.photoFileName &&
          other.iconStyle == this.iconStyle &&
          other.iconCompanion == this.iconCompanion &&
          other.accentColorHex == this.accentColorHex &&
          other.isArchived == this.isArchived &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class BikesCompanion extends UpdateCompanion<Bike> {
  final Value<int> id;
  final Value<String> syncId;
  final Value<String> name;
  final Value<int?> modelYear;
  final Value<String> brand;
  final Value<String> model;
  final Value<String> brandModel;
  final Value<String> serialNumber;
  final Value<String> bikeType;
  final Value<String?> stravaGearName;
  final Value<double> initialDistanceMeters;
  final Value<String> notes;
  final Value<String?> photoFileName;
  final Value<String?> iconStyle;
  final Value<String?> iconCompanion;
  final Value<String?> accentColorHex;
  final Value<bool> isArchived;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  const BikesCompanion({
    this.id = const Value.absent(),
    this.syncId = const Value.absent(),
    this.name = const Value.absent(),
    this.modelYear = const Value.absent(),
    this.brand = const Value.absent(),
    this.model = const Value.absent(),
    this.brandModel = const Value.absent(),
    this.serialNumber = const Value.absent(),
    this.bikeType = const Value.absent(),
    this.stravaGearName = const Value.absent(),
    this.initialDistanceMeters = const Value.absent(),
    this.notes = const Value.absent(),
    this.photoFileName = const Value.absent(),
    this.iconStyle = const Value.absent(),
    this.iconCompanion = const Value.absent(),
    this.accentColorHex = const Value.absent(),
    this.isArchived = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  BikesCompanion.insert({
    this.id = const Value.absent(),
    this.syncId = const Value.absent(),
    required String name,
    this.modelYear = const Value.absent(),
    this.brand = const Value.absent(),
    this.model = const Value.absent(),
    this.brandModel = const Value.absent(),
    this.serialNumber = const Value.absent(),
    this.bikeType = const Value.absent(),
    this.stravaGearName = const Value.absent(),
    this.initialDistanceMeters = const Value.absent(),
    this.notes = const Value.absent(),
    this.photoFileName = const Value.absent(),
    this.iconStyle = const Value.absent(),
    this.iconCompanion = const Value.absent(),
    this.accentColorHex = const Value.absent(),
    this.isArchived = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  }) : name = Value(name);
  static Insertable<Bike> custom({
    Expression<int>? id,
    Expression<String>? syncId,
    Expression<String>? name,
    Expression<int>? modelYear,
    Expression<String>? brand,
    Expression<String>? model,
    Expression<String>? brandModel,
    Expression<String>? serialNumber,
    Expression<String>? bikeType,
    Expression<String>? stravaGearName,
    Expression<double>? initialDistanceMeters,
    Expression<String>? notes,
    Expression<String>? photoFileName,
    Expression<String>? iconStyle,
    Expression<String>? iconCompanion,
    Expression<String>? accentColorHex,
    Expression<bool>? isArchived,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (syncId != null) 'sync_id': syncId,
      if (name != null) 'name': name,
      if (modelYear != null) 'model_year': modelYear,
      if (brand != null) 'brand': brand,
      if (model != null) 'model': model,
      if (brandModel != null) 'brand_model': brandModel,
      if (serialNumber != null) 'serial_number': serialNumber,
      if (bikeType != null) 'bike_type': bikeType,
      if (stravaGearName != null) 'strava_gear_name': stravaGearName,
      if (initialDistanceMeters != null)
        'initial_distance_meters': initialDistanceMeters,
      if (notes != null) 'notes': notes,
      if (photoFileName != null) 'photo_file_name': photoFileName,
      if (iconStyle != null) 'icon_style': iconStyle,
      if (iconCompanion != null) 'icon_companion': iconCompanion,
      if (accentColorHex != null) 'accent_color_hex': accentColorHex,
      if (isArchived != null) 'is_archived': isArchived,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  BikesCompanion copyWith({
    Value<int>? id,
    Value<String>? syncId,
    Value<String>? name,
    Value<int?>? modelYear,
    Value<String>? brand,
    Value<String>? model,
    Value<String>? brandModel,
    Value<String>? serialNumber,
    Value<String>? bikeType,
    Value<String?>? stravaGearName,
    Value<double>? initialDistanceMeters,
    Value<String>? notes,
    Value<String?>? photoFileName,
    Value<String?>? iconStyle,
    Value<String?>? iconCompanion,
    Value<String?>? accentColorHex,
    Value<bool>? isArchived,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
  }) {
    return BikesCompanion(
      id: id ?? this.id,
      syncId: syncId ?? this.syncId,
      name: name ?? this.name,
      modelYear: modelYear ?? this.modelYear,
      brand: brand ?? this.brand,
      model: model ?? this.model,
      brandModel: brandModel ?? this.brandModel,
      serialNumber: serialNumber ?? this.serialNumber,
      bikeType: bikeType ?? this.bikeType,
      stravaGearName: stravaGearName ?? this.stravaGearName,
      initialDistanceMeters:
          initialDistanceMeters ?? this.initialDistanceMeters,
      notes: notes ?? this.notes,
      photoFileName: photoFileName ?? this.photoFileName,
      iconStyle: iconStyle ?? this.iconStyle,
      iconCompanion: iconCompanion ?? this.iconCompanion,
      accentColorHex: accentColorHex ?? this.accentColorHex,
      isArchived: isArchived ?? this.isArchived,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (syncId.present) {
      map['sync_id'] = Variable<String>(syncId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (modelYear.present) {
      map['model_year'] = Variable<int>(modelYear.value);
    }
    if (brand.present) {
      map['brand'] = Variable<String>(brand.value);
    }
    if (model.present) {
      map['model'] = Variable<String>(model.value);
    }
    if (brandModel.present) {
      map['brand_model'] = Variable<String>(brandModel.value);
    }
    if (serialNumber.present) {
      map['serial_number'] = Variable<String>(serialNumber.value);
    }
    if (bikeType.present) {
      map['bike_type'] = Variable<String>(bikeType.value);
    }
    if (stravaGearName.present) {
      map['strava_gear_name'] = Variable<String>(stravaGearName.value);
    }
    if (initialDistanceMeters.present) {
      map['initial_distance_meters'] = Variable<double>(
        initialDistanceMeters.value,
      );
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (photoFileName.present) {
      map['photo_file_name'] = Variable<String>(photoFileName.value);
    }
    if (iconStyle.present) {
      map['icon_style'] = Variable<String>(iconStyle.value);
    }
    if (iconCompanion.present) {
      map['icon_companion'] = Variable<String>(iconCompanion.value);
    }
    if (accentColorHex.present) {
      map['accent_color_hex'] = Variable<String>(accentColorHex.value);
    }
    if (isArchived.present) {
      map['is_archived'] = Variable<bool>(isArchived.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BikesCompanion(')
          ..write('id: $id, ')
          ..write('syncId: $syncId, ')
          ..write('name: $name, ')
          ..write('modelYear: $modelYear, ')
          ..write('brand: $brand, ')
          ..write('model: $model, ')
          ..write('brandModel: $brandModel, ')
          ..write('serialNumber: $serialNumber, ')
          ..write('bikeType: $bikeType, ')
          ..write('stravaGearName: $stravaGearName, ')
          ..write('initialDistanceMeters: $initialDistanceMeters, ')
          ..write('notes: $notes, ')
          ..write('photoFileName: $photoFileName, ')
          ..write('iconStyle: $iconStyle, ')
          ..write('iconCompanion: $iconCompanion, ')
          ..write('accentColorHex: $accentColorHex, ')
          ..write('isArchived: $isArchived, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $ComponentsTable extends Components
    with TableInfo<$ComponentsTable, BikeComponent> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ComponentsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _syncIdMeta = const VerificationMeta('syncId');
  @override
  late final GeneratedColumn<String> syncId = GeneratedColumn<String>(
    'sync_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _bikeIdMeta = const VerificationMeta('bikeId');
  @override
  late final GeneratedColumn<int> bikeId = GeneratedColumn<int>(
    'bike_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES bikes (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 160,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryMeta = const VerificationMeta(
    'category',
  );
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('Other'),
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _installedAtMeta = const VerificationMeta(
    'installedAt',
  );
  @override
  late final GeneratedColumn<DateTime> installedAt = GeneratedColumn<DateTime>(
    'installed_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _retiredAtMeta = const VerificationMeta(
    'retiredAt',
  );
  @override
  late final GeneratedColumn<DateTime> retiredAt = GeneratedColumn<DateTime>(
    'retired_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _initialDistanceMetersMeta =
      const VerificationMeta('initialDistanceMeters');
  @override
  late final GeneratedColumn<double> initialDistanceMeters =
      GeneratedColumn<double>(
        'initial_distance_meters',
        aliasedName,
        false,
        type: DriftSqlType.double,
        requiredDuringInsert: false,
        defaultValue: const Constant(0.0),
      );
  static const VerificationMeta _serviceIntervalMetersMeta =
      const VerificationMeta('serviceIntervalMeters');
  @override
  late final GeneratedColumn<double> serviceIntervalMeters =
      GeneratedColumn<double>(
        'service_interval_meters',
        aliasedName,
        true,
        type: DriftSqlType.double,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    syncId,
    bikeId,
    name,
    category,
    description,
    installedAt,
    retiredAt,
    initialDistanceMeters,
    serviceIntervalMeters,
    notes,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'components';
  @override
  VerificationContext validateIntegrity(
    Insertable<BikeComponent> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('sync_id')) {
      context.handle(
        _syncIdMeta,
        syncId.isAcceptableOrUnknown(data['sync_id']!, _syncIdMeta),
      );
    }
    if (data.containsKey('bike_id')) {
      context.handle(
        _bikeIdMeta,
        bikeId.isAcceptableOrUnknown(data['bike_id']!, _bikeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_bikeIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    if (data.containsKey('installed_at')) {
      context.handle(
        _installedAtMeta,
        installedAt.isAcceptableOrUnknown(
          data['installed_at']!,
          _installedAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_installedAtMeta);
    }
    if (data.containsKey('retired_at')) {
      context.handle(
        _retiredAtMeta,
        retiredAt.isAcceptableOrUnknown(data['retired_at']!, _retiredAtMeta),
      );
    }
    if (data.containsKey('initial_distance_meters')) {
      context.handle(
        _initialDistanceMetersMeta,
        initialDistanceMeters.isAcceptableOrUnknown(
          data['initial_distance_meters']!,
          _initialDistanceMetersMeta,
        ),
      );
    }
    if (data.containsKey('service_interval_meters')) {
      context.handle(
        _serviceIntervalMetersMeta,
        serviceIntervalMeters.isAcceptableOrUnknown(
          data['service_interval_meters']!,
          _serviceIntervalMetersMeta,
        ),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  BikeComponent map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BikeComponent(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      syncId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_id'],
      )!,
      bikeId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}bike_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      )!,
      installedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}installed_at'],
      )!,
      retiredAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}retired_at'],
      ),
      initialDistanceMeters: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}initial_distance_meters'],
      )!,
      serviceIntervalMeters: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}service_interval_meters'],
      ),
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $ComponentsTable createAlias(String alias) {
    return $ComponentsTable(attachedDatabase, alias);
  }
}

class BikeComponent extends DataClass implements Insertable<BikeComponent> {
  final int id;
  final String syncId;
  final int bikeId;
  final String name;
  final String category;
  final String description;
  final DateTime installedAt;
  final DateTime? retiredAt;
  final double initialDistanceMeters;
  final double? serviceIntervalMeters;
  final String notes;
  final DateTime updatedAt;
  const BikeComponent({
    required this.id,
    required this.syncId,
    required this.bikeId,
    required this.name,
    required this.category,
    required this.description,
    required this.installedAt,
    this.retiredAt,
    required this.initialDistanceMeters,
    this.serviceIntervalMeters,
    required this.notes,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['sync_id'] = Variable<String>(syncId);
    map['bike_id'] = Variable<int>(bikeId);
    map['name'] = Variable<String>(name);
    map['category'] = Variable<String>(category);
    map['description'] = Variable<String>(description);
    map['installed_at'] = Variable<DateTime>(installedAt);
    if (!nullToAbsent || retiredAt != null) {
      map['retired_at'] = Variable<DateTime>(retiredAt);
    }
    map['initial_distance_meters'] = Variable<double>(initialDistanceMeters);
    if (!nullToAbsent || serviceIntervalMeters != null) {
      map['service_interval_meters'] = Variable<double>(serviceIntervalMeters);
    }
    map['notes'] = Variable<String>(notes);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  ComponentsCompanion toCompanion(bool nullToAbsent) {
    return ComponentsCompanion(
      id: Value(id),
      syncId: Value(syncId),
      bikeId: Value(bikeId),
      name: Value(name),
      category: Value(category),
      description: Value(description),
      installedAt: Value(installedAt),
      retiredAt: retiredAt == null && nullToAbsent
          ? const Value.absent()
          : Value(retiredAt),
      initialDistanceMeters: Value(initialDistanceMeters),
      serviceIntervalMeters: serviceIntervalMeters == null && nullToAbsent
          ? const Value.absent()
          : Value(serviceIntervalMeters),
      notes: Value(notes),
      updatedAt: Value(updatedAt),
    );
  }

  factory BikeComponent.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BikeComponent(
      id: serializer.fromJson<int>(json['id']),
      syncId: serializer.fromJson<String>(json['syncId']),
      bikeId: serializer.fromJson<int>(json['bikeId']),
      name: serializer.fromJson<String>(json['name']),
      category: serializer.fromJson<String>(json['category']),
      description: serializer.fromJson<String>(json['description']),
      installedAt: serializer.fromJson<DateTime>(json['installedAt']),
      retiredAt: serializer.fromJson<DateTime?>(json['retiredAt']),
      initialDistanceMeters: serializer.fromJson<double>(
        json['initialDistanceMeters'],
      ),
      serviceIntervalMeters: serializer.fromJson<double?>(
        json['serviceIntervalMeters'],
      ),
      notes: serializer.fromJson<String>(json['notes']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'syncId': serializer.toJson<String>(syncId),
      'bikeId': serializer.toJson<int>(bikeId),
      'name': serializer.toJson<String>(name),
      'category': serializer.toJson<String>(category),
      'description': serializer.toJson<String>(description),
      'installedAt': serializer.toJson<DateTime>(installedAt),
      'retiredAt': serializer.toJson<DateTime?>(retiredAt),
      'initialDistanceMeters': serializer.toJson<double>(initialDistanceMeters),
      'serviceIntervalMeters': serializer.toJson<double?>(
        serviceIntervalMeters,
      ),
      'notes': serializer.toJson<String>(notes),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  BikeComponent copyWith({
    int? id,
    String? syncId,
    int? bikeId,
    String? name,
    String? category,
    String? description,
    DateTime? installedAt,
    Value<DateTime?> retiredAt = const Value.absent(),
    double? initialDistanceMeters,
    Value<double?> serviceIntervalMeters = const Value.absent(),
    String? notes,
    DateTime? updatedAt,
  }) => BikeComponent(
    id: id ?? this.id,
    syncId: syncId ?? this.syncId,
    bikeId: bikeId ?? this.bikeId,
    name: name ?? this.name,
    category: category ?? this.category,
    description: description ?? this.description,
    installedAt: installedAt ?? this.installedAt,
    retiredAt: retiredAt.present ? retiredAt.value : this.retiredAt,
    initialDistanceMeters: initialDistanceMeters ?? this.initialDistanceMeters,
    serviceIntervalMeters: serviceIntervalMeters.present
        ? serviceIntervalMeters.value
        : this.serviceIntervalMeters,
    notes: notes ?? this.notes,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  BikeComponent copyWithCompanion(ComponentsCompanion data) {
    return BikeComponent(
      id: data.id.present ? data.id.value : this.id,
      syncId: data.syncId.present ? data.syncId.value : this.syncId,
      bikeId: data.bikeId.present ? data.bikeId.value : this.bikeId,
      name: data.name.present ? data.name.value : this.name,
      category: data.category.present ? data.category.value : this.category,
      description: data.description.present
          ? data.description.value
          : this.description,
      installedAt: data.installedAt.present
          ? data.installedAt.value
          : this.installedAt,
      retiredAt: data.retiredAt.present ? data.retiredAt.value : this.retiredAt,
      initialDistanceMeters: data.initialDistanceMeters.present
          ? data.initialDistanceMeters.value
          : this.initialDistanceMeters,
      serviceIntervalMeters: data.serviceIntervalMeters.present
          ? data.serviceIntervalMeters.value
          : this.serviceIntervalMeters,
      notes: data.notes.present ? data.notes.value : this.notes,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BikeComponent(')
          ..write('id: $id, ')
          ..write('syncId: $syncId, ')
          ..write('bikeId: $bikeId, ')
          ..write('name: $name, ')
          ..write('category: $category, ')
          ..write('description: $description, ')
          ..write('installedAt: $installedAt, ')
          ..write('retiredAt: $retiredAt, ')
          ..write('initialDistanceMeters: $initialDistanceMeters, ')
          ..write('serviceIntervalMeters: $serviceIntervalMeters, ')
          ..write('notes: $notes, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    syncId,
    bikeId,
    name,
    category,
    description,
    installedAt,
    retiredAt,
    initialDistanceMeters,
    serviceIntervalMeters,
    notes,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BikeComponent &&
          other.id == this.id &&
          other.syncId == this.syncId &&
          other.bikeId == this.bikeId &&
          other.name == this.name &&
          other.category == this.category &&
          other.description == this.description &&
          other.installedAt == this.installedAt &&
          other.retiredAt == this.retiredAt &&
          other.initialDistanceMeters == this.initialDistanceMeters &&
          other.serviceIntervalMeters == this.serviceIntervalMeters &&
          other.notes == this.notes &&
          other.updatedAt == this.updatedAt);
}

class ComponentsCompanion extends UpdateCompanion<BikeComponent> {
  final Value<int> id;
  final Value<String> syncId;
  final Value<int> bikeId;
  final Value<String> name;
  final Value<String> category;
  final Value<String> description;
  final Value<DateTime> installedAt;
  final Value<DateTime?> retiredAt;
  final Value<double> initialDistanceMeters;
  final Value<double?> serviceIntervalMeters;
  final Value<String> notes;
  final Value<DateTime> updatedAt;
  const ComponentsCompanion({
    this.id = const Value.absent(),
    this.syncId = const Value.absent(),
    this.bikeId = const Value.absent(),
    this.name = const Value.absent(),
    this.category = const Value.absent(),
    this.description = const Value.absent(),
    this.installedAt = const Value.absent(),
    this.retiredAt = const Value.absent(),
    this.initialDistanceMeters = const Value.absent(),
    this.serviceIntervalMeters = const Value.absent(),
    this.notes = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  ComponentsCompanion.insert({
    this.id = const Value.absent(),
    this.syncId = const Value.absent(),
    required int bikeId,
    required String name,
    this.category = const Value.absent(),
    this.description = const Value.absent(),
    required DateTime installedAt,
    this.retiredAt = const Value.absent(),
    this.initialDistanceMeters = const Value.absent(),
    this.serviceIntervalMeters = const Value.absent(),
    this.notes = const Value.absent(),
    this.updatedAt = const Value.absent(),
  }) : bikeId = Value(bikeId),
       name = Value(name),
       installedAt = Value(installedAt);
  static Insertable<BikeComponent> custom({
    Expression<int>? id,
    Expression<String>? syncId,
    Expression<int>? bikeId,
    Expression<String>? name,
    Expression<String>? category,
    Expression<String>? description,
    Expression<DateTime>? installedAt,
    Expression<DateTime>? retiredAt,
    Expression<double>? initialDistanceMeters,
    Expression<double>? serviceIntervalMeters,
    Expression<String>? notes,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (syncId != null) 'sync_id': syncId,
      if (bikeId != null) 'bike_id': bikeId,
      if (name != null) 'name': name,
      if (category != null) 'category': category,
      if (description != null) 'description': description,
      if (installedAt != null) 'installed_at': installedAt,
      if (retiredAt != null) 'retired_at': retiredAt,
      if (initialDistanceMeters != null)
        'initial_distance_meters': initialDistanceMeters,
      if (serviceIntervalMeters != null)
        'service_interval_meters': serviceIntervalMeters,
      if (notes != null) 'notes': notes,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  ComponentsCompanion copyWith({
    Value<int>? id,
    Value<String>? syncId,
    Value<int>? bikeId,
    Value<String>? name,
    Value<String>? category,
    Value<String>? description,
    Value<DateTime>? installedAt,
    Value<DateTime?>? retiredAt,
    Value<double>? initialDistanceMeters,
    Value<double?>? serviceIntervalMeters,
    Value<String>? notes,
    Value<DateTime>? updatedAt,
  }) {
    return ComponentsCompanion(
      id: id ?? this.id,
      syncId: syncId ?? this.syncId,
      bikeId: bikeId ?? this.bikeId,
      name: name ?? this.name,
      category: category ?? this.category,
      description: description ?? this.description,
      installedAt: installedAt ?? this.installedAt,
      retiredAt: retiredAt ?? this.retiredAt,
      initialDistanceMeters:
          initialDistanceMeters ?? this.initialDistanceMeters,
      serviceIntervalMeters:
          serviceIntervalMeters ?? this.serviceIntervalMeters,
      notes: notes ?? this.notes,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (syncId.present) {
      map['sync_id'] = Variable<String>(syncId.value);
    }
    if (bikeId.present) {
      map['bike_id'] = Variable<int>(bikeId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (installedAt.present) {
      map['installed_at'] = Variable<DateTime>(installedAt.value);
    }
    if (retiredAt.present) {
      map['retired_at'] = Variable<DateTime>(retiredAt.value);
    }
    if (initialDistanceMeters.present) {
      map['initial_distance_meters'] = Variable<double>(
        initialDistanceMeters.value,
      );
    }
    if (serviceIntervalMeters.present) {
      map['service_interval_meters'] = Variable<double>(
        serviceIntervalMeters.value,
      );
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ComponentsCompanion(')
          ..write('id: $id, ')
          ..write('syncId: $syncId, ')
          ..write('bikeId: $bikeId, ')
          ..write('name: $name, ')
          ..write('category: $category, ')
          ..write('description: $description, ')
          ..write('installedAt: $installedAt, ')
          ..write('retiredAt: $retiredAt, ')
          ..write('initialDistanceMeters: $initialDistanceMeters, ')
          ..write('serviceIntervalMeters: $serviceIntervalMeters, ')
          ..write('notes: $notes, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $ServiceEventsTable extends ServiceEvents
    with TableInfo<$ServiceEventsTable, ServiceEvent> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ServiceEventsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _syncIdMeta = const VerificationMeta('syncId');
  @override
  late final GeneratedColumn<String> syncId = GeneratedColumn<String>(
    'sync_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _componentIdMeta = const VerificationMeta(
    'componentId',
  );
  @override
  late final GeneratedColumn<int> componentId = GeneratedColumn<int>(
    'component_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES components (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _servicedAtMeta = const VerificationMeta(
    'servicedAt',
  );
  @override
  late final GeneratedColumn<DateTime> servicedAt = GeneratedColumn<DateTime>(
    'serviced_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _resetsServiceCounterMeta =
      const VerificationMeta('resetsServiceCounter');
  @override
  late final GeneratedColumn<bool> resetsServiceCounter = GeneratedColumn<bool>(
    'resets_service_counter',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("resets_service_counter" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    syncId,
    componentId,
    servicedAt,
    description,
    resetsServiceCounter,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'service_events';
  @override
  VerificationContext validateIntegrity(
    Insertable<ServiceEvent> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('sync_id')) {
      context.handle(
        _syncIdMeta,
        syncId.isAcceptableOrUnknown(data['sync_id']!, _syncIdMeta),
      );
    }
    if (data.containsKey('component_id')) {
      context.handle(
        _componentIdMeta,
        componentId.isAcceptableOrUnknown(
          data['component_id']!,
          _componentIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_componentIdMeta);
    }
    if (data.containsKey('serviced_at')) {
      context.handle(
        _servicedAtMeta,
        servicedAt.isAcceptableOrUnknown(data['serviced_at']!, _servicedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_servicedAtMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    if (data.containsKey('resets_service_counter')) {
      context.handle(
        _resetsServiceCounterMeta,
        resetsServiceCounter.isAcceptableOrUnknown(
          data['resets_service_counter']!,
          _resetsServiceCounterMeta,
        ),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ServiceEvent map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ServiceEvent(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      syncId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_id'],
      )!,
      componentId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}component_id'],
      )!,
      servicedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}serviced_at'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      )!,
      resetsServiceCounter: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}resets_service_counter'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $ServiceEventsTable createAlias(String alias) {
    return $ServiceEventsTable(attachedDatabase, alias);
  }
}

class ServiceEvent extends DataClass implements Insertable<ServiceEvent> {
  final int id;
  final String syncId;
  final int componentId;
  final DateTime servicedAt;
  final String description;
  final bool resetsServiceCounter;
  final DateTime updatedAt;
  const ServiceEvent({
    required this.id,
    required this.syncId,
    required this.componentId,
    required this.servicedAt,
    required this.description,
    required this.resetsServiceCounter,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['sync_id'] = Variable<String>(syncId);
    map['component_id'] = Variable<int>(componentId);
    map['serviced_at'] = Variable<DateTime>(servicedAt);
    map['description'] = Variable<String>(description);
    map['resets_service_counter'] = Variable<bool>(resetsServiceCounter);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  ServiceEventsCompanion toCompanion(bool nullToAbsent) {
    return ServiceEventsCompanion(
      id: Value(id),
      syncId: Value(syncId),
      componentId: Value(componentId),
      servicedAt: Value(servicedAt),
      description: Value(description),
      resetsServiceCounter: Value(resetsServiceCounter),
      updatedAt: Value(updatedAt),
    );
  }

  factory ServiceEvent.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ServiceEvent(
      id: serializer.fromJson<int>(json['id']),
      syncId: serializer.fromJson<String>(json['syncId']),
      componentId: serializer.fromJson<int>(json['componentId']),
      servicedAt: serializer.fromJson<DateTime>(json['servicedAt']),
      description: serializer.fromJson<String>(json['description']),
      resetsServiceCounter: serializer.fromJson<bool>(
        json['resetsServiceCounter'],
      ),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'syncId': serializer.toJson<String>(syncId),
      'componentId': serializer.toJson<int>(componentId),
      'servicedAt': serializer.toJson<DateTime>(servicedAt),
      'description': serializer.toJson<String>(description),
      'resetsServiceCounter': serializer.toJson<bool>(resetsServiceCounter),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  ServiceEvent copyWith({
    int? id,
    String? syncId,
    int? componentId,
    DateTime? servicedAt,
    String? description,
    bool? resetsServiceCounter,
    DateTime? updatedAt,
  }) => ServiceEvent(
    id: id ?? this.id,
    syncId: syncId ?? this.syncId,
    componentId: componentId ?? this.componentId,
    servicedAt: servicedAt ?? this.servicedAt,
    description: description ?? this.description,
    resetsServiceCounter: resetsServiceCounter ?? this.resetsServiceCounter,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  ServiceEvent copyWithCompanion(ServiceEventsCompanion data) {
    return ServiceEvent(
      id: data.id.present ? data.id.value : this.id,
      syncId: data.syncId.present ? data.syncId.value : this.syncId,
      componentId: data.componentId.present
          ? data.componentId.value
          : this.componentId,
      servicedAt: data.servicedAt.present
          ? data.servicedAt.value
          : this.servicedAt,
      description: data.description.present
          ? data.description.value
          : this.description,
      resetsServiceCounter: data.resetsServiceCounter.present
          ? data.resetsServiceCounter.value
          : this.resetsServiceCounter,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ServiceEvent(')
          ..write('id: $id, ')
          ..write('syncId: $syncId, ')
          ..write('componentId: $componentId, ')
          ..write('servicedAt: $servicedAt, ')
          ..write('description: $description, ')
          ..write('resetsServiceCounter: $resetsServiceCounter, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    syncId,
    componentId,
    servicedAt,
    description,
    resetsServiceCounter,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ServiceEvent &&
          other.id == this.id &&
          other.syncId == this.syncId &&
          other.componentId == this.componentId &&
          other.servicedAt == this.servicedAt &&
          other.description == this.description &&
          other.resetsServiceCounter == this.resetsServiceCounter &&
          other.updatedAt == this.updatedAt);
}

class ServiceEventsCompanion extends UpdateCompanion<ServiceEvent> {
  final Value<int> id;
  final Value<String> syncId;
  final Value<int> componentId;
  final Value<DateTime> servicedAt;
  final Value<String> description;
  final Value<bool> resetsServiceCounter;
  final Value<DateTime> updatedAt;
  const ServiceEventsCompanion({
    this.id = const Value.absent(),
    this.syncId = const Value.absent(),
    this.componentId = const Value.absent(),
    this.servicedAt = const Value.absent(),
    this.description = const Value.absent(),
    this.resetsServiceCounter = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  ServiceEventsCompanion.insert({
    this.id = const Value.absent(),
    this.syncId = const Value.absent(),
    required int componentId,
    required DateTime servicedAt,
    this.description = const Value.absent(),
    this.resetsServiceCounter = const Value.absent(),
    this.updatedAt = const Value.absent(),
  }) : componentId = Value(componentId),
       servicedAt = Value(servicedAt);
  static Insertable<ServiceEvent> custom({
    Expression<int>? id,
    Expression<String>? syncId,
    Expression<int>? componentId,
    Expression<DateTime>? servicedAt,
    Expression<String>? description,
    Expression<bool>? resetsServiceCounter,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (syncId != null) 'sync_id': syncId,
      if (componentId != null) 'component_id': componentId,
      if (servicedAt != null) 'serviced_at': servicedAt,
      if (description != null) 'description': description,
      if (resetsServiceCounter != null)
        'resets_service_counter': resetsServiceCounter,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  ServiceEventsCompanion copyWith({
    Value<int>? id,
    Value<String>? syncId,
    Value<int>? componentId,
    Value<DateTime>? servicedAt,
    Value<String>? description,
    Value<bool>? resetsServiceCounter,
    Value<DateTime>? updatedAt,
  }) {
    return ServiceEventsCompanion(
      id: id ?? this.id,
      syncId: syncId ?? this.syncId,
      componentId: componentId ?? this.componentId,
      servicedAt: servicedAt ?? this.servicedAt,
      description: description ?? this.description,
      resetsServiceCounter: resetsServiceCounter ?? this.resetsServiceCounter,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (syncId.present) {
      map['sync_id'] = Variable<String>(syncId.value);
    }
    if (componentId.present) {
      map['component_id'] = Variable<int>(componentId.value);
    }
    if (servicedAt.present) {
      map['serviced_at'] = Variable<DateTime>(servicedAt.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (resetsServiceCounter.present) {
      map['resets_service_counter'] = Variable<bool>(
        resetsServiceCounter.value,
      );
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ServiceEventsCompanion(')
          ..write('id: $id, ')
          ..write('syncId: $syncId, ')
          ..write('componentId: $componentId, ')
          ..write('servicedAt: $servicedAt, ')
          ..write('description: $description, ')
          ..write('resetsServiceCounter: $resetsServiceCounter, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $RidesTable extends Rides with TableInfo<$RidesTable, Ride> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RidesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _syncIdMeta = const VerificationMeta('syncId');
  @override
  late final GeneratedColumn<String> syncId = GeneratedColumn<String>(
    'sync_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _bikeIdMeta = const VerificationMeta('bikeId');
  @override
  late final GeneratedColumn<int> bikeId = GeneratedColumn<int>(
    'bike_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES bikes (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _stravaActivityIdMeta = const VerificationMeta(
    'stravaActivityId',
  );
  @override
  late final GeneratedColumn<String> stravaActivityId = GeneratedColumn<String>(
    'strava_activity_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('Ride'),
  );
  static const VerificationMeta _activityTypeMeta = const VerificationMeta(
    'activityType',
  );
  @override
  late final GeneratedColumn<String> activityType = GeneratedColumn<String>(
    'activity_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('Ride'),
  );
  static const VerificationMeta _rideDateMeta = const VerificationMeta(
    'rideDate',
  );
  @override
  late final GeneratedColumn<DateTime> rideDate = GeneratedColumn<DateTime>(
    'ride_date',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _distanceMetersMeta = const VerificationMeta(
    'distanceMeters',
  );
  @override
  late final GeneratedColumn<double> distanceMeters = GeneratedColumn<double>(
    'distance_meters',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _movingTimeSecondsMeta = const VerificationMeta(
    'movingTimeSeconds',
  );
  @override
  late final GeneratedColumn<int> movingTimeSeconds = GeneratedColumn<int>(
    'moving_time_seconds',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _elevationGainMetersMeta =
      const VerificationMeta('elevationGainMeters');
  @override
  late final GeneratedColumn<double> elevationGainMeters =
      GeneratedColumn<double>(
        'elevation_gain_meters',
        aliasedName,
        true,
        type: DriftSqlType.double,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('manual'),
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    syncId,
    bikeId,
    stravaActivityId,
    name,
    activityType,
    rideDate,
    distanceMeters,
    movingTimeSeconds,
    elevationGainMeters,
    source,
    notes,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'rides';
  @override
  VerificationContext validateIntegrity(
    Insertable<Ride> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('sync_id')) {
      context.handle(
        _syncIdMeta,
        syncId.isAcceptableOrUnknown(data['sync_id']!, _syncIdMeta),
      );
    }
    if (data.containsKey('bike_id')) {
      context.handle(
        _bikeIdMeta,
        bikeId.isAcceptableOrUnknown(data['bike_id']!, _bikeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_bikeIdMeta);
    }
    if (data.containsKey('strava_activity_id')) {
      context.handle(
        _stravaActivityIdMeta,
        stravaActivityId.isAcceptableOrUnknown(
          data['strava_activity_id']!,
          _stravaActivityIdMeta,
        ),
      );
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    }
    if (data.containsKey('activity_type')) {
      context.handle(
        _activityTypeMeta,
        activityType.isAcceptableOrUnknown(
          data['activity_type']!,
          _activityTypeMeta,
        ),
      );
    }
    if (data.containsKey('ride_date')) {
      context.handle(
        _rideDateMeta,
        rideDate.isAcceptableOrUnknown(data['ride_date']!, _rideDateMeta),
      );
    } else if (isInserting) {
      context.missing(_rideDateMeta);
    }
    if (data.containsKey('distance_meters')) {
      context.handle(
        _distanceMetersMeta,
        distanceMeters.isAcceptableOrUnknown(
          data['distance_meters']!,
          _distanceMetersMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_distanceMetersMeta);
    }
    if (data.containsKey('moving_time_seconds')) {
      context.handle(
        _movingTimeSecondsMeta,
        movingTimeSeconds.isAcceptableOrUnknown(
          data['moving_time_seconds']!,
          _movingTimeSecondsMeta,
        ),
      );
    }
    if (data.containsKey('elevation_gain_meters')) {
      context.handle(
        _elevationGainMetersMeta,
        elevationGainMeters.isAcceptableOrUnknown(
          data['elevation_gain_meters']!,
          _elevationGainMetersMeta,
        ),
      );
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Ride map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Ride(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      syncId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_id'],
      )!,
      bikeId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}bike_id'],
      )!,
      stravaActivityId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}strava_activity_id'],
      ),
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      activityType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}activity_type'],
      )!,
      rideDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}ride_date'],
      )!,
      distanceMeters: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}distance_meters'],
      )!,
      movingTimeSeconds: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}moving_time_seconds'],
      ),
      elevationGainMeters: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}elevation_gain_meters'],
      ),
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $RidesTable createAlias(String alias) {
    return $RidesTable(attachedDatabase, alias);
  }
}

class Ride extends DataClass implements Insertable<Ride> {
  final int id;
  final String syncId;
  final int bikeId;
  final String? stravaActivityId;
  final String name;
  final String activityType;
  final DateTime rideDate;
  final double distanceMeters;
  final int? movingTimeSeconds;
  final double? elevationGainMeters;
  final String source;
  final String notes;
  final DateTime updatedAt;
  const Ride({
    required this.id,
    required this.syncId,
    required this.bikeId,
    this.stravaActivityId,
    required this.name,
    required this.activityType,
    required this.rideDate,
    required this.distanceMeters,
    this.movingTimeSeconds,
    this.elevationGainMeters,
    required this.source,
    required this.notes,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['sync_id'] = Variable<String>(syncId);
    map['bike_id'] = Variable<int>(bikeId);
    if (!nullToAbsent || stravaActivityId != null) {
      map['strava_activity_id'] = Variable<String>(stravaActivityId);
    }
    map['name'] = Variable<String>(name);
    map['activity_type'] = Variable<String>(activityType);
    map['ride_date'] = Variable<DateTime>(rideDate);
    map['distance_meters'] = Variable<double>(distanceMeters);
    if (!nullToAbsent || movingTimeSeconds != null) {
      map['moving_time_seconds'] = Variable<int>(movingTimeSeconds);
    }
    if (!nullToAbsent || elevationGainMeters != null) {
      map['elevation_gain_meters'] = Variable<double>(elevationGainMeters);
    }
    map['source'] = Variable<String>(source);
    map['notes'] = Variable<String>(notes);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  RidesCompanion toCompanion(bool nullToAbsent) {
    return RidesCompanion(
      id: Value(id),
      syncId: Value(syncId),
      bikeId: Value(bikeId),
      stravaActivityId: stravaActivityId == null && nullToAbsent
          ? const Value.absent()
          : Value(stravaActivityId),
      name: Value(name),
      activityType: Value(activityType),
      rideDate: Value(rideDate),
      distanceMeters: Value(distanceMeters),
      movingTimeSeconds: movingTimeSeconds == null && nullToAbsent
          ? const Value.absent()
          : Value(movingTimeSeconds),
      elevationGainMeters: elevationGainMeters == null && nullToAbsent
          ? const Value.absent()
          : Value(elevationGainMeters),
      source: Value(source),
      notes: Value(notes),
      updatedAt: Value(updatedAt),
    );
  }

  factory Ride.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Ride(
      id: serializer.fromJson<int>(json['id']),
      syncId: serializer.fromJson<String>(json['syncId']),
      bikeId: serializer.fromJson<int>(json['bikeId']),
      stravaActivityId: serializer.fromJson<String?>(json['stravaActivityId']),
      name: serializer.fromJson<String>(json['name']),
      activityType: serializer.fromJson<String>(json['activityType']),
      rideDate: serializer.fromJson<DateTime>(json['rideDate']),
      distanceMeters: serializer.fromJson<double>(json['distanceMeters']),
      movingTimeSeconds: serializer.fromJson<int?>(json['movingTimeSeconds']),
      elevationGainMeters: serializer.fromJson<double?>(
        json['elevationGainMeters'],
      ),
      source: serializer.fromJson<String>(json['source']),
      notes: serializer.fromJson<String>(json['notes']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'syncId': serializer.toJson<String>(syncId),
      'bikeId': serializer.toJson<int>(bikeId),
      'stravaActivityId': serializer.toJson<String?>(stravaActivityId),
      'name': serializer.toJson<String>(name),
      'activityType': serializer.toJson<String>(activityType),
      'rideDate': serializer.toJson<DateTime>(rideDate),
      'distanceMeters': serializer.toJson<double>(distanceMeters),
      'movingTimeSeconds': serializer.toJson<int?>(movingTimeSeconds),
      'elevationGainMeters': serializer.toJson<double?>(elevationGainMeters),
      'source': serializer.toJson<String>(source),
      'notes': serializer.toJson<String>(notes),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  Ride copyWith({
    int? id,
    String? syncId,
    int? bikeId,
    Value<String?> stravaActivityId = const Value.absent(),
    String? name,
    String? activityType,
    DateTime? rideDate,
    double? distanceMeters,
    Value<int?> movingTimeSeconds = const Value.absent(),
    Value<double?> elevationGainMeters = const Value.absent(),
    String? source,
    String? notes,
    DateTime? updatedAt,
  }) => Ride(
    id: id ?? this.id,
    syncId: syncId ?? this.syncId,
    bikeId: bikeId ?? this.bikeId,
    stravaActivityId: stravaActivityId.present
        ? stravaActivityId.value
        : this.stravaActivityId,
    name: name ?? this.name,
    activityType: activityType ?? this.activityType,
    rideDate: rideDate ?? this.rideDate,
    distanceMeters: distanceMeters ?? this.distanceMeters,
    movingTimeSeconds: movingTimeSeconds.present
        ? movingTimeSeconds.value
        : this.movingTimeSeconds,
    elevationGainMeters: elevationGainMeters.present
        ? elevationGainMeters.value
        : this.elevationGainMeters,
    source: source ?? this.source,
    notes: notes ?? this.notes,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  Ride copyWithCompanion(RidesCompanion data) {
    return Ride(
      id: data.id.present ? data.id.value : this.id,
      syncId: data.syncId.present ? data.syncId.value : this.syncId,
      bikeId: data.bikeId.present ? data.bikeId.value : this.bikeId,
      stravaActivityId: data.stravaActivityId.present
          ? data.stravaActivityId.value
          : this.stravaActivityId,
      name: data.name.present ? data.name.value : this.name,
      activityType: data.activityType.present
          ? data.activityType.value
          : this.activityType,
      rideDate: data.rideDate.present ? data.rideDate.value : this.rideDate,
      distanceMeters: data.distanceMeters.present
          ? data.distanceMeters.value
          : this.distanceMeters,
      movingTimeSeconds: data.movingTimeSeconds.present
          ? data.movingTimeSeconds.value
          : this.movingTimeSeconds,
      elevationGainMeters: data.elevationGainMeters.present
          ? data.elevationGainMeters.value
          : this.elevationGainMeters,
      source: data.source.present ? data.source.value : this.source,
      notes: data.notes.present ? data.notes.value : this.notes,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Ride(')
          ..write('id: $id, ')
          ..write('syncId: $syncId, ')
          ..write('bikeId: $bikeId, ')
          ..write('stravaActivityId: $stravaActivityId, ')
          ..write('name: $name, ')
          ..write('activityType: $activityType, ')
          ..write('rideDate: $rideDate, ')
          ..write('distanceMeters: $distanceMeters, ')
          ..write('movingTimeSeconds: $movingTimeSeconds, ')
          ..write('elevationGainMeters: $elevationGainMeters, ')
          ..write('source: $source, ')
          ..write('notes: $notes, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    syncId,
    bikeId,
    stravaActivityId,
    name,
    activityType,
    rideDate,
    distanceMeters,
    movingTimeSeconds,
    elevationGainMeters,
    source,
    notes,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Ride &&
          other.id == this.id &&
          other.syncId == this.syncId &&
          other.bikeId == this.bikeId &&
          other.stravaActivityId == this.stravaActivityId &&
          other.name == this.name &&
          other.activityType == this.activityType &&
          other.rideDate == this.rideDate &&
          other.distanceMeters == this.distanceMeters &&
          other.movingTimeSeconds == this.movingTimeSeconds &&
          other.elevationGainMeters == this.elevationGainMeters &&
          other.source == this.source &&
          other.notes == this.notes &&
          other.updatedAt == this.updatedAt);
}

class RidesCompanion extends UpdateCompanion<Ride> {
  final Value<int> id;
  final Value<String> syncId;
  final Value<int> bikeId;
  final Value<String?> stravaActivityId;
  final Value<String> name;
  final Value<String> activityType;
  final Value<DateTime> rideDate;
  final Value<double> distanceMeters;
  final Value<int?> movingTimeSeconds;
  final Value<double?> elevationGainMeters;
  final Value<String> source;
  final Value<String> notes;
  final Value<DateTime> updatedAt;
  const RidesCompanion({
    this.id = const Value.absent(),
    this.syncId = const Value.absent(),
    this.bikeId = const Value.absent(),
    this.stravaActivityId = const Value.absent(),
    this.name = const Value.absent(),
    this.activityType = const Value.absent(),
    this.rideDate = const Value.absent(),
    this.distanceMeters = const Value.absent(),
    this.movingTimeSeconds = const Value.absent(),
    this.elevationGainMeters = const Value.absent(),
    this.source = const Value.absent(),
    this.notes = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  RidesCompanion.insert({
    this.id = const Value.absent(),
    this.syncId = const Value.absent(),
    required int bikeId,
    this.stravaActivityId = const Value.absent(),
    this.name = const Value.absent(),
    this.activityType = const Value.absent(),
    required DateTime rideDate,
    required double distanceMeters,
    this.movingTimeSeconds = const Value.absent(),
    this.elevationGainMeters = const Value.absent(),
    this.source = const Value.absent(),
    this.notes = const Value.absent(),
    this.updatedAt = const Value.absent(),
  }) : bikeId = Value(bikeId),
       rideDate = Value(rideDate),
       distanceMeters = Value(distanceMeters);
  static Insertable<Ride> custom({
    Expression<int>? id,
    Expression<String>? syncId,
    Expression<int>? bikeId,
    Expression<String>? stravaActivityId,
    Expression<String>? name,
    Expression<String>? activityType,
    Expression<DateTime>? rideDate,
    Expression<double>? distanceMeters,
    Expression<int>? movingTimeSeconds,
    Expression<double>? elevationGainMeters,
    Expression<String>? source,
    Expression<String>? notes,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (syncId != null) 'sync_id': syncId,
      if (bikeId != null) 'bike_id': bikeId,
      if (stravaActivityId != null) 'strava_activity_id': stravaActivityId,
      if (name != null) 'name': name,
      if (activityType != null) 'activity_type': activityType,
      if (rideDate != null) 'ride_date': rideDate,
      if (distanceMeters != null) 'distance_meters': distanceMeters,
      if (movingTimeSeconds != null) 'moving_time_seconds': movingTimeSeconds,
      if (elevationGainMeters != null)
        'elevation_gain_meters': elevationGainMeters,
      if (source != null) 'source': source,
      if (notes != null) 'notes': notes,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  RidesCompanion copyWith({
    Value<int>? id,
    Value<String>? syncId,
    Value<int>? bikeId,
    Value<String?>? stravaActivityId,
    Value<String>? name,
    Value<String>? activityType,
    Value<DateTime>? rideDate,
    Value<double>? distanceMeters,
    Value<int?>? movingTimeSeconds,
    Value<double?>? elevationGainMeters,
    Value<String>? source,
    Value<String>? notes,
    Value<DateTime>? updatedAt,
  }) {
    return RidesCompanion(
      id: id ?? this.id,
      syncId: syncId ?? this.syncId,
      bikeId: bikeId ?? this.bikeId,
      stravaActivityId: stravaActivityId ?? this.stravaActivityId,
      name: name ?? this.name,
      activityType: activityType ?? this.activityType,
      rideDate: rideDate ?? this.rideDate,
      distanceMeters: distanceMeters ?? this.distanceMeters,
      movingTimeSeconds: movingTimeSeconds ?? this.movingTimeSeconds,
      elevationGainMeters: elevationGainMeters ?? this.elevationGainMeters,
      source: source ?? this.source,
      notes: notes ?? this.notes,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (syncId.present) {
      map['sync_id'] = Variable<String>(syncId.value);
    }
    if (bikeId.present) {
      map['bike_id'] = Variable<int>(bikeId.value);
    }
    if (stravaActivityId.present) {
      map['strava_activity_id'] = Variable<String>(stravaActivityId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (activityType.present) {
      map['activity_type'] = Variable<String>(activityType.value);
    }
    if (rideDate.present) {
      map['ride_date'] = Variable<DateTime>(rideDate.value);
    }
    if (distanceMeters.present) {
      map['distance_meters'] = Variable<double>(distanceMeters.value);
    }
    if (movingTimeSeconds.present) {
      map['moving_time_seconds'] = Variable<int>(movingTimeSeconds.value);
    }
    if (elevationGainMeters.present) {
      map['elevation_gain_meters'] = Variable<double>(
        elevationGainMeters.value,
      );
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RidesCompanion(')
          ..write('id: $id, ')
          ..write('syncId: $syncId, ')
          ..write('bikeId: $bikeId, ')
          ..write('stravaActivityId: $stravaActivityId, ')
          ..write('name: $name, ')
          ..write('activityType: $activityType, ')
          ..write('rideDate: $rideDate, ')
          ..write('distanceMeters: $distanceMeters, ')
          ..write('movingTimeSeconds: $movingTimeSeconds, ')
          ..write('elevationGainMeters: $elevationGainMeters, ')
          ..write('source: $source, ')
          ..write('notes: $notes, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $SyncTombstonesTable extends SyncTombstones
    with TableInfo<$SyncTombstonesTable, SyncTombstone> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncTombstonesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _syncIdMeta = const VerificationMeta('syncId');
  @override
  late final GeneratedColumn<String> syncId = GeneratedColumn<String>(
    'sync_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entityTypeMeta = const VerificationMeta(
    'entityType',
  );
  @override
  late final GeneratedColumn<String> entityType = GeneratedColumn<String>(
    'entity_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [syncId, entityType, deletedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_tombstones';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncTombstone> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('sync_id')) {
      context.handle(
        _syncIdMeta,
        syncId.isAcceptableOrUnknown(data['sync_id']!, _syncIdMeta),
      );
    } else if (isInserting) {
      context.missing(_syncIdMeta);
    }
    if (data.containsKey('entity_type')) {
      context.handle(
        _entityTypeMeta,
        entityType.isAcceptableOrUnknown(data['entity_type']!, _entityTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_entityTypeMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_deletedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {syncId};
  @override
  SyncTombstone map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncTombstone(
      syncId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_id'],
      )!,
      entityType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entity_type'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      )!,
    );
  }

  @override
  $SyncTombstonesTable createAlias(String alias) {
    return $SyncTombstonesTable(attachedDatabase, alias);
  }
}

class SyncTombstone extends DataClass implements Insertable<SyncTombstone> {
  final String syncId;
  final String entityType;
  final DateTime deletedAt;
  const SyncTombstone({
    required this.syncId,
    required this.entityType,
    required this.deletedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['sync_id'] = Variable<String>(syncId);
    map['entity_type'] = Variable<String>(entityType);
    map['deleted_at'] = Variable<DateTime>(deletedAt);
    return map;
  }

  SyncTombstonesCompanion toCompanion(bool nullToAbsent) {
    return SyncTombstonesCompanion(
      syncId: Value(syncId),
      entityType: Value(entityType),
      deletedAt: Value(deletedAt),
    );
  }

  factory SyncTombstone.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncTombstone(
      syncId: serializer.fromJson<String>(json['syncId']),
      entityType: serializer.fromJson<String>(json['entityType']),
      deletedAt: serializer.fromJson<DateTime>(json['deletedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'syncId': serializer.toJson<String>(syncId),
      'entityType': serializer.toJson<String>(entityType),
      'deletedAt': serializer.toJson<DateTime>(deletedAt),
    };
  }

  SyncTombstone copyWith({
    String? syncId,
    String? entityType,
    DateTime? deletedAt,
  }) => SyncTombstone(
    syncId: syncId ?? this.syncId,
    entityType: entityType ?? this.entityType,
    deletedAt: deletedAt ?? this.deletedAt,
  );
  SyncTombstone copyWithCompanion(SyncTombstonesCompanion data) {
    return SyncTombstone(
      syncId: data.syncId.present ? data.syncId.value : this.syncId,
      entityType: data.entityType.present
          ? data.entityType.value
          : this.entityType,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncTombstone(')
          ..write('syncId: $syncId, ')
          ..write('entityType: $entityType, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(syncId, entityType, deletedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncTombstone &&
          other.syncId == this.syncId &&
          other.entityType == this.entityType &&
          other.deletedAt == this.deletedAt);
}

class SyncTombstonesCompanion extends UpdateCompanion<SyncTombstone> {
  final Value<String> syncId;
  final Value<String> entityType;
  final Value<DateTime> deletedAt;
  final Value<int> rowid;
  const SyncTombstonesCompanion({
    this.syncId = const Value.absent(),
    this.entityType = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncTombstonesCompanion.insert({
    required String syncId,
    required String entityType,
    required DateTime deletedAt,
    this.rowid = const Value.absent(),
  }) : syncId = Value(syncId),
       entityType = Value(entityType),
       deletedAt = Value(deletedAt);
  static Insertable<SyncTombstone> custom({
    Expression<String>? syncId,
    Expression<String>? entityType,
    Expression<DateTime>? deletedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (syncId != null) 'sync_id': syncId,
      if (entityType != null) 'entity_type': entityType,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncTombstonesCompanion copyWith({
    Value<String>? syncId,
    Value<String>? entityType,
    Value<DateTime>? deletedAt,
    Value<int>? rowid,
  }) {
    return SyncTombstonesCompanion(
      syncId: syncId ?? this.syncId,
      entityType: entityType ?? this.entityType,
      deletedAt: deletedAt ?? this.deletedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (syncId.present) {
      map['sync_id'] = Variable<String>(syncId.value);
    }
    if (entityType.present) {
      map['entity_type'] = Variable<String>(entityType.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncTombstonesCompanion(')
          ..write('syncId: $syncId, ')
          ..write('entityType: $entityType, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $BikesTable bikes = $BikesTable(this);
  late final $ComponentsTable components = $ComponentsTable(this);
  late final $ServiceEventsTable serviceEvents = $ServiceEventsTable(this);
  late final $RidesTable rides = $RidesTable(this);
  late final $SyncTombstonesTable syncTombstones = $SyncTombstonesTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    bikes,
    components,
    serviceEvents,
    rides,
    syncTombstones,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'bikes',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('components', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'components',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('service_events', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'bikes',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('rides', kind: UpdateKind.delete)],
    ),
  ]);
}

typedef $$BikesTableCreateCompanionBuilder = BikesCompanion Function({
  Value<int> id,
  Value<String> syncId,
  required String name,
  Value<int?> modelYear,
  Value<String> brand,
  Value<String> model,
  Value<String> brandModel,
  Value<String> serialNumber,
  Value<String> bikeType,
  Value<String?> stravaGearName,
  Value<double> initialDistanceMeters,
  Value<String> notes,
  Value<String?> photoFileName,
  Value<String?> iconStyle,
  Value<String?> iconCompanion,
  Value<String?> accentColorHex,
  Value<bool> isArchived,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
});
typedef $$BikesTableUpdateCompanionBuilder = BikesCompanion Function({
  Value<int> id,
  Value<String> syncId,
  Value<String> name,
  Value<int?> modelYear,
  Value<String> brand,
  Value<String> model,
  Value<String> brandModel,
  Value<String> serialNumber,
  Value<String> bikeType,
  Value<String?> stravaGearName,
  Value<double> initialDistanceMeters,
  Value<String> notes,
  Value<String?> photoFileName,
  Value<String?> iconStyle,
  Value<String?> iconCompanion,
  Value<String?> accentColorHex,
  Value<bool> isArchived,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
});

final class $$BikesTableReferences
    extends BaseReferences<_$AppDatabase, $BikesTable, Bike> {
  $$BikesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$ComponentsTable, List<BikeComponent>>
  _componentsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.components,
    aliasName: 'bikes__id__components__bike_id',
  );

  $$ComponentsTableProcessedTableManager get componentsRefs {
    final manager = $$ComponentsTableTableManager(
      $_db,
      $_db.components,
    ).filter((f) => f.bikeId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_componentsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$RidesTable, List<Ride>> _ridesRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.rides,
    aliasName: 'bikes__id__rides__bike_id',
  );

  $$RidesTableProcessedTableManager get ridesRefs {
    final manager = $$RidesTableTableManager(
      $_db,
      $_db.rides,
    ).filter((f) => f.bikeId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_ridesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$BikesTableFilterComposer extends Composer<_$AppDatabase, $BikesTable> {
  $$BikesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncId => $composableBuilder(
    column: $table.syncId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get modelYear => $composableBuilder(
    column: $table.modelYear,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get brand => $composableBuilder(
    column: $table.brand,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get model => $composableBuilder(
    column: $table.model,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get brandModel => $composableBuilder(
    column: $table.brandModel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get serialNumber => $composableBuilder(
    column: $table.serialNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bikeType => $composableBuilder(
    column: $table.bikeType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get stravaGearName => $composableBuilder(
    column: $table.stravaGearName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get initialDistanceMeters => $composableBuilder(
    column: $table.initialDistanceMeters,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get photoFileName => $composableBuilder(
    column: $table.photoFileName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get iconStyle => $composableBuilder(
    column: $table.iconStyle,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get iconCompanion => $composableBuilder(
    column: $table.iconCompanion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get accentColorHex => $composableBuilder(
    column: $table.accentColorHex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isArchived => $composableBuilder(
    column: $table.isArchived,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> componentsRefs(
    Expression<bool> Function($$ComponentsTableFilterComposer f) f,
  ) {
    final $$ComponentsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.components,
      getReferencedColumn: (t) => t.bikeId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ComponentsTableFilterComposer(
            $db: $db,
            $table: $db.components,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> ridesRefs(
    Expression<bool> Function($$RidesTableFilterComposer f) f,
  ) {
    final $$RidesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.rides,
      getReferencedColumn: (t) => t.bikeId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RidesTableFilterComposer(
            $db: $db,
            $table: $db.rides,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$BikesTableOrderingComposer
    extends Composer<_$AppDatabase, $BikesTable> {
  $$BikesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncId => $composableBuilder(
    column: $table.syncId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get modelYear => $composableBuilder(
    column: $table.modelYear,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get brand => $composableBuilder(
    column: $table.brand,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get model => $composableBuilder(
    column: $table.model,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get brandModel => $composableBuilder(
    column: $table.brandModel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get serialNumber => $composableBuilder(
    column: $table.serialNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bikeType => $composableBuilder(
    column: $table.bikeType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get stravaGearName => $composableBuilder(
    column: $table.stravaGearName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get initialDistanceMeters => $composableBuilder(
    column: $table.initialDistanceMeters,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get photoFileName => $composableBuilder(
    column: $table.photoFileName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get iconStyle => $composableBuilder(
    column: $table.iconStyle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get iconCompanion => $composableBuilder(
    column: $table.iconCompanion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get accentColorHex => $composableBuilder(
    column: $table.accentColorHex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isArchived => $composableBuilder(
    column: $table.isArchived,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$BikesTableAnnotationComposer
    extends Composer<_$AppDatabase, $BikesTable> {
  $$BikesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get syncId =>
      $composableBuilder(column: $table.syncId, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get modelYear =>
      $composableBuilder(column: $table.modelYear, builder: (column) => column);

  GeneratedColumn<String> get brand =>
      $composableBuilder(column: $table.brand, builder: (column) => column);

  GeneratedColumn<String> get model =>
      $composableBuilder(column: $table.model, builder: (column) => column);

  GeneratedColumn<String> get brandModel => $composableBuilder(
    column: $table.brandModel,
    builder: (column) => column,
  );

  GeneratedColumn<String> get serialNumber => $composableBuilder(
    column: $table.serialNumber,
    builder: (column) => column,
  );

  GeneratedColumn<String> get bikeType =>
      $composableBuilder(column: $table.bikeType, builder: (column) => column);

  GeneratedColumn<String> get stravaGearName => $composableBuilder(
    column: $table.stravaGearName,
    builder: (column) => column,
  );

  GeneratedColumn<double> get initialDistanceMeters => $composableBuilder(
    column: $table.initialDistanceMeters,
    builder: (column) => column,
  );

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<String> get photoFileName => $composableBuilder(
    column: $table.photoFileName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get iconStyle =>
      $composableBuilder(column: $table.iconStyle, builder: (column) => column);

  GeneratedColumn<String> get iconCompanion => $composableBuilder(
    column: $table.iconCompanion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get accentColorHex => $composableBuilder(
    column: $table.accentColorHex,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isArchived => $composableBuilder(
    column: $table.isArchived,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  Expression<T> componentsRefs<T extends Object>(
    Expression<T> Function($$ComponentsTableAnnotationComposer a) f,
  ) {
    final $$ComponentsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.components,
      getReferencedColumn: (t) => t.bikeId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ComponentsTableAnnotationComposer(
            $db: $db,
            $table: $db.components,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> ridesRefs<T extends Object>(
    Expression<T> Function($$RidesTableAnnotationComposer a) f,
  ) {
    final $$RidesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.rides,
      getReferencedColumn: (t) => t.bikeId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RidesTableAnnotationComposer(
            $db: $db,
            $table: $db.rides,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$BikesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BikesTable,
          Bike,
          $$BikesTableFilterComposer,
          $$BikesTableOrderingComposer,
          $$BikesTableAnnotationComposer,
          $$BikesTableCreateCompanionBuilder,
          $$BikesTableUpdateCompanionBuilder,
          (Bike, $$BikesTableReferences),
          Bike,
          PrefetchHooks Function({bool componentsRefs, bool ridesRefs})
        > {
  $$BikesTableTableManager(_$AppDatabase db, $BikesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BikesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BikesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BikesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> syncId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<int?> modelYear = const Value.absent(),
                Value<String> brand = const Value.absent(),
                Value<String> model = const Value.absent(),
                Value<String> brandModel = const Value.absent(),
                Value<String> serialNumber = const Value.absent(),
                Value<String> bikeType = const Value.absent(),
                Value<String?> stravaGearName = const Value.absent(),
                Value<double> initialDistanceMeters = const Value.absent(),
                Value<String> notes = const Value.absent(),
                Value<String?> photoFileName = const Value.absent(),
                Value<String?> iconStyle = const Value.absent(),
                Value<String?> iconCompanion = const Value.absent(),
                Value<String?> accentColorHex = const Value.absent(),
                Value<bool> isArchived = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => BikesCompanion(
                id: id,
                syncId: syncId,
                name: name,
                modelYear: modelYear,
                brand: brand,
                model: model,
                brandModel: brandModel,
                serialNumber: serialNumber,
                bikeType: bikeType,
                stravaGearName: stravaGearName,
                initialDistanceMeters: initialDistanceMeters,
                notes: notes,
                photoFileName: photoFileName,
                iconStyle: iconStyle,
                iconCompanion: iconCompanion,
                accentColorHex: accentColorHex,
                isArchived: isArchived,
                createdAt: createdAt,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> syncId = const Value.absent(),
                required String name,
                Value<int?> modelYear = const Value.absent(),
                Value<String> brand = const Value.absent(),
                Value<String> model = const Value.absent(),
                Value<String> brandModel = const Value.absent(),
                Value<String> serialNumber = const Value.absent(),
                Value<String> bikeType = const Value.absent(),
                Value<String?> stravaGearName = const Value.absent(),
                Value<double> initialDistanceMeters = const Value.absent(),
                Value<String> notes = const Value.absent(),
                Value<String?> photoFileName = const Value.absent(),
                Value<String?> iconStyle = const Value.absent(),
                Value<String?> iconCompanion = const Value.absent(),
                Value<String?> accentColorHex = const Value.absent(),
                Value<bool> isArchived = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => BikesCompanion.insert(
                id: id,
                syncId: syncId,
                name: name,
                modelYear: modelYear,
                brand: brand,
                model: model,
                brandModel: brandModel,
                serialNumber: serialNumber,
                bikeType: bikeType,
                stravaGearName: stravaGearName,
                initialDistanceMeters: initialDistanceMeters,
                notes: notes,
                photoFileName: photoFileName,
                iconStyle: iconStyle,
                iconCompanion: iconCompanion,
                accentColorHex: accentColorHex,
                isArchived: isArchived,
                createdAt: createdAt,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$BikesTable, Bike>(table),
                  $$BikesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({componentsRefs = false, ridesRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (componentsRefs) db.components,
                if (ridesRefs) db.rides,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (componentsRefs)
                    await $_getPrefetchedDataByColumns<
                      Bike,
                      $BikesTable,
                      BikeComponent,
                      $ComponentsTable
                    >(
                      currentTable: table,
                      referencedTable: $$BikesTableReferences
                          ._componentsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$BikesTableReferences(db, table, p0).componentsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'bike_id',
                      typedResults: items,
                    ),
                  if (ridesRefs)
                    await $_getPrefetchedDataByColumns<
                      Bike,
                      $BikesTable,
                      Ride,
                      $RidesTable
                    >(
                      currentTable: table,
                      referencedTable: $$BikesTableReferences._ridesRefsTable(
                        db,
                      ),
                      managerFromTypedResult: (p0) =>
                          $$BikesTableReferences(db, table, p0).ridesRefs,
                      currentColumn: 'id',
                      referencedColumn: 'bike_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$BikesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BikesTable,
      Bike,
      $$BikesTableFilterComposer,
      $$BikesTableOrderingComposer,
      $$BikesTableAnnotationComposer,
      $$BikesTableCreateCompanionBuilder,
      $$BikesTableUpdateCompanionBuilder,
      (Bike, $$BikesTableReferences),
      Bike,
      PrefetchHooks Function({bool componentsRefs, bool ridesRefs})
    >;
typedef $$ComponentsTableCreateCompanionBuilder = ComponentsCompanion Function({
  Value<int> id,
  Value<String> syncId,
  required int bikeId,
  required String name,
  Value<String> category,
  Value<String> description,
  required DateTime installedAt,
  Value<DateTime?> retiredAt,
  Value<double> initialDistanceMeters,
  Value<double?> serviceIntervalMeters,
  Value<String> notes,
  Value<DateTime> updatedAt,
});
typedef $$ComponentsTableUpdateCompanionBuilder = ComponentsCompanion Function({
  Value<int> id,
  Value<String> syncId,
  Value<int> bikeId,
  Value<String> name,
  Value<String> category,
  Value<String> description,
  Value<DateTime> installedAt,
  Value<DateTime?> retiredAt,
  Value<double> initialDistanceMeters,
  Value<double?> serviceIntervalMeters,
  Value<String> notes,
  Value<DateTime> updatedAt,
});

final class $$ComponentsTableReferences
    extends BaseReferences<_$AppDatabase, $ComponentsTable, BikeComponent> {
  $$ComponentsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $BikesTable _bikeIdTable(_$AppDatabase db) =>
      db.bikes.createAlias('components__bike_id__bikes__id');

  $$BikesTableProcessedTableManager get bikeId {
    final $_column = $_itemColumn<int>('bike_id')!;

    final manager = $$BikesTableTableManager(
      $_db,
      $_db.bikes,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_bikeIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$ServiceEventsTable, List<ServiceEvent>>
  _serviceEventsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.serviceEvents,
    aliasName: 'components__id__service_events__component_id',
  );

  $$ServiceEventsTableProcessedTableManager get serviceEventsRefs {
    final manager = $$ServiceEventsTableTableManager(
      $_db,
      $_db.serviceEvents,
    ).filter((f) => f.componentId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_serviceEventsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$ComponentsTableFilterComposer
    extends Composer<_$AppDatabase, $ComponentsTable> {
  $$ComponentsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncId => $composableBuilder(
    column: $table.syncId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get installedAt => $composableBuilder(
    column: $table.installedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get retiredAt => $composableBuilder(
    column: $table.retiredAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get initialDistanceMeters => $composableBuilder(
    column: $table.initialDistanceMeters,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get serviceIntervalMeters => $composableBuilder(
    column: $table.serviceIntervalMeters,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$BikesTableFilterComposer get bikeId {
    final $$BikesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bikeId,
      referencedTable: $db.bikes,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BikesTableFilterComposer(
            $db: $db,
            $table: $db.bikes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> serviceEventsRefs(
    Expression<bool> Function($$ServiceEventsTableFilterComposer f) f,
  ) {
    final $$ServiceEventsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.serviceEvents,
      getReferencedColumn: (t) => t.componentId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ServiceEventsTableFilterComposer(
            $db: $db,
            $table: $db.serviceEvents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ComponentsTableOrderingComposer
    extends Composer<_$AppDatabase, $ComponentsTable> {
  $$ComponentsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncId => $composableBuilder(
    column: $table.syncId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get installedAt => $composableBuilder(
    column: $table.installedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get retiredAt => $composableBuilder(
    column: $table.retiredAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get initialDistanceMeters => $composableBuilder(
    column: $table.initialDistanceMeters,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get serviceIntervalMeters => $composableBuilder(
    column: $table.serviceIntervalMeters,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$BikesTableOrderingComposer get bikeId {
    final $$BikesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bikeId,
      referencedTable: $db.bikes,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BikesTableOrderingComposer(
            $db: $db,
            $table: $db.bikes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ComponentsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ComponentsTable> {
  $$ComponentsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get syncId =>
      $composableBuilder(column: $table.syncId, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get installedAt => $composableBuilder(
    column: $table.installedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get retiredAt =>
      $composableBuilder(column: $table.retiredAt, builder: (column) => column);

  GeneratedColumn<double> get initialDistanceMeters => $composableBuilder(
    column: $table.initialDistanceMeters,
    builder: (column) => column,
  );

  GeneratedColumn<double> get serviceIntervalMeters => $composableBuilder(
    column: $table.serviceIntervalMeters,
    builder: (column) => column,
  );

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$BikesTableAnnotationComposer get bikeId {
    final $$BikesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bikeId,
      referencedTable: $db.bikes,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BikesTableAnnotationComposer(
            $db: $db,
            $table: $db.bikes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> serviceEventsRefs<T extends Object>(
    Expression<T> Function($$ServiceEventsTableAnnotationComposer a) f,
  ) {
    final $$ServiceEventsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.serviceEvents,
      getReferencedColumn: (t) => t.componentId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ServiceEventsTableAnnotationComposer(
            $db: $db,
            $table: $db.serviceEvents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ComponentsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ComponentsTable,
          BikeComponent,
          $$ComponentsTableFilterComposer,
          $$ComponentsTableOrderingComposer,
          $$ComponentsTableAnnotationComposer,
          $$ComponentsTableCreateCompanionBuilder,
          $$ComponentsTableUpdateCompanionBuilder,
          (BikeComponent, $$ComponentsTableReferences),
          BikeComponent,
          PrefetchHooks Function({bool bikeId, bool serviceEventsRefs})
        > {
  $$ComponentsTableTableManager(_$AppDatabase db, $ComponentsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ComponentsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ComponentsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ComponentsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> syncId = const Value.absent(),
                Value<int> bikeId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<String> description = const Value.absent(),
                Value<DateTime> installedAt = const Value.absent(),
                Value<DateTime?> retiredAt = const Value.absent(),
                Value<double> initialDistanceMeters = const Value.absent(),
                Value<double?> serviceIntervalMeters = const Value.absent(),
                Value<String> notes = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => ComponentsCompanion(
                id: id,
                syncId: syncId,
                bikeId: bikeId,
                name: name,
                category: category,
                description: description,
                installedAt: installedAt,
                retiredAt: retiredAt,
                initialDistanceMeters: initialDistanceMeters,
                serviceIntervalMeters: serviceIntervalMeters,
                notes: notes,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> syncId = const Value.absent(),
                required int bikeId,
                required String name,
                Value<String> category = const Value.absent(),
                Value<String> description = const Value.absent(),
                required DateTime installedAt,
                Value<DateTime?> retiredAt = const Value.absent(),
                Value<double> initialDistanceMeters = const Value.absent(),
                Value<double?> serviceIntervalMeters = const Value.absent(),
                Value<String> notes = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => ComponentsCompanion.insert(
                id: id,
                syncId: syncId,
                bikeId: bikeId,
                name: name,
                category: category,
                description: description,
                installedAt: installedAt,
                retiredAt: retiredAt,
                initialDistanceMeters: initialDistanceMeters,
                serviceIntervalMeters: serviceIntervalMeters,
                notes: notes,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ComponentsTable, BikeComponent>(table),
                  $$ComponentsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({bikeId = false, serviceEventsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (serviceEventsRefs) db.serviceEvents,
              ],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (bikeId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.bikeId,
                        referencedTable: $$ComponentsTableReferences
                            ._bikeIdTable(db),
                        referencedColumn: $$ComponentsTableReferences
                            ._bikeIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [
                  if (serviceEventsRefs)
                    await $_getPrefetchedDataByColumns<
                      BikeComponent,
                      $ComponentsTable,
                      ServiceEvent,
                      $ServiceEventsTable
                    >(
                      currentTable: table,
                      referencedTable: $$ComponentsTableReferences
                          ._serviceEventsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$ComponentsTableReferences(
                            db,
                            table,
                            p0,
                          ).serviceEventsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'component_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$ComponentsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ComponentsTable,
      BikeComponent,
      $$ComponentsTableFilterComposer,
      $$ComponentsTableOrderingComposer,
      $$ComponentsTableAnnotationComposer,
      $$ComponentsTableCreateCompanionBuilder,
      $$ComponentsTableUpdateCompanionBuilder,
      (BikeComponent, $$ComponentsTableReferences),
      BikeComponent,
      PrefetchHooks Function({bool bikeId, bool serviceEventsRefs})
    >;
typedef $$ServiceEventsTableCreateCompanionBuilder =
    ServiceEventsCompanion Function({
      Value<int> id,
      Value<String> syncId,
      required int componentId,
      required DateTime servicedAt,
      Value<String> description,
      Value<bool> resetsServiceCounter,
      Value<DateTime> updatedAt,
    });
typedef $$ServiceEventsTableUpdateCompanionBuilder =
    ServiceEventsCompanion Function({
      Value<int> id,
      Value<String> syncId,
      Value<int> componentId,
      Value<DateTime> servicedAt,
      Value<String> description,
      Value<bool> resetsServiceCounter,
      Value<DateTime> updatedAt,
    });

final class $$ServiceEventsTableReferences
    extends BaseReferences<_$AppDatabase, $ServiceEventsTable, ServiceEvent> {
  $$ServiceEventsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $ComponentsTable _componentIdTable(_$AppDatabase db) =>
      db.components.createAlias('service_events__component_id__components__id');

  $$ComponentsTableProcessedTableManager get componentId {
    final $_column = $_itemColumn<int>('component_id')!;

    final manager = $$ComponentsTableTableManager(
      $_db,
      $_db.components,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_componentIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ServiceEventsTableFilterComposer
    extends Composer<_$AppDatabase, $ServiceEventsTable> {
  $$ServiceEventsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncId => $composableBuilder(
    column: $table.syncId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get servicedAt => $composableBuilder(
    column: $table.servicedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get resetsServiceCounter => $composableBuilder(
    column: $table.resetsServiceCounter,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$ComponentsTableFilterComposer get componentId {
    final $$ComponentsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.componentId,
      referencedTable: $db.components,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ComponentsTableFilterComposer(
            $db: $db,
            $table: $db.components,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ServiceEventsTableOrderingComposer
    extends Composer<_$AppDatabase, $ServiceEventsTable> {
  $$ServiceEventsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncId => $composableBuilder(
    column: $table.syncId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get servicedAt => $composableBuilder(
    column: $table.servicedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get resetsServiceCounter => $composableBuilder(
    column: $table.resetsServiceCounter,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$ComponentsTableOrderingComposer get componentId {
    final $$ComponentsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.componentId,
      referencedTable: $db.components,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ComponentsTableOrderingComposer(
            $db: $db,
            $table: $db.components,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ServiceEventsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ServiceEventsTable> {
  $$ServiceEventsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get syncId =>
      $composableBuilder(column: $table.syncId, builder: (column) => column);

  GeneratedColumn<DateTime> get servicedAt => $composableBuilder(
    column: $table.servicedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get resetsServiceCounter => $composableBuilder(
    column: $table.resetsServiceCounter,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$ComponentsTableAnnotationComposer get componentId {
    final $$ComponentsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.componentId,
      referencedTable: $db.components,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ComponentsTableAnnotationComposer(
            $db: $db,
            $table: $db.components,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ServiceEventsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ServiceEventsTable,
          ServiceEvent,
          $$ServiceEventsTableFilterComposer,
          $$ServiceEventsTableOrderingComposer,
          $$ServiceEventsTableAnnotationComposer,
          $$ServiceEventsTableCreateCompanionBuilder,
          $$ServiceEventsTableUpdateCompanionBuilder,
          (ServiceEvent, $$ServiceEventsTableReferences),
          ServiceEvent,
          PrefetchHooks Function({bool componentId})
        > {
  $$ServiceEventsTableTableManager(_$AppDatabase db, $ServiceEventsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ServiceEventsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ServiceEventsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ServiceEventsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> syncId = const Value.absent(),
                Value<int> componentId = const Value.absent(),
                Value<DateTime> servicedAt = const Value.absent(),
                Value<String> description = const Value.absent(),
                Value<bool> resetsServiceCounter = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => ServiceEventsCompanion(
                id: id,
                syncId: syncId,
                componentId: componentId,
                servicedAt: servicedAt,
                description: description,
                resetsServiceCounter: resetsServiceCounter,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> syncId = const Value.absent(),
                required int componentId,
                required DateTime servicedAt,
                Value<String> description = const Value.absent(),
                Value<bool> resetsServiceCounter = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => ServiceEventsCompanion.insert(
                id: id,
                syncId: syncId,
                componentId: componentId,
                servicedAt: servicedAt,
                description: description,
                resetsServiceCounter: resetsServiceCounter,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ServiceEventsTable, ServiceEvent>(table),
                  $$ServiceEventsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({componentId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (componentId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.componentId,
                        referencedTable: $$ServiceEventsTableReferences
                            ._componentIdTable(db),
                        referencedColumn: $$ServiceEventsTableReferences
                            ._componentIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$ServiceEventsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ServiceEventsTable,
      ServiceEvent,
      $$ServiceEventsTableFilterComposer,
      $$ServiceEventsTableOrderingComposer,
      $$ServiceEventsTableAnnotationComposer,
      $$ServiceEventsTableCreateCompanionBuilder,
      $$ServiceEventsTableUpdateCompanionBuilder,
      (ServiceEvent, $$ServiceEventsTableReferences),
      ServiceEvent,
      PrefetchHooks Function({bool componentId})
    >;
typedef $$RidesTableCreateCompanionBuilder = RidesCompanion Function({
  Value<int> id,
  Value<String> syncId,
  required int bikeId,
  Value<String?> stravaActivityId,
  Value<String> name,
  Value<String> activityType,
  required DateTime rideDate,
  required double distanceMeters,
  Value<int?> movingTimeSeconds,
  Value<double?> elevationGainMeters,
  Value<String> source,
  Value<String> notes,
  Value<DateTime> updatedAt,
});
typedef $$RidesTableUpdateCompanionBuilder = RidesCompanion Function({
  Value<int> id,
  Value<String> syncId,
  Value<int> bikeId,
  Value<String?> stravaActivityId,
  Value<String> name,
  Value<String> activityType,
  Value<DateTime> rideDate,
  Value<double> distanceMeters,
  Value<int?> movingTimeSeconds,
  Value<double?> elevationGainMeters,
  Value<String> source,
  Value<String> notes,
  Value<DateTime> updatedAt,
});

final class $$RidesTableReferences
    extends BaseReferences<_$AppDatabase, $RidesTable, Ride> {
  $$RidesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $BikesTable _bikeIdTable(_$AppDatabase db) =>
      db.bikes.createAlias('rides__bike_id__bikes__id');

  $$BikesTableProcessedTableManager get bikeId {
    final $_column = $_itemColumn<int>('bike_id')!;

    final manager = $$BikesTableTableManager(
      $_db,
      $_db.bikes,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_bikeIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$RidesTableFilterComposer extends Composer<_$AppDatabase, $RidesTable> {
  $$RidesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncId => $composableBuilder(
    column: $table.syncId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get stravaActivityId => $composableBuilder(
    column: $table.stravaActivityId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get activityType => $composableBuilder(
    column: $table.activityType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get rideDate => $composableBuilder(
    column: $table.rideDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get distanceMeters => $composableBuilder(
    column: $table.distanceMeters,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get movingTimeSeconds => $composableBuilder(
    column: $table.movingTimeSeconds,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get elevationGainMeters => $composableBuilder(
    column: $table.elevationGainMeters,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$BikesTableFilterComposer get bikeId {
    final $$BikesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bikeId,
      referencedTable: $db.bikes,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BikesTableFilterComposer(
            $db: $db,
            $table: $db.bikes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RidesTableOrderingComposer
    extends Composer<_$AppDatabase, $RidesTable> {
  $$RidesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncId => $composableBuilder(
    column: $table.syncId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get stravaActivityId => $composableBuilder(
    column: $table.stravaActivityId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get activityType => $composableBuilder(
    column: $table.activityType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get rideDate => $composableBuilder(
    column: $table.rideDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get distanceMeters => $composableBuilder(
    column: $table.distanceMeters,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get movingTimeSeconds => $composableBuilder(
    column: $table.movingTimeSeconds,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get elevationGainMeters => $composableBuilder(
    column: $table.elevationGainMeters,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$BikesTableOrderingComposer get bikeId {
    final $$BikesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bikeId,
      referencedTable: $db.bikes,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BikesTableOrderingComposer(
            $db: $db,
            $table: $db.bikes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RidesTableAnnotationComposer
    extends Composer<_$AppDatabase, $RidesTable> {
  $$RidesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get syncId =>
      $composableBuilder(column: $table.syncId, builder: (column) => column);

  GeneratedColumn<String> get stravaActivityId => $composableBuilder(
    column: $table.stravaActivityId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get activityType => $composableBuilder(
    column: $table.activityType,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get rideDate =>
      $composableBuilder(column: $table.rideDate, builder: (column) => column);

  GeneratedColumn<double> get distanceMeters => $composableBuilder(
    column: $table.distanceMeters,
    builder: (column) => column,
  );

  GeneratedColumn<int> get movingTimeSeconds => $composableBuilder(
    column: $table.movingTimeSeconds,
    builder: (column) => column,
  );

  GeneratedColumn<double> get elevationGainMeters => $composableBuilder(
    column: $table.elevationGainMeters,
    builder: (column) => column,
  );

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$BikesTableAnnotationComposer get bikeId {
    final $$BikesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bikeId,
      referencedTable: $db.bikes,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BikesTableAnnotationComposer(
            $db: $db,
            $table: $db.bikes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RidesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $RidesTable,
          Ride,
          $$RidesTableFilterComposer,
          $$RidesTableOrderingComposer,
          $$RidesTableAnnotationComposer,
          $$RidesTableCreateCompanionBuilder,
          $$RidesTableUpdateCompanionBuilder,
          (Ride, $$RidesTableReferences),
          Ride,
          PrefetchHooks Function({bool bikeId})
        > {
  $$RidesTableTableManager(_$AppDatabase db, $RidesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RidesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RidesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RidesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> syncId = const Value.absent(),
                Value<int> bikeId = const Value.absent(),
                Value<String?> stravaActivityId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> activityType = const Value.absent(),
                Value<DateTime> rideDate = const Value.absent(),
                Value<double> distanceMeters = const Value.absent(),
                Value<int?> movingTimeSeconds = const Value.absent(),
                Value<double?> elevationGainMeters = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<String> notes = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => RidesCompanion(
                id: id,
                syncId: syncId,
                bikeId: bikeId,
                stravaActivityId: stravaActivityId,
                name: name,
                activityType: activityType,
                rideDate: rideDate,
                distanceMeters: distanceMeters,
                movingTimeSeconds: movingTimeSeconds,
                elevationGainMeters: elevationGainMeters,
                source: source,
                notes: notes,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> syncId = const Value.absent(),
                required int bikeId,
                Value<String?> stravaActivityId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> activityType = const Value.absent(),
                required DateTime rideDate,
                required double distanceMeters,
                Value<int?> movingTimeSeconds = const Value.absent(),
                Value<double?> elevationGainMeters = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<String> notes = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => RidesCompanion.insert(
                id: id,
                syncId: syncId,
                bikeId: bikeId,
                stravaActivityId: stravaActivityId,
                name: name,
                activityType: activityType,
                rideDate: rideDate,
                distanceMeters: distanceMeters,
                movingTimeSeconds: movingTimeSeconds,
                elevationGainMeters: elevationGainMeters,
                source: source,
                notes: notes,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$RidesTable, Ride>(table),
                  $$RidesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({bikeId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (bikeId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.bikeId,
                        referencedTable: $$RidesTableReferences._bikeIdTable(
                          db,
                        ),
                        referencedColumn: $$RidesTableReferences
                            ._bikeIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$RidesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $RidesTable,
      Ride,
      $$RidesTableFilterComposer,
      $$RidesTableOrderingComposer,
      $$RidesTableAnnotationComposer,
      $$RidesTableCreateCompanionBuilder,
      $$RidesTableUpdateCompanionBuilder,
      (Ride, $$RidesTableReferences),
      Ride,
      PrefetchHooks Function({bool bikeId})
    >;
typedef $$SyncTombstonesTableCreateCompanionBuilder =
    SyncTombstonesCompanion Function({
      required String syncId,
      required String entityType,
      required DateTime deletedAt,
      Value<int> rowid,
    });
typedef $$SyncTombstonesTableUpdateCompanionBuilder =
    SyncTombstonesCompanion Function({
      Value<String> syncId,
      Value<String> entityType,
      Value<DateTime> deletedAt,
      Value<int> rowid,
    });

class $$SyncTombstonesTableFilterComposer
    extends Composer<_$AppDatabase, $SyncTombstonesTable> {
  $$SyncTombstonesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get syncId => $composableBuilder(
    column: $table.syncId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entityType => $composableBuilder(
    column: $table.entityType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SyncTombstonesTableOrderingComposer
    extends Composer<_$AppDatabase, $SyncTombstonesTable> {
  $$SyncTombstonesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get syncId => $composableBuilder(
    column: $table.syncId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entityType => $composableBuilder(
    column: $table.entityType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SyncTombstonesTableAnnotationComposer
    extends Composer<_$AppDatabase, $SyncTombstonesTable> {
  $$SyncTombstonesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get syncId =>
      $composableBuilder(column: $table.syncId, builder: (column) => column);

  GeneratedColumn<String> get entityType => $composableBuilder(
    column: $table.entityType,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);
}

class $$SyncTombstonesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SyncTombstonesTable,
          SyncTombstone,
          $$SyncTombstonesTableFilterComposer,
          $$SyncTombstonesTableOrderingComposer,
          $$SyncTombstonesTableAnnotationComposer,
          $$SyncTombstonesTableCreateCompanionBuilder,
          $$SyncTombstonesTableUpdateCompanionBuilder,
          (
            SyncTombstone,
            BaseReferences<_$AppDatabase, $SyncTombstonesTable, SyncTombstone>,
          ),
          SyncTombstone,
          PrefetchHooks Function()
        > {
  $$SyncTombstonesTableTableManager(
    _$AppDatabase db,
    $SyncTombstonesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncTombstonesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncTombstonesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncTombstonesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> syncId = const Value.absent(),
                Value<String> entityType = const Value.absent(),
                Value<DateTime> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncTombstonesCompanion(
                syncId: syncId,
                entityType: entityType,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String syncId,
                required String entityType,
                required DateTime deletedAt,
                Value<int> rowid = const Value.absent(),
              }) => SyncTombstonesCompanion.insert(
                syncId: syncId,
                entityType: entityType,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SyncTombstonesTable, SyncTombstone>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $SyncTombstonesTable,
                    SyncTombstone
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SyncTombstonesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SyncTombstonesTable,
      SyncTombstone,
      $$SyncTombstonesTableFilterComposer,
      $$SyncTombstonesTableOrderingComposer,
      $$SyncTombstonesTableAnnotationComposer,
      $$SyncTombstonesTableCreateCompanionBuilder,
      $$SyncTombstonesTableUpdateCompanionBuilder,
      (
        SyncTombstone,
        BaseReferences<_$AppDatabase, $SyncTombstonesTable, SyncTombstone>,
      ),
      SyncTombstone,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$BikesTableTableManager get bikes =>
      $$BikesTableTableManager(_db, _db.bikes);
  $$ComponentsTableTableManager get components =>
      $$ComponentsTableTableManager(_db, _db.components);
  $$ServiceEventsTableTableManager get serviceEvents =>
      $$ServiceEventsTableTableManager(_db, _db.serviceEvents);
  $$RidesTableTableManager get rides =>
      $$RidesTableTableManager(_db, _db.rides);
  $$SyncTombstonesTableTableManager get syncTombstones =>
      $$SyncTombstonesTableTableManager(_db, _db.syncTombstones);
}
