// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'local_database.dart';

// ignore_for_file: type=lint
class $DepositoryFoodsTable extends DepositoryFoods
    with TableInfo<$DepositoryFoodsTable, DepositoryFood> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DepositoryFoodsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _uuidMeta = const VerificationMeta('uuid');
  @override
  late final GeneratedColumn<String> uuid = GeneratedColumn<String>(
    'uuid',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    clientDefault: () => const Uuid().v4(),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 255,
    ),
    type: DriftSqlType.string,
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
  static const VerificationMeta _caloriesMeta = const VerificationMeta(
    'calories',
  );
  @override
  late final GeneratedColumn<double> calories = GeneratedColumn<double>(
    'calories',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0.0),
  );
  static const VerificationMeta _measurementValueMeta = const VerificationMeta(
    'measurementValue',
  );
  @override
  late final GeneratedColumn<double> measurementValue = GeneratedColumn<double>(
    'measurement_value',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0.0),
  );
  static const VerificationMeta _measurementTypeMeta = const VerificationMeta(
    'measurementType',
  );
  @override
  late final GeneratedColumn<String> measurementType = GeneratedColumn<String>(
    'measurement_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('g'),
  );
  static const VerificationMeta _priceMeta = const VerificationMeta('price');
  @override
  late final GeneratedColumn<double> price = GeneratedColumn<double>(
    'price',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0.0),
  );
  static const VerificationMeta _currencyMeta = const VerificationMeta(
    'currency',
  );
  @override
  late final GeneratedColumn<String> currency = GeneratedColumn<String>(
    'currency',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('₹'),
  );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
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
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isHardDeletedMeta = const VerificationMeta(
    'isHardDeleted',
  );
  @override
  late final GeneratedColumn<bool> isHardDeleted = GeneratedColumn<bool>(
    'is_hard_deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_hard_deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _cloudSyncStatusMeta = const VerificationMeta(
    'cloudSyncStatus',
  );
  @override
  late final GeneratedColumn<int> cloudSyncStatus = GeneratedColumn<int>(
    'cloud_sync_status',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    uuid,
    name,
    description,
    calories,
    measurementValue,
    measurementType,
    price,
    currency,
    version,
    createdAt,
    updatedAt,
    deletedAt,
    isHardDeleted,
    cloudSyncStatus,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'depository_foods';
  @override
  VerificationContext validateIntegrity(
    Insertable<DepositoryFood> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('uuid')) {
      context.handle(
        _uuidMeta,
        uuid.isAcceptableOrUnknown(data['uuid']!, _uuidMeta),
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
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    if (data.containsKey('calories')) {
      context.handle(
        _caloriesMeta,
        calories.isAcceptableOrUnknown(data['calories']!, _caloriesMeta),
      );
    }
    if (data.containsKey('measurement_value')) {
      context.handle(
        _measurementValueMeta,
        measurementValue.isAcceptableOrUnknown(
          data['measurement_value']!,
          _measurementValueMeta,
        ),
      );
    }
    if (data.containsKey('measurement_type')) {
      context.handle(
        _measurementTypeMeta,
        measurementType.isAcceptableOrUnknown(
          data['measurement_type']!,
          _measurementTypeMeta,
        ),
      );
    }
    if (data.containsKey('price')) {
      context.handle(
        _priceMeta,
        price.isAcceptableOrUnknown(data['price']!, _priceMeta),
      );
    }
    if (data.containsKey('currency')) {
      context.handle(
        _currencyMeta,
        currency.isAcceptableOrUnknown(data['currency']!, _currencyMeta),
      );
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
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
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    if (data.containsKey('is_hard_deleted')) {
      context.handle(
        _isHardDeletedMeta,
        isHardDeleted.isAcceptableOrUnknown(
          data['is_hard_deleted']!,
          _isHardDeletedMeta,
        ),
      );
    }
    if (data.containsKey('cloud_sync_status')) {
      context.handle(
        _cloudSyncStatusMeta,
        cloudSyncStatus.isAcceptableOrUnknown(
          data['cloud_sync_status']!,
          _cloudSyncStatusMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {uuid};
  @override
  DepositoryFood map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DepositoryFood(
      uuid: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}uuid'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      )!,
      calories: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}calories'],
      )!,
      measurementValue: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}measurement_value'],
      )!,
      measurementType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}measurement_type'],
      )!,
      price: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}price'],
      )!,
      currency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
      isHardDeleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_hard_deleted'],
      )!,
      cloudSyncStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}cloud_sync_status'],
      )!,
    );
  }

  @override
  $DepositoryFoodsTable createAlias(String alias) {
    return $DepositoryFoodsTable(attachedDatabase, alias);
  }
}

class DepositoryFood extends DataClass implements Insertable<DepositoryFood> {
  final String uuid;
  final String name;
  final String description;
  final double calories;
  final double measurementValue;
  final String measurementType;
  final double price;
  final String currency;
  final int version;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final bool isHardDeleted;
  final int cloudSyncStatus;
  const DepositoryFood({
    required this.uuid,
    required this.name,
    required this.description,
    required this.calories,
    required this.measurementValue,
    required this.measurementType,
    required this.price,
    required this.currency,
    required this.version,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    required this.isHardDeleted,
    required this.cloudSyncStatus,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['uuid'] = Variable<String>(uuid);
    map['name'] = Variable<String>(name);
    map['description'] = Variable<String>(description);
    map['calories'] = Variable<double>(calories);
    map['measurement_value'] = Variable<double>(measurementValue);
    map['measurement_type'] = Variable<String>(measurementType);
    map['price'] = Variable<double>(price);
    map['currency'] = Variable<String>(currency);
    map['version'] = Variable<int>(version);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    map['is_hard_deleted'] = Variable<bool>(isHardDeleted);
    map['cloud_sync_status'] = Variable<int>(cloudSyncStatus);
    return map;
  }

  DepositoryFoodsCompanion toCompanion(bool nullToAbsent) {
    return DepositoryFoodsCompanion(
      uuid: Value(uuid),
      name: Value(name),
      description: Value(description),
      calories: Value(calories),
      measurementValue: Value(measurementValue),
      measurementType: Value(measurementType),
      price: Value(price),
      currency: Value(currency),
      version: Value(version),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      isHardDeleted: Value(isHardDeleted),
      cloudSyncStatus: Value(cloudSyncStatus),
    );
  }

  factory DepositoryFood.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DepositoryFood(
      uuid: serializer.fromJson<String>(json['uuid']),
      name: serializer.fromJson<String>(json['name']),
      description: serializer.fromJson<String>(json['description']),
      calories: serializer.fromJson<double>(json['calories']),
      measurementValue: serializer.fromJson<double>(json['measurementValue']),
      measurementType: serializer.fromJson<String>(json['measurementType']),
      price: serializer.fromJson<double>(json['price']),
      currency: serializer.fromJson<String>(json['currency']),
      version: serializer.fromJson<int>(json['version']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      isHardDeleted: serializer.fromJson<bool>(json['isHardDeleted']),
      cloudSyncStatus: serializer.fromJson<int>(json['cloudSyncStatus']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'uuid': serializer.toJson<String>(uuid),
      'name': serializer.toJson<String>(name),
      'description': serializer.toJson<String>(description),
      'calories': serializer.toJson<double>(calories),
      'measurementValue': serializer.toJson<double>(measurementValue),
      'measurementType': serializer.toJson<String>(measurementType),
      'price': serializer.toJson<double>(price),
      'currency': serializer.toJson<String>(currency),
      'version': serializer.toJson<int>(version),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'isHardDeleted': serializer.toJson<bool>(isHardDeleted),
      'cloudSyncStatus': serializer.toJson<int>(cloudSyncStatus),
    };
  }

  DepositoryFood copyWith({
    String? uuid,
    String? name,
    String? description,
    double? calories,
    double? measurementValue,
    String? measurementType,
    double? price,
    String? currency,
    int? version,
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
    bool? isHardDeleted,
    int? cloudSyncStatus,
  }) => DepositoryFood(
    uuid: uuid ?? this.uuid,
    name: name ?? this.name,
    description: description ?? this.description,
    calories: calories ?? this.calories,
    measurementValue: measurementValue ?? this.measurementValue,
    measurementType: measurementType ?? this.measurementType,
    price: price ?? this.price,
    currency: currency ?? this.currency,
    version: version ?? this.version,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    isHardDeleted: isHardDeleted ?? this.isHardDeleted,
    cloudSyncStatus: cloudSyncStatus ?? this.cloudSyncStatus,
  );
  DepositoryFood copyWithCompanion(DepositoryFoodsCompanion data) {
    return DepositoryFood(
      uuid: data.uuid.present ? data.uuid.value : this.uuid,
      name: data.name.present ? data.name.value : this.name,
      description: data.description.present
          ? data.description.value
          : this.description,
      calories: data.calories.present ? data.calories.value : this.calories,
      measurementValue: data.measurementValue.present
          ? data.measurementValue.value
          : this.measurementValue,
      measurementType: data.measurementType.present
          ? data.measurementType.value
          : this.measurementType,
      price: data.price.present ? data.price.value : this.price,
      currency: data.currency.present ? data.currency.value : this.currency,
      version: data.version.present ? data.version.value : this.version,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      isHardDeleted: data.isHardDeleted.present
          ? data.isHardDeleted.value
          : this.isHardDeleted,
      cloudSyncStatus: data.cloudSyncStatus.present
          ? data.cloudSyncStatus.value
          : this.cloudSyncStatus,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DepositoryFood(')
          ..write('uuid: $uuid, ')
          ..write('name: $name, ')
          ..write('description: $description, ')
          ..write('calories: $calories, ')
          ..write('measurementValue: $measurementValue, ')
          ..write('measurementType: $measurementType, ')
          ..write('price: $price, ')
          ..write('currency: $currency, ')
          ..write('version: $version, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('isHardDeleted: $isHardDeleted, ')
          ..write('cloudSyncStatus: $cloudSyncStatus')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    uuid,
    name,
    description,
    calories,
    measurementValue,
    measurementType,
    price,
    currency,
    version,
    createdAt,
    updatedAt,
    deletedAt,
    isHardDeleted,
    cloudSyncStatus,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DepositoryFood &&
          other.uuid == this.uuid &&
          other.name == this.name &&
          other.description == this.description &&
          other.calories == this.calories &&
          other.measurementValue == this.measurementValue &&
          other.measurementType == this.measurementType &&
          other.price == this.price &&
          other.currency == this.currency &&
          other.version == this.version &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.isHardDeleted == this.isHardDeleted &&
          other.cloudSyncStatus == this.cloudSyncStatus);
}

class DepositoryFoodsCompanion extends UpdateCompanion<DepositoryFood> {
  final Value<String> uuid;
  final Value<String> name;
  final Value<String> description;
  final Value<double> calories;
  final Value<double> measurementValue;
  final Value<String> measurementType;
  final Value<double> price;
  final Value<String> currency;
  final Value<int> version;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<bool> isHardDeleted;
  final Value<int> cloudSyncStatus;
  final Value<int> rowid;
  const DepositoryFoodsCompanion({
    this.uuid = const Value.absent(),
    this.name = const Value.absent(),
    this.description = const Value.absent(),
    this.calories = const Value.absent(),
    this.measurementValue = const Value.absent(),
    this.measurementType = const Value.absent(),
    this.price = const Value.absent(),
    this.currency = const Value.absent(),
    this.version = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.isHardDeleted = const Value.absent(),
    this.cloudSyncStatus = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DepositoryFoodsCompanion.insert({
    this.uuid = const Value.absent(),
    required String name,
    this.description = const Value.absent(),
    this.calories = const Value.absent(),
    this.measurementValue = const Value.absent(),
    this.measurementType = const Value.absent(),
    this.price = const Value.absent(),
    this.currency = const Value.absent(),
    this.version = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.isHardDeleted = const Value.absent(),
    this.cloudSyncStatus = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : name = Value(name);
  static Insertable<DepositoryFood> custom({
    Expression<String>? uuid,
    Expression<String>? name,
    Expression<String>? description,
    Expression<double>? calories,
    Expression<double>? measurementValue,
    Expression<String>? measurementType,
    Expression<double>? price,
    Expression<String>? currency,
    Expression<int>? version,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? deletedAt,
    Expression<bool>? isHardDeleted,
    Expression<int>? cloudSyncStatus,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (uuid != null) 'uuid': uuid,
      if (name != null) 'name': name,
      if (description != null) 'description': description,
      if (calories != null) 'calories': calories,
      if (measurementValue != null) 'measurement_value': measurementValue,
      if (measurementType != null) 'measurement_type': measurementType,
      if (price != null) 'price': price,
      if (currency != null) 'currency': currency,
      if (version != null) 'version': version,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (isHardDeleted != null) 'is_hard_deleted': isHardDeleted,
      if (cloudSyncStatus != null) 'cloud_sync_status': cloudSyncStatus,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DepositoryFoodsCompanion copyWith({
    Value<String>? uuid,
    Value<String>? name,
    Value<String>? description,
    Value<double>? calories,
    Value<double>? measurementValue,
    Value<String>? measurementType,
    Value<double>? price,
    Value<String>? currency,
    Value<int>? version,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<bool>? isHardDeleted,
    Value<int>? cloudSyncStatus,
    Value<int>? rowid,
  }) {
    return DepositoryFoodsCompanion(
      uuid: uuid ?? this.uuid,
      name: name ?? this.name,
      description: description ?? this.description,
      calories: calories ?? this.calories,
      measurementValue: measurementValue ?? this.measurementValue,
      measurementType: measurementType ?? this.measurementType,
      price: price ?? this.price,
      currency: currency ?? this.currency,
      version: version ?? this.version,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      isHardDeleted: isHardDeleted ?? this.isHardDeleted,
      cloudSyncStatus: cloudSyncStatus ?? this.cloudSyncStatus,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (uuid.present) {
      map['uuid'] = Variable<String>(uuid.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (calories.present) {
      map['calories'] = Variable<double>(calories.value);
    }
    if (measurementValue.present) {
      map['measurement_value'] = Variable<double>(measurementValue.value);
    }
    if (measurementType.present) {
      map['measurement_type'] = Variable<String>(measurementType.value);
    }
    if (price.present) {
      map['price'] = Variable<double>(price.value);
    }
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (isHardDeleted.present) {
      map['is_hard_deleted'] = Variable<bool>(isHardDeleted.value);
    }
    if (cloudSyncStatus.present) {
      map['cloud_sync_status'] = Variable<int>(cloudSyncStatus.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DepositoryFoodsCompanion(')
          ..write('uuid: $uuid, ')
          ..write('name: $name, ')
          ..write('description: $description, ')
          ..write('calories: $calories, ')
          ..write('measurementValue: $measurementValue, ')
          ..write('measurementType: $measurementType, ')
          ..write('price: $price, ')
          ..write('currency: $currency, ')
          ..write('version: $version, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('isHardDeleted: $isHardDeleted, ')
          ..write('cloudSyncStatus: $cloudSyncStatus, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ConsumedFoodHistoryTable extends ConsumedFoodHistory
    with TableInfo<$ConsumedFoodHistoryTable, ConsumedFoodHistoryEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ConsumedFoodHistoryTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _uuidMeta = const VerificationMeta('uuid');
  @override
  late final GeneratedColumn<String> uuid = GeneratedColumn<String>(
    'uuid',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    clientDefault: () => const Uuid().v4(),
  );
  static const VerificationMeta _depositoryFoodIdMeta = const VerificationMeta(
    'depositoryFoodId',
  );
  @override
  late final GeneratedColumn<String> depositoryFoodId = GeneratedColumn<String>(
    'depository_food_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 255,
    ),
    type: DriftSqlType.string,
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
  static const VerificationMeta _caloriesMeta = const VerificationMeta(
    'calories',
  );
  @override
  late final GeneratedColumn<double> calories = GeneratedColumn<double>(
    'calories',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0.0),
  );
  static const VerificationMeta _measurementValueMeta = const VerificationMeta(
    'measurementValue',
  );
  @override
  late final GeneratedColumn<double> measurementValue = GeneratedColumn<double>(
    'measurement_value',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0.0),
  );
  static const VerificationMeta _measurementTypeMeta = const VerificationMeta(
    'measurementType',
  );
  @override
  late final GeneratedColumn<String> measurementType = GeneratedColumn<String>(
    'measurement_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('g'),
  );
  static const VerificationMeta _priceMeta = const VerificationMeta('price');
  @override
  late final GeneratedColumn<double> price = GeneratedColumn<double>(
    'price',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0.0),
  );
  static const VerificationMeta _currencyMeta = const VerificationMeta(
    'currency',
  );
  @override
  late final GeneratedColumn<String> currency = GeneratedColumn<String>(
    'currency',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('₹'),
  );
  static const VerificationMeta _quantityMeta = const VerificationMeta(
    'quantity',
  );
  @override
  late final GeneratedColumn<double> quantity = GeneratedColumn<double>(
    'quantity',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(1.0),
  );
  static const VerificationMeta _consumedAtMeta = const VerificationMeta(
    'consumedAt',
  );
  @override
  late final GeneratedColumn<DateTime> consumedAt = GeneratedColumn<DateTime>(
    'consumed_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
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
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isHardDeletedMeta = const VerificationMeta(
    'isHardDeleted',
  );
  @override
  late final GeneratedColumn<bool> isHardDeleted = GeneratedColumn<bool>(
    'is_hard_deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_hard_deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _cloudSyncStatusMeta = const VerificationMeta(
    'cloudSyncStatus',
  );
  @override
  late final GeneratedColumn<int> cloudSyncStatus = GeneratedColumn<int>(
    'cloud_sync_status',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    uuid,
    depositoryFoodId,
    name,
    description,
    calories,
    measurementValue,
    measurementType,
    price,
    currency,
    quantity,
    consumedAt,
    version,
    createdAt,
    updatedAt,
    deletedAt,
    isHardDeleted,
    cloudSyncStatus,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'consumed_food_history';
  @override
  VerificationContext validateIntegrity(
    Insertable<ConsumedFoodHistoryEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('uuid')) {
      context.handle(
        _uuidMeta,
        uuid.isAcceptableOrUnknown(data['uuid']!, _uuidMeta),
      );
    }
    if (data.containsKey('depository_food_id')) {
      context.handle(
        _depositoryFoodIdMeta,
        depositoryFoodId.isAcceptableOrUnknown(
          data['depository_food_id']!,
          _depositoryFoodIdMeta,
        ),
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
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    if (data.containsKey('calories')) {
      context.handle(
        _caloriesMeta,
        calories.isAcceptableOrUnknown(data['calories']!, _caloriesMeta),
      );
    }
    if (data.containsKey('measurement_value')) {
      context.handle(
        _measurementValueMeta,
        measurementValue.isAcceptableOrUnknown(
          data['measurement_value']!,
          _measurementValueMeta,
        ),
      );
    }
    if (data.containsKey('measurement_type')) {
      context.handle(
        _measurementTypeMeta,
        measurementType.isAcceptableOrUnknown(
          data['measurement_type']!,
          _measurementTypeMeta,
        ),
      );
    }
    if (data.containsKey('price')) {
      context.handle(
        _priceMeta,
        price.isAcceptableOrUnknown(data['price']!, _priceMeta),
      );
    }
    if (data.containsKey('currency')) {
      context.handle(
        _currencyMeta,
        currency.isAcceptableOrUnknown(data['currency']!, _currencyMeta),
      );
    }
    if (data.containsKey('quantity')) {
      context.handle(
        _quantityMeta,
        quantity.isAcceptableOrUnknown(data['quantity']!, _quantityMeta),
      );
    }
    if (data.containsKey('consumed_at')) {
      context.handle(
        _consumedAtMeta,
        consumedAt.isAcceptableOrUnknown(data['consumed_at']!, _consumedAtMeta),
      );
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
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
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    if (data.containsKey('is_hard_deleted')) {
      context.handle(
        _isHardDeletedMeta,
        isHardDeleted.isAcceptableOrUnknown(
          data['is_hard_deleted']!,
          _isHardDeletedMeta,
        ),
      );
    }
    if (data.containsKey('cloud_sync_status')) {
      context.handle(
        _cloudSyncStatusMeta,
        cloudSyncStatus.isAcceptableOrUnknown(
          data['cloud_sync_status']!,
          _cloudSyncStatusMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {uuid};
  @override
  ConsumedFoodHistoryEntry map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ConsumedFoodHistoryEntry(
      uuid: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}uuid'],
      )!,
      depositoryFoodId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}depository_food_id'],
      ),
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      )!,
      calories: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}calories'],
      )!,
      measurementValue: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}measurement_value'],
      )!,
      measurementType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}measurement_type'],
      )!,
      price: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}price'],
      )!,
      currency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency'],
      )!,
      quantity: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}quantity'],
      )!,
      consumedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}consumed_at'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
      isHardDeleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_hard_deleted'],
      )!,
      cloudSyncStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}cloud_sync_status'],
      )!,
    );
  }

  @override
  $ConsumedFoodHistoryTable createAlias(String alias) {
    return $ConsumedFoodHistoryTable(attachedDatabase, alias);
  }
}

class ConsumedFoodHistoryEntry extends DataClass
    implements Insertable<ConsumedFoodHistoryEntry> {
  final String uuid;
  final String? depositoryFoodId;
  final String name;
  final String description;
  final double calories;
  final double measurementValue;
  final String measurementType;
  final double price;
  final String currency;
  final double quantity;
  final DateTime consumedAt;
  final int version;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final bool isHardDeleted;
  final int cloudSyncStatus;
  const ConsumedFoodHistoryEntry({
    required this.uuid,
    this.depositoryFoodId,
    required this.name,
    required this.description,
    required this.calories,
    required this.measurementValue,
    required this.measurementType,
    required this.price,
    required this.currency,
    required this.quantity,
    required this.consumedAt,
    required this.version,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    required this.isHardDeleted,
    required this.cloudSyncStatus,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['uuid'] = Variable<String>(uuid);
    if (!nullToAbsent || depositoryFoodId != null) {
      map['depository_food_id'] = Variable<String>(depositoryFoodId);
    }
    map['name'] = Variable<String>(name);
    map['description'] = Variable<String>(description);
    map['calories'] = Variable<double>(calories);
    map['measurement_value'] = Variable<double>(measurementValue);
    map['measurement_type'] = Variable<String>(measurementType);
    map['price'] = Variable<double>(price);
    map['currency'] = Variable<String>(currency);
    map['quantity'] = Variable<double>(quantity);
    map['consumed_at'] = Variable<DateTime>(consumedAt);
    map['version'] = Variable<int>(version);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    map['is_hard_deleted'] = Variable<bool>(isHardDeleted);
    map['cloud_sync_status'] = Variable<int>(cloudSyncStatus);
    return map;
  }

  ConsumedFoodHistoryCompanion toCompanion(bool nullToAbsent) {
    return ConsumedFoodHistoryCompanion(
      uuid: Value(uuid),
      depositoryFoodId: depositoryFoodId == null && nullToAbsent
          ? const Value.absent()
          : Value(depositoryFoodId),
      name: Value(name),
      description: Value(description),
      calories: Value(calories),
      measurementValue: Value(measurementValue),
      measurementType: Value(measurementType),
      price: Value(price),
      currency: Value(currency),
      quantity: Value(quantity),
      consumedAt: Value(consumedAt),
      version: Value(version),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      isHardDeleted: Value(isHardDeleted),
      cloudSyncStatus: Value(cloudSyncStatus),
    );
  }

  factory ConsumedFoodHistoryEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ConsumedFoodHistoryEntry(
      uuid: serializer.fromJson<String>(json['uuid']),
      depositoryFoodId: serializer.fromJson<String?>(json['depositoryFoodId']),
      name: serializer.fromJson<String>(json['name']),
      description: serializer.fromJson<String>(json['description']),
      calories: serializer.fromJson<double>(json['calories']),
      measurementValue: serializer.fromJson<double>(json['measurementValue']),
      measurementType: serializer.fromJson<String>(json['measurementType']),
      price: serializer.fromJson<double>(json['price']),
      currency: serializer.fromJson<String>(json['currency']),
      quantity: serializer.fromJson<double>(json['quantity']),
      consumedAt: serializer.fromJson<DateTime>(json['consumedAt']),
      version: serializer.fromJson<int>(json['version']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      isHardDeleted: serializer.fromJson<bool>(json['isHardDeleted']),
      cloudSyncStatus: serializer.fromJson<int>(json['cloudSyncStatus']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'uuid': serializer.toJson<String>(uuid),
      'depositoryFoodId': serializer.toJson<String?>(depositoryFoodId),
      'name': serializer.toJson<String>(name),
      'description': serializer.toJson<String>(description),
      'calories': serializer.toJson<double>(calories),
      'measurementValue': serializer.toJson<double>(measurementValue),
      'measurementType': serializer.toJson<String>(measurementType),
      'price': serializer.toJson<double>(price),
      'currency': serializer.toJson<String>(currency),
      'quantity': serializer.toJson<double>(quantity),
      'consumedAt': serializer.toJson<DateTime>(consumedAt),
      'version': serializer.toJson<int>(version),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'isHardDeleted': serializer.toJson<bool>(isHardDeleted),
      'cloudSyncStatus': serializer.toJson<int>(cloudSyncStatus),
    };
  }

  ConsumedFoodHistoryEntry copyWith({
    String? uuid,
    Value<String?> depositoryFoodId = const Value.absent(),
    String? name,
    String? description,
    double? calories,
    double? measurementValue,
    String? measurementType,
    double? price,
    String? currency,
    double? quantity,
    DateTime? consumedAt,
    int? version,
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
    bool? isHardDeleted,
    int? cloudSyncStatus,
  }) => ConsumedFoodHistoryEntry(
    uuid: uuid ?? this.uuid,
    depositoryFoodId: depositoryFoodId.present
        ? depositoryFoodId.value
        : this.depositoryFoodId,
    name: name ?? this.name,
    description: description ?? this.description,
    calories: calories ?? this.calories,
    measurementValue: measurementValue ?? this.measurementValue,
    measurementType: measurementType ?? this.measurementType,
    price: price ?? this.price,
    currency: currency ?? this.currency,
    quantity: quantity ?? this.quantity,
    consumedAt: consumedAt ?? this.consumedAt,
    version: version ?? this.version,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    isHardDeleted: isHardDeleted ?? this.isHardDeleted,
    cloudSyncStatus: cloudSyncStatus ?? this.cloudSyncStatus,
  );
  ConsumedFoodHistoryEntry copyWithCompanion(
    ConsumedFoodHistoryCompanion data,
  ) {
    return ConsumedFoodHistoryEntry(
      uuid: data.uuid.present ? data.uuid.value : this.uuid,
      depositoryFoodId: data.depositoryFoodId.present
          ? data.depositoryFoodId.value
          : this.depositoryFoodId,
      name: data.name.present ? data.name.value : this.name,
      description: data.description.present
          ? data.description.value
          : this.description,
      calories: data.calories.present ? data.calories.value : this.calories,
      measurementValue: data.measurementValue.present
          ? data.measurementValue.value
          : this.measurementValue,
      measurementType: data.measurementType.present
          ? data.measurementType.value
          : this.measurementType,
      price: data.price.present ? data.price.value : this.price,
      currency: data.currency.present ? data.currency.value : this.currency,
      quantity: data.quantity.present ? data.quantity.value : this.quantity,
      consumedAt: data.consumedAt.present
          ? data.consumedAt.value
          : this.consumedAt,
      version: data.version.present ? data.version.value : this.version,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      isHardDeleted: data.isHardDeleted.present
          ? data.isHardDeleted.value
          : this.isHardDeleted,
      cloudSyncStatus: data.cloudSyncStatus.present
          ? data.cloudSyncStatus.value
          : this.cloudSyncStatus,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ConsumedFoodHistoryEntry(')
          ..write('uuid: $uuid, ')
          ..write('depositoryFoodId: $depositoryFoodId, ')
          ..write('name: $name, ')
          ..write('description: $description, ')
          ..write('calories: $calories, ')
          ..write('measurementValue: $measurementValue, ')
          ..write('measurementType: $measurementType, ')
          ..write('price: $price, ')
          ..write('currency: $currency, ')
          ..write('quantity: $quantity, ')
          ..write('consumedAt: $consumedAt, ')
          ..write('version: $version, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('isHardDeleted: $isHardDeleted, ')
          ..write('cloudSyncStatus: $cloudSyncStatus')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    uuid,
    depositoryFoodId,
    name,
    description,
    calories,
    measurementValue,
    measurementType,
    price,
    currency,
    quantity,
    consumedAt,
    version,
    createdAt,
    updatedAt,
    deletedAt,
    isHardDeleted,
    cloudSyncStatus,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ConsumedFoodHistoryEntry &&
          other.uuid == this.uuid &&
          other.depositoryFoodId == this.depositoryFoodId &&
          other.name == this.name &&
          other.description == this.description &&
          other.calories == this.calories &&
          other.measurementValue == this.measurementValue &&
          other.measurementType == this.measurementType &&
          other.price == this.price &&
          other.currency == this.currency &&
          other.quantity == this.quantity &&
          other.consumedAt == this.consumedAt &&
          other.version == this.version &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.isHardDeleted == this.isHardDeleted &&
          other.cloudSyncStatus == this.cloudSyncStatus);
}

class ConsumedFoodHistoryCompanion
    extends UpdateCompanion<ConsumedFoodHistoryEntry> {
  final Value<String> uuid;
  final Value<String?> depositoryFoodId;
  final Value<String> name;
  final Value<String> description;
  final Value<double> calories;
  final Value<double> measurementValue;
  final Value<String> measurementType;
  final Value<double> price;
  final Value<String> currency;
  final Value<double> quantity;
  final Value<DateTime> consumedAt;
  final Value<int> version;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<bool> isHardDeleted;
  final Value<int> cloudSyncStatus;
  final Value<int> rowid;
  const ConsumedFoodHistoryCompanion({
    this.uuid = const Value.absent(),
    this.depositoryFoodId = const Value.absent(),
    this.name = const Value.absent(),
    this.description = const Value.absent(),
    this.calories = const Value.absent(),
    this.measurementValue = const Value.absent(),
    this.measurementType = const Value.absent(),
    this.price = const Value.absent(),
    this.currency = const Value.absent(),
    this.quantity = const Value.absent(),
    this.consumedAt = const Value.absent(),
    this.version = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.isHardDeleted = const Value.absent(),
    this.cloudSyncStatus = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ConsumedFoodHistoryCompanion.insert({
    this.uuid = const Value.absent(),
    this.depositoryFoodId = const Value.absent(),
    required String name,
    this.description = const Value.absent(),
    this.calories = const Value.absent(),
    this.measurementValue = const Value.absent(),
    this.measurementType = const Value.absent(),
    this.price = const Value.absent(),
    this.currency = const Value.absent(),
    this.quantity = const Value.absent(),
    this.consumedAt = const Value.absent(),
    this.version = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.isHardDeleted = const Value.absent(),
    this.cloudSyncStatus = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : name = Value(name);
  static Insertable<ConsumedFoodHistoryEntry> custom({
    Expression<String>? uuid,
    Expression<String>? depositoryFoodId,
    Expression<String>? name,
    Expression<String>? description,
    Expression<double>? calories,
    Expression<double>? measurementValue,
    Expression<String>? measurementType,
    Expression<double>? price,
    Expression<String>? currency,
    Expression<double>? quantity,
    Expression<DateTime>? consumedAt,
    Expression<int>? version,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? deletedAt,
    Expression<bool>? isHardDeleted,
    Expression<int>? cloudSyncStatus,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (uuid != null) 'uuid': uuid,
      if (depositoryFoodId != null) 'depository_food_id': depositoryFoodId,
      if (name != null) 'name': name,
      if (description != null) 'description': description,
      if (calories != null) 'calories': calories,
      if (measurementValue != null) 'measurement_value': measurementValue,
      if (measurementType != null) 'measurement_type': measurementType,
      if (price != null) 'price': price,
      if (currency != null) 'currency': currency,
      if (quantity != null) 'quantity': quantity,
      if (consumedAt != null) 'consumed_at': consumedAt,
      if (version != null) 'version': version,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (isHardDeleted != null) 'is_hard_deleted': isHardDeleted,
      if (cloudSyncStatus != null) 'cloud_sync_status': cloudSyncStatus,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ConsumedFoodHistoryCompanion copyWith({
    Value<String>? uuid,
    Value<String?>? depositoryFoodId,
    Value<String>? name,
    Value<String>? description,
    Value<double>? calories,
    Value<double>? measurementValue,
    Value<String>? measurementType,
    Value<double>? price,
    Value<String>? currency,
    Value<double>? quantity,
    Value<DateTime>? consumedAt,
    Value<int>? version,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<bool>? isHardDeleted,
    Value<int>? cloudSyncStatus,
    Value<int>? rowid,
  }) {
    return ConsumedFoodHistoryCompanion(
      uuid: uuid ?? this.uuid,
      depositoryFoodId: depositoryFoodId ?? this.depositoryFoodId,
      name: name ?? this.name,
      description: description ?? this.description,
      calories: calories ?? this.calories,
      measurementValue: measurementValue ?? this.measurementValue,
      measurementType: measurementType ?? this.measurementType,
      price: price ?? this.price,
      currency: currency ?? this.currency,
      quantity: quantity ?? this.quantity,
      consumedAt: consumedAt ?? this.consumedAt,
      version: version ?? this.version,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      isHardDeleted: isHardDeleted ?? this.isHardDeleted,
      cloudSyncStatus: cloudSyncStatus ?? this.cloudSyncStatus,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (uuid.present) {
      map['uuid'] = Variable<String>(uuid.value);
    }
    if (depositoryFoodId.present) {
      map['depository_food_id'] = Variable<String>(depositoryFoodId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (calories.present) {
      map['calories'] = Variable<double>(calories.value);
    }
    if (measurementValue.present) {
      map['measurement_value'] = Variable<double>(measurementValue.value);
    }
    if (measurementType.present) {
      map['measurement_type'] = Variable<String>(measurementType.value);
    }
    if (price.present) {
      map['price'] = Variable<double>(price.value);
    }
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (quantity.present) {
      map['quantity'] = Variable<double>(quantity.value);
    }
    if (consumedAt.present) {
      map['consumed_at'] = Variable<DateTime>(consumedAt.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (isHardDeleted.present) {
      map['is_hard_deleted'] = Variable<bool>(isHardDeleted.value);
    }
    if (cloudSyncStatus.present) {
      map['cloud_sync_status'] = Variable<int>(cloudSyncStatus.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ConsumedFoodHistoryCompanion(')
          ..write('uuid: $uuid, ')
          ..write('depositoryFoodId: $depositoryFoodId, ')
          ..write('name: $name, ')
          ..write('description: $description, ')
          ..write('calories: $calories, ')
          ..write('measurementValue: $measurementValue, ')
          ..write('measurementType: $measurementType, ')
          ..write('price: $price, ')
          ..write('currency: $currency, ')
          ..write('quantity: $quantity, ')
          ..write('consumedAt: $consumedAt, ')
          ..write('version: $version, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('isHardDeleted: $isHardDeleted, ')
          ..write('cloudSyncStatus: $cloudSyncStatus, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CalorieGoalHistoryTable extends CalorieGoalHistory
    with TableInfo<$CalorieGoalHistoryTable, CalorieGoalHistoryEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CalorieGoalHistoryTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _effectiveDateMeta = const VerificationMeta(
    'effectiveDate',
  );
  @override
  late final GeneratedColumn<String> effectiveDate = GeneratedColumn<String>(
    'effective_date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _minimumGoalCaloriesMeta =
      const VerificationMeta('minimumGoalCalories');
  @override
  late final GeneratedColumn<double> minimumGoalCalories =
      GeneratedColumn<double>(
        'minimum_goal_calories',
        aliasedName,
        false,
        type: DriftSqlType.double,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _maximumGoalCaloriesMeta =
      const VerificationMeta('maximumGoalCalories');
  @override
  late final GeneratedColumn<double> maximumGoalCalories =
      GeneratedColumn<double>(
        'maximum_goal_calories',
        aliasedName,
        false,
        type: DriftSqlType.double,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _exceededCaloriesMeta = const VerificationMeta(
    'exceededCalories',
  );
  @override
  late final GeneratedColumn<double> exceededCalories = GeneratedColumn<double>(
    'exceeded_calories',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _maxCaloriesMeta = const VerificationMeta(
    'maxCalories',
  );
  @override
  late final GeneratedColumn<double> maxCalories = GeneratedColumn<double>(
    'max_calories',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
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
  static const VerificationMeta _cloudSyncStatusMeta = const VerificationMeta(
    'cloudSyncStatus',
  );
  @override
  late final GeneratedColumn<int> cloudSyncStatus = GeneratedColumn<int>(
    'cloud_sync_status',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    effectiveDate,
    minimumGoalCalories,
    maximumGoalCalories,
    exceededCalories,
    maxCalories,
    updatedAt,
    cloudSyncStatus,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'calorie_goal_history';
  @override
  VerificationContext validateIntegrity(
    Insertable<CalorieGoalHistoryEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('effective_date')) {
      context.handle(
        _effectiveDateMeta,
        effectiveDate.isAcceptableOrUnknown(
          data['effective_date']!,
          _effectiveDateMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_effectiveDateMeta);
    }
    if (data.containsKey('minimum_goal_calories')) {
      context.handle(
        _minimumGoalCaloriesMeta,
        minimumGoalCalories.isAcceptableOrUnknown(
          data['minimum_goal_calories']!,
          _minimumGoalCaloriesMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_minimumGoalCaloriesMeta);
    }
    if (data.containsKey('maximum_goal_calories')) {
      context.handle(
        _maximumGoalCaloriesMeta,
        maximumGoalCalories.isAcceptableOrUnknown(
          data['maximum_goal_calories']!,
          _maximumGoalCaloriesMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_maximumGoalCaloriesMeta);
    }
    if (data.containsKey('exceeded_calories')) {
      context.handle(
        _exceededCaloriesMeta,
        exceededCalories.isAcceptableOrUnknown(
          data['exceeded_calories']!,
          _exceededCaloriesMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_exceededCaloriesMeta);
    }
    if (data.containsKey('max_calories')) {
      context.handle(
        _maxCaloriesMeta,
        maxCalories.isAcceptableOrUnknown(
          data['max_calories']!,
          _maxCaloriesMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_maxCaloriesMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    if (data.containsKey('cloud_sync_status')) {
      context.handle(
        _cloudSyncStatusMeta,
        cloudSyncStatus.isAcceptableOrUnknown(
          data['cloud_sync_status']!,
          _cloudSyncStatusMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {effectiveDate};
  @override
  CalorieGoalHistoryEntry map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CalorieGoalHistoryEntry(
      effectiveDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}effective_date'],
      )!,
      minimumGoalCalories: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}minimum_goal_calories'],
      )!,
      maximumGoalCalories: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}maximum_goal_calories'],
      )!,
      exceededCalories: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}exceeded_calories'],
      )!,
      maxCalories: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}max_calories'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      cloudSyncStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}cloud_sync_status'],
      )!,
    );
  }

  @override
  $CalorieGoalHistoryTable createAlias(String alias) {
    return $CalorieGoalHistoryTable(attachedDatabase, alias);
  }
}

class CalorieGoalHistoryEntry extends DataClass
    implements Insertable<CalorieGoalHistoryEntry> {
  /// ISO date key ('YYYY-MM-DD') from which this rule takes effect.
  final String effectiveDate;
  final double minimumGoalCalories;
  final double maximumGoalCalories;
  final double exceededCalories;
  final double maxCalories;
  final DateTime updatedAt;
  final int cloudSyncStatus;
  const CalorieGoalHistoryEntry({
    required this.effectiveDate,
    required this.minimumGoalCalories,
    required this.maximumGoalCalories,
    required this.exceededCalories,
    required this.maxCalories,
    required this.updatedAt,
    required this.cloudSyncStatus,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['effective_date'] = Variable<String>(effectiveDate);
    map['minimum_goal_calories'] = Variable<double>(minimumGoalCalories);
    map['maximum_goal_calories'] = Variable<double>(maximumGoalCalories);
    map['exceeded_calories'] = Variable<double>(exceededCalories);
    map['max_calories'] = Variable<double>(maxCalories);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    map['cloud_sync_status'] = Variable<int>(cloudSyncStatus);
    return map;
  }

  CalorieGoalHistoryCompanion toCompanion(bool nullToAbsent) {
    return CalorieGoalHistoryCompanion(
      effectiveDate: Value(effectiveDate),
      minimumGoalCalories: Value(minimumGoalCalories),
      maximumGoalCalories: Value(maximumGoalCalories),
      exceededCalories: Value(exceededCalories),
      maxCalories: Value(maxCalories),
      updatedAt: Value(updatedAt),
      cloudSyncStatus: Value(cloudSyncStatus),
    );
  }

  factory CalorieGoalHistoryEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CalorieGoalHistoryEntry(
      effectiveDate: serializer.fromJson<String>(json['effectiveDate']),
      minimumGoalCalories: serializer.fromJson<double>(
        json['minimumGoalCalories'],
      ),
      maximumGoalCalories: serializer.fromJson<double>(
        json['maximumGoalCalories'],
      ),
      exceededCalories: serializer.fromJson<double>(json['exceededCalories']),
      maxCalories: serializer.fromJson<double>(json['maxCalories']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      cloudSyncStatus: serializer.fromJson<int>(json['cloudSyncStatus']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'effectiveDate': serializer.toJson<String>(effectiveDate),
      'minimumGoalCalories': serializer.toJson<double>(minimumGoalCalories),
      'maximumGoalCalories': serializer.toJson<double>(maximumGoalCalories),
      'exceededCalories': serializer.toJson<double>(exceededCalories),
      'maxCalories': serializer.toJson<double>(maxCalories),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'cloudSyncStatus': serializer.toJson<int>(cloudSyncStatus),
    };
  }

  CalorieGoalHistoryEntry copyWith({
    String? effectiveDate,
    double? minimumGoalCalories,
    double? maximumGoalCalories,
    double? exceededCalories,
    double? maxCalories,
    DateTime? updatedAt,
    int? cloudSyncStatus,
  }) => CalorieGoalHistoryEntry(
    effectiveDate: effectiveDate ?? this.effectiveDate,
    minimumGoalCalories: minimumGoalCalories ?? this.minimumGoalCalories,
    maximumGoalCalories: maximumGoalCalories ?? this.maximumGoalCalories,
    exceededCalories: exceededCalories ?? this.exceededCalories,
    maxCalories: maxCalories ?? this.maxCalories,
    updatedAt: updatedAt ?? this.updatedAt,
    cloudSyncStatus: cloudSyncStatus ?? this.cloudSyncStatus,
  );
  CalorieGoalHistoryEntry copyWithCompanion(CalorieGoalHistoryCompanion data) {
    return CalorieGoalHistoryEntry(
      effectiveDate: data.effectiveDate.present
          ? data.effectiveDate.value
          : this.effectiveDate,
      minimumGoalCalories: data.minimumGoalCalories.present
          ? data.minimumGoalCalories.value
          : this.minimumGoalCalories,
      maximumGoalCalories: data.maximumGoalCalories.present
          ? data.maximumGoalCalories.value
          : this.maximumGoalCalories,
      exceededCalories: data.exceededCalories.present
          ? data.exceededCalories.value
          : this.exceededCalories,
      maxCalories: data.maxCalories.present
          ? data.maxCalories.value
          : this.maxCalories,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      cloudSyncStatus: data.cloudSyncStatus.present
          ? data.cloudSyncStatus.value
          : this.cloudSyncStatus,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CalorieGoalHistoryEntry(')
          ..write('effectiveDate: $effectiveDate, ')
          ..write('minimumGoalCalories: $minimumGoalCalories, ')
          ..write('maximumGoalCalories: $maximumGoalCalories, ')
          ..write('exceededCalories: $exceededCalories, ')
          ..write('maxCalories: $maxCalories, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('cloudSyncStatus: $cloudSyncStatus')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    effectiveDate,
    minimumGoalCalories,
    maximumGoalCalories,
    exceededCalories,
    maxCalories,
    updatedAt,
    cloudSyncStatus,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CalorieGoalHistoryEntry &&
          other.effectiveDate == this.effectiveDate &&
          other.minimumGoalCalories == this.minimumGoalCalories &&
          other.maximumGoalCalories == this.maximumGoalCalories &&
          other.exceededCalories == this.exceededCalories &&
          other.maxCalories == this.maxCalories &&
          other.updatedAt == this.updatedAt &&
          other.cloudSyncStatus == this.cloudSyncStatus);
}

class CalorieGoalHistoryCompanion
    extends UpdateCompanion<CalorieGoalHistoryEntry> {
  final Value<String> effectiveDate;
  final Value<double> minimumGoalCalories;
  final Value<double> maximumGoalCalories;
  final Value<double> exceededCalories;
  final Value<double> maxCalories;
  final Value<DateTime> updatedAt;
  final Value<int> cloudSyncStatus;
  final Value<int> rowid;
  const CalorieGoalHistoryCompanion({
    this.effectiveDate = const Value.absent(),
    this.minimumGoalCalories = const Value.absent(),
    this.maximumGoalCalories = const Value.absent(),
    this.exceededCalories = const Value.absent(),
    this.maxCalories = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.cloudSyncStatus = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CalorieGoalHistoryCompanion.insert({
    required String effectiveDate,
    required double minimumGoalCalories,
    required double maximumGoalCalories,
    required double exceededCalories,
    required double maxCalories,
    this.updatedAt = const Value.absent(),
    this.cloudSyncStatus = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : effectiveDate = Value(effectiveDate),
       minimumGoalCalories = Value(minimumGoalCalories),
       maximumGoalCalories = Value(maximumGoalCalories),
       exceededCalories = Value(exceededCalories),
       maxCalories = Value(maxCalories);
  static Insertable<CalorieGoalHistoryEntry> custom({
    Expression<String>? effectiveDate,
    Expression<double>? minimumGoalCalories,
    Expression<double>? maximumGoalCalories,
    Expression<double>? exceededCalories,
    Expression<double>? maxCalories,
    Expression<DateTime>? updatedAt,
    Expression<int>? cloudSyncStatus,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (effectiveDate != null) 'effective_date': effectiveDate,
      if (minimumGoalCalories != null)
        'minimum_goal_calories': minimumGoalCalories,
      if (maximumGoalCalories != null)
        'maximum_goal_calories': maximumGoalCalories,
      if (exceededCalories != null) 'exceeded_calories': exceededCalories,
      if (maxCalories != null) 'max_calories': maxCalories,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (cloudSyncStatus != null) 'cloud_sync_status': cloudSyncStatus,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CalorieGoalHistoryCompanion copyWith({
    Value<String>? effectiveDate,
    Value<double>? minimumGoalCalories,
    Value<double>? maximumGoalCalories,
    Value<double>? exceededCalories,
    Value<double>? maxCalories,
    Value<DateTime>? updatedAt,
    Value<int>? cloudSyncStatus,
    Value<int>? rowid,
  }) {
    return CalorieGoalHistoryCompanion(
      effectiveDate: effectiveDate ?? this.effectiveDate,
      minimumGoalCalories: minimumGoalCalories ?? this.minimumGoalCalories,
      maximumGoalCalories: maximumGoalCalories ?? this.maximumGoalCalories,
      exceededCalories: exceededCalories ?? this.exceededCalories,
      maxCalories: maxCalories ?? this.maxCalories,
      updatedAt: updatedAt ?? this.updatedAt,
      cloudSyncStatus: cloudSyncStatus ?? this.cloudSyncStatus,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (effectiveDate.present) {
      map['effective_date'] = Variable<String>(effectiveDate.value);
    }
    if (minimumGoalCalories.present) {
      map['minimum_goal_calories'] = Variable<double>(
        minimumGoalCalories.value,
      );
    }
    if (maximumGoalCalories.present) {
      map['maximum_goal_calories'] = Variable<double>(
        maximumGoalCalories.value,
      );
    }
    if (exceededCalories.present) {
      map['exceeded_calories'] = Variable<double>(exceededCalories.value);
    }
    if (maxCalories.present) {
      map['max_calories'] = Variable<double>(maxCalories.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (cloudSyncStatus.present) {
      map['cloud_sync_status'] = Variable<int>(cloudSyncStatus.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CalorieGoalHistoryCompanion(')
          ..write('effectiveDate: $effectiveDate, ')
          ..write('minimumGoalCalories: $minimumGoalCalories, ')
          ..write('maximumGoalCalories: $maximumGoalCalories, ')
          ..write('exceededCalories: $exceededCalories, ')
          ..write('maxCalories: $maxCalories, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('cloudSyncStatus: $cloudSyncStatus, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$LocalDatabase extends GeneratedDatabase {
  _$LocalDatabase(QueryExecutor e) : super(e);
  $LocalDatabaseManager get managers => $LocalDatabaseManager(this);
  late final $DepositoryFoodsTable depositoryFoods = $DepositoryFoodsTable(
    this,
  );
  late final $ConsumedFoodHistoryTable consumedFoodHistory =
      $ConsumedFoodHistoryTable(this);
  late final $CalorieGoalHistoryTable calorieGoalHistory =
      $CalorieGoalHistoryTable(this);
  late final Index idxDepositoryFoodsUpdatedAt = Index(
    'idx_depository_foods_updated_at',
    'CREATE INDEX idx_depository_foods_updated_at ON depository_foods (updated_at)',
  );
  late final Index idxDepositoryFoodsActive = Index(
    'idx_depository_foods_active',
    'CREATE INDEX idx_depository_foods_active ON depository_foods (deleted_at, is_hard_deleted)',
  );
  late final Index idxDepositoryFoodsName = Index(
    'idx_depository_foods_name',
    'CREATE INDEX idx_depository_foods_name ON depository_foods (name)',
  );
  late final Index idxDepositoryFoodsSync = Index(
    'idx_depository_foods_sync',
    'CREATE INDEX idx_depository_foods_sync ON depository_foods (cloud_sync_status)',
  );
  late final Index idxConsumedFoodHistoryConsumedAt = Index(
    'idx_consumed_food_history_consumed_at',
    'CREATE INDEX idx_consumed_food_history_consumed_at ON consumed_food_history (consumed_at)',
  );
  late final Index idxConsumedFoodHistoryDepositoryFoodId = Index(
    'idx_consumed_food_history_depository_food_id',
    'CREATE INDEX idx_consumed_food_history_depository_food_id ON consumed_food_history (depository_food_id)',
  );
  late final Index idxConsumedFoodHistoryUpdatedAt = Index(
    'idx_consumed_food_history_updated_at',
    'CREATE INDEX idx_consumed_food_history_updated_at ON consumed_food_history (updated_at)',
  );
  late final Index idxConsumedFoodHistoryActive = Index(
    'idx_consumed_food_history_active',
    'CREATE INDEX idx_consumed_food_history_active ON consumed_food_history (deleted_at, is_hard_deleted)',
  );
  late final Index idxConsumedFoodHistorySync = Index(
    'idx_consumed_food_history_sync',
    'CREATE INDEX idx_consumed_food_history_sync ON consumed_food_history (cloud_sync_status)',
  );
  late final DepositoryFoodsDao depositoryFoodsDao = DepositoryFoodsDao(
    this as LocalDatabase,
  );
  late final ConsumedFoodHistoryDao consumedFoodHistoryDao =
      ConsumedFoodHistoryDao(this as LocalDatabase);
  late final CalorieGoalHistoryDao calorieGoalHistoryDao =
      CalorieGoalHistoryDao(this as LocalDatabase);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    depositoryFoods,
    consumedFoodHistory,
    calorieGoalHistory,
    idxDepositoryFoodsUpdatedAt,
    idxDepositoryFoodsActive,
    idxDepositoryFoodsName,
    idxDepositoryFoodsSync,
    idxConsumedFoodHistoryConsumedAt,
    idxConsumedFoodHistoryDepositoryFoodId,
    idxConsumedFoodHistoryUpdatedAt,
    idxConsumedFoodHistoryActive,
    idxConsumedFoodHistorySync,
  ];
}

typedef $$DepositoryFoodsTableCreateCompanionBuilder =
    DepositoryFoodsCompanion Function({
      Value<String> uuid,
      required String name,
      Value<String> description,
      Value<double> calories,
      Value<double> measurementValue,
      Value<String> measurementType,
      Value<double> price,
      Value<String> currency,
      Value<int> version,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<DateTime?> deletedAt,
      Value<bool> isHardDeleted,
      Value<int> cloudSyncStatus,
      Value<int> rowid,
    });
typedef $$DepositoryFoodsTableUpdateCompanionBuilder =
    DepositoryFoodsCompanion Function({
      Value<String> uuid,
      Value<String> name,
      Value<String> description,
      Value<double> calories,
      Value<double> measurementValue,
      Value<String> measurementType,
      Value<double> price,
      Value<String> currency,
      Value<int> version,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<DateTime?> deletedAt,
      Value<bool> isHardDeleted,
      Value<int> cloudSyncStatus,
      Value<int> rowid,
    });

class $$DepositoryFoodsTableFilterComposer
    extends Composer<_$LocalDatabase, $DepositoryFoodsTable> {
  $$DepositoryFoodsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get uuid => $composableBuilder(
    column: $table.uuid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get calories => $composableBuilder(
    column: $table.calories,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get measurementValue => $composableBuilder(
    column: $table.measurementValue,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get measurementType => $composableBuilder(
    column: $table.measurementType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get price => $composableBuilder(
    column: $table.price,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get version => $composableBuilder(
    column: $table.version,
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

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isHardDeleted => $composableBuilder(
    column: $table.isHardDeleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get cloudSyncStatus => $composableBuilder(
    column: $table.cloudSyncStatus,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DepositoryFoodsTableOrderingComposer
    extends Composer<_$LocalDatabase, $DepositoryFoodsTable> {
  $$DepositoryFoodsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get uuid => $composableBuilder(
    column: $table.uuid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get calories => $composableBuilder(
    column: $table.calories,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get measurementValue => $composableBuilder(
    column: $table.measurementValue,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get measurementType => $composableBuilder(
    column: $table.measurementType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get price => $composableBuilder(
    column: $table.price,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get version => $composableBuilder(
    column: $table.version,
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

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isHardDeleted => $composableBuilder(
    column: $table.isHardDeleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get cloudSyncStatus => $composableBuilder(
    column: $table.cloudSyncStatus,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DepositoryFoodsTableAnnotationComposer
    extends Composer<_$LocalDatabase, $DepositoryFoodsTable> {
  $$DepositoryFoodsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get uuid =>
      $composableBuilder(column: $table.uuid, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<double> get calories =>
      $composableBuilder(column: $table.calories, builder: (column) => column);

  GeneratedColumn<double> get measurementValue => $composableBuilder(
    column: $table.measurementValue,
    builder: (column) => column,
  );

  GeneratedColumn<String> get measurementType => $composableBuilder(
    column: $table.measurementType,
    builder: (column) => column,
  );

  GeneratedColumn<double> get price =>
      $composableBuilder(column: $table.price, builder: (column) => column);

  GeneratedColumn<String> get currency =>
      $composableBuilder(column: $table.currency, builder: (column) => column);

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<bool> get isHardDeleted => $composableBuilder(
    column: $table.isHardDeleted,
    builder: (column) => column,
  );

  GeneratedColumn<int> get cloudSyncStatus => $composableBuilder(
    column: $table.cloudSyncStatus,
    builder: (column) => column,
  );
}

class $$DepositoryFoodsTableTableManager
    extends
        RootTableManager<
          _$LocalDatabase,
          $DepositoryFoodsTable,
          DepositoryFood,
          $$DepositoryFoodsTableFilterComposer,
          $$DepositoryFoodsTableOrderingComposer,
          $$DepositoryFoodsTableAnnotationComposer,
          $$DepositoryFoodsTableCreateCompanionBuilder,
          $$DepositoryFoodsTableUpdateCompanionBuilder,
          (
            DepositoryFood,
            BaseReferences<
              _$LocalDatabase,
              $DepositoryFoodsTable,
              DepositoryFood
            >,
          ),
          DepositoryFood,
          PrefetchHooks Function()
        > {
  $$DepositoryFoodsTableTableManager(
    _$LocalDatabase db,
    $DepositoryFoodsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DepositoryFoodsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DepositoryFoodsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DepositoryFoodsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> uuid = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> description = const Value.absent(),
                Value<double> calories = const Value.absent(),
                Value<double> measurementValue = const Value.absent(),
                Value<String> measurementType = const Value.absent(),
                Value<double> price = const Value.absent(),
                Value<String> currency = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<bool> isHardDeleted = const Value.absent(),
                Value<int> cloudSyncStatus = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DepositoryFoodsCompanion(
                uuid: uuid,
                name: name,
                description: description,
                calories: calories,
                measurementValue: measurementValue,
                measurementType: measurementType,
                price: price,
                currency: currency,
                version: version,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                isHardDeleted: isHardDeleted,
                cloudSyncStatus: cloudSyncStatus,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                Value<String> uuid = const Value.absent(),
                required String name,
                Value<String> description = const Value.absent(),
                Value<double> calories = const Value.absent(),
                Value<double> measurementValue = const Value.absent(),
                Value<String> measurementType = const Value.absent(),
                Value<double> price = const Value.absent(),
                Value<String> currency = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<bool> isHardDeleted = const Value.absent(),
                Value<int> cloudSyncStatus = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DepositoryFoodsCompanion.insert(
                uuid: uuid,
                name: name,
                description: description,
                calories: calories,
                measurementValue: measurementValue,
                measurementType: measurementType,
                price: price,
                currency: currency,
                version: version,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                isHardDeleted: isHardDeleted,
                cloudSyncStatus: cloudSyncStatus,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DepositoryFoodsTable, DepositoryFood>(table),
                  BaseReferences<
                    _$LocalDatabase,
                    $DepositoryFoodsTable,
                    DepositoryFood
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DepositoryFoodsTableProcessedTableManager =
    ProcessedTableManager<
      _$LocalDatabase,
      $DepositoryFoodsTable,
      DepositoryFood,
      $$DepositoryFoodsTableFilterComposer,
      $$DepositoryFoodsTableOrderingComposer,
      $$DepositoryFoodsTableAnnotationComposer,
      $$DepositoryFoodsTableCreateCompanionBuilder,
      $$DepositoryFoodsTableUpdateCompanionBuilder,
      (
        DepositoryFood,
        BaseReferences<_$LocalDatabase, $DepositoryFoodsTable, DepositoryFood>,
      ),
      DepositoryFood,
      PrefetchHooks Function()
    >;
typedef $$ConsumedFoodHistoryTableCreateCompanionBuilder =
    ConsumedFoodHistoryCompanion Function({
      Value<String> uuid,
      Value<String?> depositoryFoodId,
      required String name,
      Value<String> description,
      Value<double> calories,
      Value<double> measurementValue,
      Value<String> measurementType,
      Value<double> price,
      Value<String> currency,
      Value<double> quantity,
      Value<DateTime> consumedAt,
      Value<int> version,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<DateTime?> deletedAt,
      Value<bool> isHardDeleted,
      Value<int> cloudSyncStatus,
      Value<int> rowid,
    });
typedef $$ConsumedFoodHistoryTableUpdateCompanionBuilder =
    ConsumedFoodHistoryCompanion Function({
      Value<String> uuid,
      Value<String?> depositoryFoodId,
      Value<String> name,
      Value<String> description,
      Value<double> calories,
      Value<double> measurementValue,
      Value<String> measurementType,
      Value<double> price,
      Value<String> currency,
      Value<double> quantity,
      Value<DateTime> consumedAt,
      Value<int> version,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<DateTime?> deletedAt,
      Value<bool> isHardDeleted,
      Value<int> cloudSyncStatus,
      Value<int> rowid,
    });

class $$ConsumedFoodHistoryTableFilterComposer
    extends Composer<_$LocalDatabase, $ConsumedFoodHistoryTable> {
  $$ConsumedFoodHistoryTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get uuid => $composableBuilder(
    column: $table.uuid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get depositoryFoodId => $composableBuilder(
    column: $table.depositoryFoodId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get calories => $composableBuilder(
    column: $table.calories,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get measurementValue => $composableBuilder(
    column: $table.measurementValue,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get measurementType => $composableBuilder(
    column: $table.measurementType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get price => $composableBuilder(
    column: $table.price,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get quantity => $composableBuilder(
    column: $table.quantity,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get consumedAt => $composableBuilder(
    column: $table.consumedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get version => $composableBuilder(
    column: $table.version,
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

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isHardDeleted => $composableBuilder(
    column: $table.isHardDeleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get cloudSyncStatus => $composableBuilder(
    column: $table.cloudSyncStatus,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ConsumedFoodHistoryTableOrderingComposer
    extends Composer<_$LocalDatabase, $ConsumedFoodHistoryTable> {
  $$ConsumedFoodHistoryTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get uuid => $composableBuilder(
    column: $table.uuid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get depositoryFoodId => $composableBuilder(
    column: $table.depositoryFoodId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get calories => $composableBuilder(
    column: $table.calories,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get measurementValue => $composableBuilder(
    column: $table.measurementValue,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get measurementType => $composableBuilder(
    column: $table.measurementType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get price => $composableBuilder(
    column: $table.price,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get quantity => $composableBuilder(
    column: $table.quantity,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get consumedAt => $composableBuilder(
    column: $table.consumedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get version => $composableBuilder(
    column: $table.version,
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

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isHardDeleted => $composableBuilder(
    column: $table.isHardDeleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get cloudSyncStatus => $composableBuilder(
    column: $table.cloudSyncStatus,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ConsumedFoodHistoryTableAnnotationComposer
    extends Composer<_$LocalDatabase, $ConsumedFoodHistoryTable> {
  $$ConsumedFoodHistoryTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get uuid =>
      $composableBuilder(column: $table.uuid, builder: (column) => column);

  GeneratedColumn<String> get depositoryFoodId => $composableBuilder(
    column: $table.depositoryFoodId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<double> get calories =>
      $composableBuilder(column: $table.calories, builder: (column) => column);

  GeneratedColumn<double> get measurementValue => $composableBuilder(
    column: $table.measurementValue,
    builder: (column) => column,
  );

  GeneratedColumn<String> get measurementType => $composableBuilder(
    column: $table.measurementType,
    builder: (column) => column,
  );

  GeneratedColumn<double> get price =>
      $composableBuilder(column: $table.price, builder: (column) => column);

  GeneratedColumn<String> get currency =>
      $composableBuilder(column: $table.currency, builder: (column) => column);

  GeneratedColumn<double> get quantity =>
      $composableBuilder(column: $table.quantity, builder: (column) => column);

  GeneratedColumn<DateTime> get consumedAt => $composableBuilder(
    column: $table.consumedAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<bool> get isHardDeleted => $composableBuilder(
    column: $table.isHardDeleted,
    builder: (column) => column,
  );

  GeneratedColumn<int> get cloudSyncStatus => $composableBuilder(
    column: $table.cloudSyncStatus,
    builder: (column) => column,
  );
}

class $$ConsumedFoodHistoryTableTableManager
    extends
        RootTableManager<
          _$LocalDatabase,
          $ConsumedFoodHistoryTable,
          ConsumedFoodHistoryEntry,
          $$ConsumedFoodHistoryTableFilterComposer,
          $$ConsumedFoodHistoryTableOrderingComposer,
          $$ConsumedFoodHistoryTableAnnotationComposer,
          $$ConsumedFoodHistoryTableCreateCompanionBuilder,
          $$ConsumedFoodHistoryTableUpdateCompanionBuilder,
          (
            ConsumedFoodHistoryEntry,
            BaseReferences<
              _$LocalDatabase,
              $ConsumedFoodHistoryTable,
              ConsumedFoodHistoryEntry
            >,
          ),
          ConsumedFoodHistoryEntry,
          PrefetchHooks Function()
        > {
  $$ConsumedFoodHistoryTableTableManager(
    _$LocalDatabase db,
    $ConsumedFoodHistoryTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ConsumedFoodHistoryTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ConsumedFoodHistoryTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$ConsumedFoodHistoryTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> uuid = const Value.absent(),
                Value<String?> depositoryFoodId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> description = const Value.absent(),
                Value<double> calories = const Value.absent(),
                Value<double> measurementValue = const Value.absent(),
                Value<String> measurementType = const Value.absent(),
                Value<double> price = const Value.absent(),
                Value<String> currency = const Value.absent(),
                Value<double> quantity = const Value.absent(),
                Value<DateTime> consumedAt = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<bool> isHardDeleted = const Value.absent(),
                Value<int> cloudSyncStatus = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ConsumedFoodHistoryCompanion(
                uuid: uuid,
                depositoryFoodId: depositoryFoodId,
                name: name,
                description: description,
                calories: calories,
                measurementValue: measurementValue,
                measurementType: measurementType,
                price: price,
                currency: currency,
                quantity: quantity,
                consumedAt: consumedAt,
                version: version,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                isHardDeleted: isHardDeleted,
                cloudSyncStatus: cloudSyncStatus,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                Value<String> uuid = const Value.absent(),
                Value<String?> depositoryFoodId = const Value.absent(),
                required String name,
                Value<String> description = const Value.absent(),
                Value<double> calories = const Value.absent(),
                Value<double> measurementValue = const Value.absent(),
                Value<String> measurementType = const Value.absent(),
                Value<double> price = const Value.absent(),
                Value<String> currency = const Value.absent(),
                Value<double> quantity = const Value.absent(),
                Value<DateTime> consumedAt = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<bool> isHardDeleted = const Value.absent(),
                Value<int> cloudSyncStatus = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ConsumedFoodHistoryCompanion.insert(
                uuid: uuid,
                depositoryFoodId: depositoryFoodId,
                name: name,
                description: description,
                calories: calories,
                measurementValue: measurementValue,
                measurementType: measurementType,
                price: price,
                currency: currency,
                quantity: quantity,
                consumedAt: consumedAt,
                version: version,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                isHardDeleted: isHardDeleted,
                cloudSyncStatus: cloudSyncStatus,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $ConsumedFoodHistoryTable,
                    ConsumedFoodHistoryEntry
                  >(table),
                  BaseReferences<
                    _$LocalDatabase,
                    $ConsumedFoodHistoryTable,
                    ConsumedFoodHistoryEntry
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ConsumedFoodHistoryTableProcessedTableManager =
    ProcessedTableManager<
      _$LocalDatabase,
      $ConsumedFoodHistoryTable,
      ConsumedFoodHistoryEntry,
      $$ConsumedFoodHistoryTableFilterComposer,
      $$ConsumedFoodHistoryTableOrderingComposer,
      $$ConsumedFoodHistoryTableAnnotationComposer,
      $$ConsumedFoodHistoryTableCreateCompanionBuilder,
      $$ConsumedFoodHistoryTableUpdateCompanionBuilder,
      (
        ConsumedFoodHistoryEntry,
        BaseReferences<
          _$LocalDatabase,
          $ConsumedFoodHistoryTable,
          ConsumedFoodHistoryEntry
        >,
      ),
      ConsumedFoodHistoryEntry,
      PrefetchHooks Function()
    >;
typedef $$CalorieGoalHistoryTableCreateCompanionBuilder =
    CalorieGoalHistoryCompanion Function({
      required String effectiveDate,
      required double minimumGoalCalories,
      required double maximumGoalCalories,
      required double exceededCalories,
      required double maxCalories,
      Value<DateTime> updatedAt,
      Value<int> cloudSyncStatus,
      Value<int> rowid,
    });
typedef $$CalorieGoalHistoryTableUpdateCompanionBuilder =
    CalorieGoalHistoryCompanion Function({
      Value<String> effectiveDate,
      Value<double> minimumGoalCalories,
      Value<double> maximumGoalCalories,
      Value<double> exceededCalories,
      Value<double> maxCalories,
      Value<DateTime> updatedAt,
      Value<int> cloudSyncStatus,
      Value<int> rowid,
    });

class $$CalorieGoalHistoryTableFilterComposer
    extends Composer<_$LocalDatabase, $CalorieGoalHistoryTable> {
  $$CalorieGoalHistoryTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get effectiveDate => $composableBuilder(
    column: $table.effectiveDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get minimumGoalCalories => $composableBuilder(
    column: $table.minimumGoalCalories,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get maximumGoalCalories => $composableBuilder(
    column: $table.maximumGoalCalories,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get exceededCalories => $composableBuilder(
    column: $table.exceededCalories,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get maxCalories => $composableBuilder(
    column: $table.maxCalories,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get cloudSyncStatus => $composableBuilder(
    column: $table.cloudSyncStatus,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CalorieGoalHistoryTableOrderingComposer
    extends Composer<_$LocalDatabase, $CalorieGoalHistoryTable> {
  $$CalorieGoalHistoryTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get effectiveDate => $composableBuilder(
    column: $table.effectiveDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get minimumGoalCalories => $composableBuilder(
    column: $table.minimumGoalCalories,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get maximumGoalCalories => $composableBuilder(
    column: $table.maximumGoalCalories,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get exceededCalories => $composableBuilder(
    column: $table.exceededCalories,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get maxCalories => $composableBuilder(
    column: $table.maxCalories,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get cloudSyncStatus => $composableBuilder(
    column: $table.cloudSyncStatus,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CalorieGoalHistoryTableAnnotationComposer
    extends Composer<_$LocalDatabase, $CalorieGoalHistoryTable> {
  $$CalorieGoalHistoryTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get effectiveDate => $composableBuilder(
    column: $table.effectiveDate,
    builder: (column) => column,
  );

  GeneratedColumn<double> get minimumGoalCalories => $composableBuilder(
    column: $table.minimumGoalCalories,
    builder: (column) => column,
  );

  GeneratedColumn<double> get maximumGoalCalories => $composableBuilder(
    column: $table.maximumGoalCalories,
    builder: (column) => column,
  );

  GeneratedColumn<double> get exceededCalories => $composableBuilder(
    column: $table.exceededCalories,
    builder: (column) => column,
  );

  GeneratedColumn<double> get maxCalories => $composableBuilder(
    column: $table.maxCalories,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get cloudSyncStatus => $composableBuilder(
    column: $table.cloudSyncStatus,
    builder: (column) => column,
  );
}

class $$CalorieGoalHistoryTableTableManager
    extends
        RootTableManager<
          _$LocalDatabase,
          $CalorieGoalHistoryTable,
          CalorieGoalHistoryEntry,
          $$CalorieGoalHistoryTableFilterComposer,
          $$CalorieGoalHistoryTableOrderingComposer,
          $$CalorieGoalHistoryTableAnnotationComposer,
          $$CalorieGoalHistoryTableCreateCompanionBuilder,
          $$CalorieGoalHistoryTableUpdateCompanionBuilder,
          (
            CalorieGoalHistoryEntry,
            BaseReferences<
              _$LocalDatabase,
              $CalorieGoalHistoryTable,
              CalorieGoalHistoryEntry
            >,
          ),
          CalorieGoalHistoryEntry,
          PrefetchHooks Function()
        > {
  $$CalorieGoalHistoryTableTableManager(
    _$LocalDatabase db,
    $CalorieGoalHistoryTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CalorieGoalHistoryTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CalorieGoalHistoryTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CalorieGoalHistoryTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> effectiveDate = const Value.absent(),
                Value<double> minimumGoalCalories = const Value.absent(),
                Value<double> maximumGoalCalories = const Value.absent(),
                Value<double> exceededCalories = const Value.absent(),
                Value<double> maxCalories = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> cloudSyncStatus = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CalorieGoalHistoryCompanion(
                effectiveDate: effectiveDate,
                minimumGoalCalories: minimumGoalCalories,
                maximumGoalCalories: maximumGoalCalories,
                exceededCalories: exceededCalories,
                maxCalories: maxCalories,
                updatedAt: updatedAt,
                cloudSyncStatus: cloudSyncStatus,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String effectiveDate,
                required double minimumGoalCalories,
                required double maximumGoalCalories,
                required double exceededCalories,
                required double maxCalories,
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> cloudSyncStatus = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CalorieGoalHistoryCompanion.insert(
                effectiveDate: effectiveDate,
                minimumGoalCalories: minimumGoalCalories,
                maximumGoalCalories: maximumGoalCalories,
                exceededCalories: exceededCalories,
                maxCalories: maxCalories,
                updatedAt: updatedAt,
                cloudSyncStatus: cloudSyncStatus,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $CalorieGoalHistoryTable,
                    CalorieGoalHistoryEntry
                  >(table),
                  BaseReferences<
                    _$LocalDatabase,
                    $CalorieGoalHistoryTable,
                    CalorieGoalHistoryEntry
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CalorieGoalHistoryTableProcessedTableManager =
    ProcessedTableManager<
      _$LocalDatabase,
      $CalorieGoalHistoryTable,
      CalorieGoalHistoryEntry,
      $$CalorieGoalHistoryTableFilterComposer,
      $$CalorieGoalHistoryTableOrderingComposer,
      $$CalorieGoalHistoryTableAnnotationComposer,
      $$CalorieGoalHistoryTableCreateCompanionBuilder,
      $$CalorieGoalHistoryTableUpdateCompanionBuilder,
      (
        CalorieGoalHistoryEntry,
        BaseReferences<
          _$LocalDatabase,
          $CalorieGoalHistoryTable,
          CalorieGoalHistoryEntry
        >,
      ),
      CalorieGoalHistoryEntry,
      PrefetchHooks Function()
    >;

class $LocalDatabaseManager {
  final _$LocalDatabase _db;
  $LocalDatabaseManager(this._db);
  $$DepositoryFoodsTableTableManager get depositoryFoods =>
      $$DepositoryFoodsTableTableManager(_db, _db.depositoryFoods);
  $$ConsumedFoodHistoryTableTableManager get consumedFoodHistory =>
      $$ConsumedFoodHistoryTableTableManager(_db, _db.consumedFoodHistory);
  $$CalorieGoalHistoryTableTableManager get calorieGoalHistory =>
      $$CalorieGoalHistoryTableTableManager(_db, _db.calorieGoalHistory);
}
