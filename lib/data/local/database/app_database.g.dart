// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $CalendarsTable extends Calendars
    with TableInfo<$CalendarsTable, Calendar> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CalendarsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _colorMeta = const VerificationMeta('color');
  @override
  late final GeneratedColumn<String> color = GeneratedColumn<String>(
    'color',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('#2563EB'),
  );
  static const VerificationMeta _timezoneMeta = const VerificationMeta(
    'timezone',
  );
  @override
  late final GeneratedColumn<String> timezone = GeneratedColumn<String>(
    'timezone',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('UTC'),
  );
  static const VerificationMeta _lastSyncedAtMeta = const VerificationMeta(
    'lastSyncedAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastSyncedAt = GeneratedColumn<DateTime>(
    'last_synced_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isActiveMeta = const VerificationMeta(
    'isActive',
  );
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
    'is_active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_active" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _isDefaultMeta = const VerificationMeta(
    'isDefault',
  );
  @override
  late final GeneratedColumn<bool> isDefault = GeneratedColumn<bool>(
    'is_default',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_default" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _syncIdMeta = const VerificationMeta('syncId');
  @override
  late final GeneratedColumn<String> syncId = GeneratedColumn<String>(
    'sync_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _serverRevMeta = const VerificationMeta(
    'serverRev',
  );
  @override
  late final GeneratedColumn<int> serverRev = GeneratedColumn<int>(
    'server_rev',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    color,
    timezone,
    lastSyncedAt,
    isActive,
    sortOrder,
    isDefault,
    syncId,
    serverRev,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'calendars';
  @override
  VerificationContext validateIntegrity(
    Insertable<Calendar> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('color')) {
      context.handle(
        _colorMeta,
        color.isAcceptableOrUnknown(data['color']!, _colorMeta),
      );
    }
    if (data.containsKey('timezone')) {
      context.handle(
        _timezoneMeta,
        timezone.isAcceptableOrUnknown(data['timezone']!, _timezoneMeta),
      );
    }
    if (data.containsKey('last_synced_at')) {
      context.handle(
        _lastSyncedAtMeta,
        lastSyncedAt.isAcceptableOrUnknown(
          data['last_synced_at']!,
          _lastSyncedAtMeta,
        ),
      );
    }
    if (data.containsKey('is_active')) {
      context.handle(
        _isActiveMeta,
        isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta),
      );
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    }
    if (data.containsKey('is_default')) {
      context.handle(
        _isDefaultMeta,
        isDefault.isAcceptableOrUnknown(data['is_default']!, _isDefaultMeta),
      );
    }
    if (data.containsKey('sync_id')) {
      context.handle(
        _syncIdMeta,
        syncId.isAcceptableOrUnknown(data['sync_id']!, _syncIdMeta),
      );
    }
    if (data.containsKey('server_rev')) {
      context.handle(
        _serverRevMeta,
        serverRev.isAcceptableOrUnknown(data['server_rev']!, _serverRevMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Calendar map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Calendar(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      color: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}color'],
      )!,
      timezone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}timezone'],
      )!,
      lastSyncedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_synced_at'],
      ),
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_active'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
      isDefault: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_default'],
      )!,
      syncId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_id'],
      ),
      serverRev: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}server_rev'],
      )!,
    );
  }

  @override
  $CalendarsTable createAlias(String alias) {
    return $CalendarsTable(attachedDatabase, alias);
  }
}

class Calendar extends DataClass implements Insertable<Calendar> {
  final int id;
  final String name;
  final String color;
  final String timezone;
  final DateTime? lastSyncedAt;
  final bool isActive;
  final int sortOrder;

  /// R9.1 §23: the Default Calendar is a persisted, synced attribute of the
  /// calendar row — not "whichever calendar happens to be first".
  final bool isDefault;
  final String? syncId;

  /// Server revision of the calendar record, the base for LWW pushes. 0 means
  /// "never acknowledged by the server" — the first push creates it.
  final int serverRev;
  const Calendar({
    required this.id,
    required this.name,
    required this.color,
    required this.timezone,
    this.lastSyncedAt,
    required this.isActive,
    required this.sortOrder,
    required this.isDefault,
    this.syncId,
    required this.serverRev,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['color'] = Variable<String>(color);
    map['timezone'] = Variable<String>(timezone);
    if (!nullToAbsent || lastSyncedAt != null) {
      map['last_synced_at'] = Variable<DateTime>(lastSyncedAt);
    }
    map['is_active'] = Variable<bool>(isActive);
    map['sort_order'] = Variable<int>(sortOrder);
    map['is_default'] = Variable<bool>(isDefault);
    if (!nullToAbsent || syncId != null) {
      map['sync_id'] = Variable<String>(syncId);
    }
    map['server_rev'] = Variable<int>(serverRev);
    return map;
  }

  CalendarsCompanion toCompanion(bool nullToAbsent) {
    return CalendarsCompanion(
      id: Value(id),
      name: Value(name),
      color: Value(color),
      timezone: Value(timezone),
      lastSyncedAt: lastSyncedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastSyncedAt),
      isActive: Value(isActive),
      sortOrder: Value(sortOrder),
      isDefault: Value(isDefault),
      syncId: syncId == null && nullToAbsent
          ? const Value.absent()
          : Value(syncId),
      serverRev: Value(serverRev),
    );
  }

  factory Calendar.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Calendar(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      color: serializer.fromJson<String>(json['color']),
      timezone: serializer.fromJson<String>(json['timezone']),
      lastSyncedAt: serializer.fromJson<DateTime?>(json['lastSyncedAt']),
      isActive: serializer.fromJson<bool>(json['isActive']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      isDefault: serializer.fromJson<bool>(json['isDefault']),
      syncId: serializer.fromJson<String?>(json['syncId']),
      serverRev: serializer.fromJson<int>(json['serverRev']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'color': serializer.toJson<String>(color),
      'timezone': serializer.toJson<String>(timezone),
      'lastSyncedAt': serializer.toJson<DateTime?>(lastSyncedAt),
      'isActive': serializer.toJson<bool>(isActive),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'isDefault': serializer.toJson<bool>(isDefault),
      'syncId': serializer.toJson<String?>(syncId),
      'serverRev': serializer.toJson<int>(serverRev),
    };
  }

  Calendar copyWith({
    int? id,
    String? name,
    String? color,
    String? timezone,
    Value<DateTime?> lastSyncedAt = const Value.absent(),
    bool? isActive,
    int? sortOrder,
    bool? isDefault,
    Value<String?> syncId = const Value.absent(),
    int? serverRev,
  }) => Calendar(
    id: id ?? this.id,
    name: name ?? this.name,
    color: color ?? this.color,
    timezone: timezone ?? this.timezone,
    lastSyncedAt: lastSyncedAt.present ? lastSyncedAt.value : this.lastSyncedAt,
    isActive: isActive ?? this.isActive,
    sortOrder: sortOrder ?? this.sortOrder,
    isDefault: isDefault ?? this.isDefault,
    syncId: syncId.present ? syncId.value : this.syncId,
    serverRev: serverRev ?? this.serverRev,
  );
  Calendar copyWithCompanion(CalendarsCompanion data) {
    return Calendar(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      color: data.color.present ? data.color.value : this.color,
      timezone: data.timezone.present ? data.timezone.value : this.timezone,
      lastSyncedAt: data.lastSyncedAt.present
          ? data.lastSyncedAt.value
          : this.lastSyncedAt,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      isDefault: data.isDefault.present ? data.isDefault.value : this.isDefault,
      syncId: data.syncId.present ? data.syncId.value : this.syncId,
      serverRev: data.serverRev.present ? data.serverRev.value : this.serverRev,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Calendar(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('color: $color, ')
          ..write('timezone: $timezone, ')
          ..write('lastSyncedAt: $lastSyncedAt, ')
          ..write('isActive: $isActive, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('isDefault: $isDefault, ')
          ..write('syncId: $syncId, ')
          ..write('serverRev: $serverRev')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    color,
    timezone,
    lastSyncedAt,
    isActive,
    sortOrder,
    isDefault,
    syncId,
    serverRev,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Calendar &&
          other.id == this.id &&
          other.name == this.name &&
          other.color == this.color &&
          other.timezone == this.timezone &&
          other.lastSyncedAt == this.lastSyncedAt &&
          other.isActive == this.isActive &&
          other.sortOrder == this.sortOrder &&
          other.isDefault == this.isDefault &&
          other.syncId == this.syncId &&
          other.serverRev == this.serverRev);
}

class CalendarsCompanion extends UpdateCompanion<Calendar> {
  final Value<int> id;
  final Value<String> name;
  final Value<String> color;
  final Value<String> timezone;
  final Value<DateTime?> lastSyncedAt;
  final Value<bool> isActive;
  final Value<int> sortOrder;
  final Value<bool> isDefault;
  final Value<String?> syncId;
  final Value<int> serverRev;
  const CalendarsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.color = const Value.absent(),
    this.timezone = const Value.absent(),
    this.lastSyncedAt = const Value.absent(),
    this.isActive = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.isDefault = const Value.absent(),
    this.syncId = const Value.absent(),
    this.serverRev = const Value.absent(),
  });
  CalendarsCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.color = const Value.absent(),
    this.timezone = const Value.absent(),
    this.lastSyncedAt = const Value.absent(),
    this.isActive = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.isDefault = const Value.absent(),
    this.syncId = const Value.absent(),
    this.serverRev = const Value.absent(),
  }) : name = Value(name);
  static Insertable<Calendar> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? color,
    Expression<String>? timezone,
    Expression<DateTime>? lastSyncedAt,
    Expression<bool>? isActive,
    Expression<int>? sortOrder,
    Expression<bool>? isDefault,
    Expression<String>? syncId,
    Expression<int>? serverRev,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (color != null) 'color': color,
      if (timezone != null) 'timezone': timezone,
      if (lastSyncedAt != null) 'last_synced_at': lastSyncedAt,
      if (isActive != null) 'is_active': isActive,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (isDefault != null) 'is_default': isDefault,
      if (syncId != null) 'sync_id': syncId,
      if (serverRev != null) 'server_rev': serverRev,
    });
  }

  CalendarsCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<String>? color,
    Value<String>? timezone,
    Value<DateTime?>? lastSyncedAt,
    Value<bool>? isActive,
    Value<int>? sortOrder,
    Value<bool>? isDefault,
    Value<String?>? syncId,
    Value<int>? serverRev,
  }) {
    return CalendarsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      color: color ?? this.color,
      timezone: timezone ?? this.timezone,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      isActive: isActive ?? this.isActive,
      sortOrder: sortOrder ?? this.sortOrder,
      isDefault: isDefault ?? this.isDefault,
      syncId: syncId ?? this.syncId,
      serverRev: serverRev ?? this.serverRev,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (color.present) {
      map['color'] = Variable<String>(color.value);
    }
    if (timezone.present) {
      map['timezone'] = Variable<String>(timezone.value);
    }
    if (lastSyncedAt.present) {
      map['last_synced_at'] = Variable<DateTime>(lastSyncedAt.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (isDefault.present) {
      map['is_default'] = Variable<bool>(isDefault.value);
    }
    if (syncId.present) {
      map['sync_id'] = Variable<String>(syncId.value);
    }
    if (serverRev.present) {
      map['server_rev'] = Variable<int>(serverRev.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CalendarsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('color: $color, ')
          ..write('timezone: $timezone, ')
          ..write('lastSyncedAt: $lastSyncedAt, ')
          ..write('isActive: $isActive, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('isDefault: $isDefault, ')
          ..write('syncId: $syncId, ')
          ..write('serverRev: $serverRev')
          ..write(')'))
        .toString();
  }
}

class $EventsTable extends Events with TableInfo<$EventsTable, Event> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $EventsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _calendarIdMeta = const VerificationMeta(
    'calendarId',
  );
  @override
  late final GeneratedColumn<int> calendarId = GeneratedColumn<int>(
    'calendar_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES calendars (id)',
    ),
  );
  static const VerificationMeta _summaryMeta = const VerificationMeta(
    'summary',
  );
  @override
  late final GeneratedColumn<String> summary = GeneratedColumn<String>(
    'summary',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _startDtMeta = const VerificationMeta(
    'startDt',
  );
  @override
  late final GeneratedColumn<DateTime> startDt = GeneratedColumn<DateTime>(
    'start_dt',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endDtMeta = const VerificationMeta('endDt');
  @override
  late final GeneratedColumn<DateTime> endDt = GeneratedColumn<DateTime>(
    'end_dt',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isAllDayMeta = const VerificationMeta(
    'isAllDay',
  );
  @override
  late final GeneratedColumn<bool> isAllDay = GeneratedColumn<bool>(
    'is_all_day',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_all_day" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _locationMeta = const VerificationMeta(
    'location',
  );
  @override
  late final GeneratedColumn<String> location = GeneratedColumn<String>(
    'location',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _rruleMeta = const VerificationMeta('rrule');
  @override
  late final GeneratedColumn<String> rrule = GeneratedColumn<String>(
    'rrule',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _exdatesMeta = const VerificationMeta(
    'exdates',
  );
  @override
  late final GeneratedColumn<String> exdates = GeneratedColumn<String>(
    'exdates',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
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
  static const VerificationMeta _syncIdMeta = const VerificationMeta('syncId');
  @override
  late final GeneratedColumn<String> syncId = GeneratedColumn<String>(
    'sync_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _icsUidMeta = const VerificationMeta('icsUid');
  @override
  late final GeneratedColumn<String> icsUid = GeneratedColumn<String>(
    'ics_uid',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _serverRevMeta = const VerificationMeta(
    'serverRev',
  );
  @override
  late final GeneratedColumn<int> serverRev = GeneratedColumn<int>(
    'server_rev',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    calendarId,
    summary,
    startDt,
    endDt,
    isAllDay,
    description,
    location,
    rrule,
    exdates,
    deletedAt,
    createdAt,
    updatedAt,
    syncId,
    icsUid,
    serverRev,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'events';
  @override
  VerificationContext validateIntegrity(
    Insertable<Event> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('calendar_id')) {
      context.handle(
        _calendarIdMeta,
        calendarId.isAcceptableOrUnknown(data['calendar_id']!, _calendarIdMeta),
      );
    } else if (isInserting) {
      context.missing(_calendarIdMeta);
    }
    if (data.containsKey('summary')) {
      context.handle(
        _summaryMeta,
        summary.isAcceptableOrUnknown(data['summary']!, _summaryMeta),
      );
    } else if (isInserting) {
      context.missing(_summaryMeta);
    }
    if (data.containsKey('start_dt')) {
      context.handle(
        _startDtMeta,
        startDt.isAcceptableOrUnknown(data['start_dt']!, _startDtMeta),
      );
    } else if (isInserting) {
      context.missing(_startDtMeta);
    }
    if (data.containsKey('end_dt')) {
      context.handle(
        _endDtMeta,
        endDt.isAcceptableOrUnknown(data['end_dt']!, _endDtMeta),
      );
    } else if (isInserting) {
      context.missing(_endDtMeta);
    }
    if (data.containsKey('is_all_day')) {
      context.handle(
        _isAllDayMeta,
        isAllDay.isAcceptableOrUnknown(data['is_all_day']!, _isAllDayMeta),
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
    if (data.containsKey('location')) {
      context.handle(
        _locationMeta,
        location.isAcceptableOrUnknown(data['location']!, _locationMeta),
      );
    }
    if (data.containsKey('rrule')) {
      context.handle(
        _rruleMeta,
        rrule.isAcceptableOrUnknown(data['rrule']!, _rruleMeta),
      );
    }
    if (data.containsKey('exdates')) {
      context.handle(
        _exdatesMeta,
        exdates.isAcceptableOrUnknown(data['exdates']!, _exdatesMeta),
      );
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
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
    if (data.containsKey('sync_id')) {
      context.handle(
        _syncIdMeta,
        syncId.isAcceptableOrUnknown(data['sync_id']!, _syncIdMeta),
      );
    }
    if (data.containsKey('ics_uid')) {
      context.handle(
        _icsUidMeta,
        icsUid.isAcceptableOrUnknown(data['ics_uid']!, _icsUidMeta),
      );
    }
    if (data.containsKey('server_rev')) {
      context.handle(
        _serverRevMeta,
        serverRev.isAcceptableOrUnknown(data['server_rev']!, _serverRevMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Event map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Event(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      calendarId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}calendar_id'],
      )!,
      summary: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}summary'],
      )!,
      startDt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}start_dt'],
      )!,
      endDt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}end_dt'],
      )!,
      isAllDay: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_all_day'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      ),
      location: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}location'],
      ),
      rrule: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}rrule'],
      ),
      exdates: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}exdates'],
      ),
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      syncId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_id'],
      ),
      icsUid: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}ics_uid'],
      ),
      serverRev: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}server_rev'],
      )!,
    );
  }

  @override
  $EventsTable createAlias(String alias) {
    return $EventsTable(attachedDatabase, alias);
  }
}

class Event extends DataClass implements Insertable<Event> {
  final int id;
  final int calendarId;
  final String summary;
  final DateTime startDt;
  final DateTime endDt;
  final bool isAllDay;
  final String? description;
  final String? location;
  final String? rrule;

  /// Excluded occurrence anchors, one ISO-8601 instant per line.
  ///
  /// Deleting a single occurrence of a series has to leave the series intact,
  /// and RFC 5545's answer for that is EXDATE. Kept on the event row rather
  /// than in a side table so the exception travels with the record through
  /// sync, backup and iCal export without a second entity to reconcile.
  final String? exdates;
  final DateTime? deletedAt;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? syncId;
  final String? icsUid;
  final int serverRev;
  const Event({
    required this.id,
    required this.calendarId,
    required this.summary,
    required this.startDt,
    required this.endDt,
    required this.isAllDay,
    this.description,
    this.location,
    this.rrule,
    this.exdates,
    this.deletedAt,
    required this.createdAt,
    required this.updatedAt,
    this.syncId,
    this.icsUid,
    required this.serverRev,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['calendar_id'] = Variable<int>(calendarId);
    map['summary'] = Variable<String>(summary);
    map['start_dt'] = Variable<DateTime>(startDt);
    map['end_dt'] = Variable<DateTime>(endDt);
    map['is_all_day'] = Variable<bool>(isAllDay);
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    if (!nullToAbsent || location != null) {
      map['location'] = Variable<String>(location);
    }
    if (!nullToAbsent || rrule != null) {
      map['rrule'] = Variable<String>(rrule);
    }
    if (!nullToAbsent || exdates != null) {
      map['exdates'] = Variable<String>(exdates);
    }
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || syncId != null) {
      map['sync_id'] = Variable<String>(syncId);
    }
    if (!nullToAbsent || icsUid != null) {
      map['ics_uid'] = Variable<String>(icsUid);
    }
    map['server_rev'] = Variable<int>(serverRev);
    return map;
  }

  EventsCompanion toCompanion(bool nullToAbsent) {
    return EventsCompanion(
      id: Value(id),
      calendarId: Value(calendarId),
      summary: Value(summary),
      startDt: Value(startDt),
      endDt: Value(endDt),
      isAllDay: Value(isAllDay),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      location: location == null && nullToAbsent
          ? const Value.absent()
          : Value(location),
      rrule: rrule == null && nullToAbsent
          ? const Value.absent()
          : Value(rrule),
      exdates: exdates == null && nullToAbsent
          ? const Value.absent()
          : Value(exdates),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      syncId: syncId == null && nullToAbsent
          ? const Value.absent()
          : Value(syncId),
      icsUid: icsUid == null && nullToAbsent
          ? const Value.absent()
          : Value(icsUid),
      serverRev: Value(serverRev),
    );
  }

  factory Event.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Event(
      id: serializer.fromJson<int>(json['id']),
      calendarId: serializer.fromJson<int>(json['calendarId']),
      summary: serializer.fromJson<String>(json['summary']),
      startDt: serializer.fromJson<DateTime>(json['startDt']),
      endDt: serializer.fromJson<DateTime>(json['endDt']),
      isAllDay: serializer.fromJson<bool>(json['isAllDay']),
      description: serializer.fromJson<String?>(json['description']),
      location: serializer.fromJson<String?>(json['location']),
      rrule: serializer.fromJson<String?>(json['rrule']),
      exdates: serializer.fromJson<String?>(json['exdates']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      syncId: serializer.fromJson<String?>(json['syncId']),
      icsUid: serializer.fromJson<String?>(json['icsUid']),
      serverRev: serializer.fromJson<int>(json['serverRev']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'calendarId': serializer.toJson<int>(calendarId),
      'summary': serializer.toJson<String>(summary),
      'startDt': serializer.toJson<DateTime>(startDt),
      'endDt': serializer.toJson<DateTime>(endDt),
      'isAllDay': serializer.toJson<bool>(isAllDay),
      'description': serializer.toJson<String?>(description),
      'location': serializer.toJson<String?>(location),
      'rrule': serializer.toJson<String?>(rrule),
      'exdates': serializer.toJson<String?>(exdates),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'syncId': serializer.toJson<String?>(syncId),
      'icsUid': serializer.toJson<String?>(icsUid),
      'serverRev': serializer.toJson<int>(serverRev),
    };
  }

  Event copyWith({
    int? id,
    int? calendarId,
    String? summary,
    DateTime? startDt,
    DateTime? endDt,
    bool? isAllDay,
    Value<String?> description = const Value.absent(),
    Value<String?> location = const Value.absent(),
    Value<String?> rrule = const Value.absent(),
    Value<String?> exdates = const Value.absent(),
    Value<DateTime?> deletedAt = const Value.absent(),
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<String?> syncId = const Value.absent(),
    Value<String?> icsUid = const Value.absent(),
    int? serverRev,
  }) => Event(
    id: id ?? this.id,
    calendarId: calendarId ?? this.calendarId,
    summary: summary ?? this.summary,
    startDt: startDt ?? this.startDt,
    endDt: endDt ?? this.endDt,
    isAllDay: isAllDay ?? this.isAllDay,
    description: description.present ? description.value : this.description,
    location: location.present ? location.value : this.location,
    rrule: rrule.present ? rrule.value : this.rrule,
    exdates: exdates.present ? exdates.value : this.exdates,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    syncId: syncId.present ? syncId.value : this.syncId,
    icsUid: icsUid.present ? icsUid.value : this.icsUid,
    serverRev: serverRev ?? this.serverRev,
  );
  Event copyWithCompanion(EventsCompanion data) {
    return Event(
      id: data.id.present ? data.id.value : this.id,
      calendarId: data.calendarId.present
          ? data.calendarId.value
          : this.calendarId,
      summary: data.summary.present ? data.summary.value : this.summary,
      startDt: data.startDt.present ? data.startDt.value : this.startDt,
      endDt: data.endDt.present ? data.endDt.value : this.endDt,
      isAllDay: data.isAllDay.present ? data.isAllDay.value : this.isAllDay,
      description: data.description.present
          ? data.description.value
          : this.description,
      location: data.location.present ? data.location.value : this.location,
      rrule: data.rrule.present ? data.rrule.value : this.rrule,
      exdates: data.exdates.present ? data.exdates.value : this.exdates,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      syncId: data.syncId.present ? data.syncId.value : this.syncId,
      icsUid: data.icsUid.present ? data.icsUid.value : this.icsUid,
      serverRev: data.serverRev.present ? data.serverRev.value : this.serverRev,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Event(')
          ..write('id: $id, ')
          ..write('calendarId: $calendarId, ')
          ..write('summary: $summary, ')
          ..write('startDt: $startDt, ')
          ..write('endDt: $endDt, ')
          ..write('isAllDay: $isAllDay, ')
          ..write('description: $description, ')
          ..write('location: $location, ')
          ..write('rrule: $rrule, ')
          ..write('exdates: $exdates, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('syncId: $syncId, ')
          ..write('icsUid: $icsUid, ')
          ..write('serverRev: $serverRev')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    calendarId,
    summary,
    startDt,
    endDt,
    isAllDay,
    description,
    location,
    rrule,
    exdates,
    deletedAt,
    createdAt,
    updatedAt,
    syncId,
    icsUid,
    serverRev,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Event &&
          other.id == this.id &&
          other.calendarId == this.calendarId &&
          other.summary == this.summary &&
          other.startDt == this.startDt &&
          other.endDt == this.endDt &&
          other.isAllDay == this.isAllDay &&
          other.description == this.description &&
          other.location == this.location &&
          other.rrule == this.rrule &&
          other.exdates == this.exdates &&
          other.deletedAt == this.deletedAt &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.syncId == this.syncId &&
          other.icsUid == this.icsUid &&
          other.serverRev == this.serverRev);
}

class EventsCompanion extends UpdateCompanion<Event> {
  final Value<int> id;
  final Value<int> calendarId;
  final Value<String> summary;
  final Value<DateTime> startDt;
  final Value<DateTime> endDt;
  final Value<bool> isAllDay;
  final Value<String?> description;
  final Value<String?> location;
  final Value<String?> rrule;
  final Value<String?> exdates;
  final Value<DateTime?> deletedAt;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<String?> syncId;
  final Value<String?> icsUid;
  final Value<int> serverRev;
  const EventsCompanion({
    this.id = const Value.absent(),
    this.calendarId = const Value.absent(),
    this.summary = const Value.absent(),
    this.startDt = const Value.absent(),
    this.endDt = const Value.absent(),
    this.isAllDay = const Value.absent(),
    this.description = const Value.absent(),
    this.location = const Value.absent(),
    this.rrule = const Value.absent(),
    this.exdates = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.syncId = const Value.absent(),
    this.icsUid = const Value.absent(),
    this.serverRev = const Value.absent(),
  });
  EventsCompanion.insert({
    this.id = const Value.absent(),
    required int calendarId,
    required String summary,
    required DateTime startDt,
    required DateTime endDt,
    this.isAllDay = const Value.absent(),
    this.description = const Value.absent(),
    this.location = const Value.absent(),
    this.rrule = const Value.absent(),
    this.exdates = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.syncId = const Value.absent(),
    this.icsUid = const Value.absent(),
    this.serverRev = const Value.absent(),
  }) : calendarId = Value(calendarId),
       summary = Value(summary),
       startDt = Value(startDt),
       endDt = Value(endDt);
  static Insertable<Event> custom({
    Expression<int>? id,
    Expression<int>? calendarId,
    Expression<String>? summary,
    Expression<DateTime>? startDt,
    Expression<DateTime>? endDt,
    Expression<bool>? isAllDay,
    Expression<String>? description,
    Expression<String>? location,
    Expression<String>? rrule,
    Expression<String>? exdates,
    Expression<DateTime>? deletedAt,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<String>? syncId,
    Expression<String>? icsUid,
    Expression<int>? serverRev,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (calendarId != null) 'calendar_id': calendarId,
      if (summary != null) 'summary': summary,
      if (startDt != null) 'start_dt': startDt,
      if (endDt != null) 'end_dt': endDt,
      if (isAllDay != null) 'is_all_day': isAllDay,
      if (description != null) 'description': description,
      if (location != null) 'location': location,
      if (rrule != null) 'rrule': rrule,
      if (exdates != null) 'exdates': exdates,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (syncId != null) 'sync_id': syncId,
      if (icsUid != null) 'ics_uid': icsUid,
      if (serverRev != null) 'server_rev': serverRev,
    });
  }

  EventsCompanion copyWith({
    Value<int>? id,
    Value<int>? calendarId,
    Value<String>? summary,
    Value<DateTime>? startDt,
    Value<DateTime>? endDt,
    Value<bool>? isAllDay,
    Value<String?>? description,
    Value<String?>? location,
    Value<String?>? rrule,
    Value<String?>? exdates,
    Value<DateTime?>? deletedAt,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<String?>? syncId,
    Value<String?>? icsUid,
    Value<int>? serverRev,
  }) {
    return EventsCompanion(
      id: id ?? this.id,
      calendarId: calendarId ?? this.calendarId,
      summary: summary ?? this.summary,
      startDt: startDt ?? this.startDt,
      endDt: endDt ?? this.endDt,
      isAllDay: isAllDay ?? this.isAllDay,
      description: description ?? this.description,
      location: location ?? this.location,
      rrule: rrule ?? this.rrule,
      exdates: exdates ?? this.exdates,
      deletedAt: deletedAt ?? this.deletedAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncId: syncId ?? this.syncId,
      icsUid: icsUid ?? this.icsUid,
      serverRev: serverRev ?? this.serverRev,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (calendarId.present) {
      map['calendar_id'] = Variable<int>(calendarId.value);
    }
    if (summary.present) {
      map['summary'] = Variable<String>(summary.value);
    }
    if (startDt.present) {
      map['start_dt'] = Variable<DateTime>(startDt.value);
    }
    if (endDt.present) {
      map['end_dt'] = Variable<DateTime>(endDt.value);
    }
    if (isAllDay.present) {
      map['is_all_day'] = Variable<bool>(isAllDay.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (location.present) {
      map['location'] = Variable<String>(location.value);
    }
    if (rrule.present) {
      map['rrule'] = Variable<String>(rrule.value);
    }
    if (exdates.present) {
      map['exdates'] = Variable<String>(exdates.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (syncId.present) {
      map['sync_id'] = Variable<String>(syncId.value);
    }
    if (icsUid.present) {
      map['ics_uid'] = Variable<String>(icsUid.value);
    }
    if (serverRev.present) {
      map['server_rev'] = Variable<int>(serverRev.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('EventsCompanion(')
          ..write('id: $id, ')
          ..write('calendarId: $calendarId, ')
          ..write('summary: $summary, ')
          ..write('startDt: $startDt, ')
          ..write('endDt: $endDt, ')
          ..write('isAllDay: $isAllDay, ')
          ..write('description: $description, ')
          ..write('location: $location, ')
          ..write('rrule: $rrule, ')
          ..write('exdates: $exdates, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('syncId: $syncId, ')
          ..write('icsUid: $icsUid, ')
          ..write('serverRev: $serverRev')
          ..write(')'))
        .toString();
  }
}

class $TodosTable extends Todos with TableInfo<$TodosTable, Todo> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TodosTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _calendarIdMeta = const VerificationMeta(
    'calendarId',
  );
  @override
  late final GeneratedColumn<int> calendarId = GeneratedColumn<int>(
    'calendar_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES calendars (id)',
    ),
  );
  static const VerificationMeta _summaryMeta = const VerificationMeta(
    'summary',
  );
  @override
  late final GeneratedColumn<String> summary = GeneratedColumn<String>(
    'summary',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dueDateMeta = const VerificationMeta(
    'dueDate',
  );
  @override
  late final GeneratedColumn<DateTime> dueDate = GeneratedColumn<DateTime>(
    'due_date',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dueHasTimeMeta = const VerificationMeta(
    'dueHasTime',
  );
  @override
  late final GeneratedColumn<bool> dueHasTime = GeneratedColumn<bool>(
    'due_has_time',
    aliasedName,
    true,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("due_has_time" IN (0, 1))',
    ),
  );
  static const VerificationMeta _completionReversibleUntilMeta =
      const VerificationMeta('completionReversibleUntil');
  @override
  late final GeneratedColumn<DateTime> completionReversibleUntil =
      GeneratedColumn<DateTime>(
        'completion_reversible_until',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _startDateMeta = const VerificationMeta(
    'startDate',
  );
  @override
  late final GeneratedColumn<DateTime> startDate = GeneratedColumn<DateTime>(
    'start_date',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _priorityMeta = const VerificationMeta(
    'priority',
  );
  @override
  late final GeneratedColumn<int> priority = GeneratedColumn<int>(
    'priority',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('NEEDS-ACTION'),
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _rruleMeta = const VerificationMeta('rrule');
  @override
  late final GeneratedColumn<String> rrule = GeneratedColumn<String>(
    'rrule',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _recurrenceAnchorSourceMeta =
      const VerificationMeta('recurrenceAnchorSource');
  @override
  late final GeneratedColumn<String> recurrenceAnchorSource =
      GeneratedColumn<String>(
        'recurrence_anchor_source',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _recurrenceValueTypeMeta =
      const VerificationMeta('recurrenceValueType');
  @override
  late final GeneratedColumn<String> recurrenceValueType =
      GeneratedColumn<String>(
        'recurrence_value_type',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _recurrenceAnchorValueMeta =
      const VerificationMeta('recurrenceAnchorValue');
  @override
  late final GeneratedColumn<String> recurrenceAnchorValue =
      GeneratedColumn<String>(
        'recurrence_anchor_value',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _recurrenceTimeZoneMeta =
      const VerificationMeta('recurrenceTimeZone');
  @override
  late final GeneratedColumn<String> recurrenceTimeZone =
      GeneratedColumn<String>(
        'recurrence_time_zone',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _recurrenceRuleMeta = const VerificationMeta(
    'recurrenceRule',
  );
  @override
  late final GeneratedColumn<String> recurrenceRule = GeneratedColumn<String>(
    'recurrence_rule',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _recurrenceLegacyStateMeta =
      const VerificationMeta('recurrenceLegacyState');
  @override
  late final GeneratedColumn<String> recurrenceLegacyState =
      GeneratedColumn<String>(
        'recurrence_legacy_state',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _recurrenceEvidenceMeta =
      const VerificationMeta('recurrenceEvidence');
  @override
  late final GeneratedColumn<String> recurrenceEvidence =
      GeneratedColumn<String>(
        'recurrence_evidence',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _recurrenceRevisionMeta =
      const VerificationMeta('recurrenceRevision');
  @override
  late final GeneratedColumn<int> recurrenceRevision = GeneratedColumn<int>(
    'recurrence_revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _completedAtMeta = const VerificationMeta(
    'completedAt',
  );
  @override
  late final GeneratedColumn<DateTime> completedAt = GeneratedColumn<DateTime>(
    'completed_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _percentCompleteMeta = const VerificationMeta(
    'percentComplete',
  );
  @override
  late final GeneratedColumn<int> percentComplete = GeneratedColumn<int>(
    'percent_complete',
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
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _parentIdMeta = const VerificationMeta(
    'parentId',
  );
  @override
  late final GeneratedColumn<int> parentId = GeneratedColumn<int>(
    'parent_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _syncIdMeta = const VerificationMeta('syncId');
  @override
  late final GeneratedColumn<String> syncId = GeneratedColumn<String>(
    'sync_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _icsUidMeta = const VerificationMeta('icsUid');
  @override
  late final GeneratedColumn<String> icsUid = GeneratedColumn<String>(
    'ics_uid',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _serverRevMeta = const VerificationMeta(
    'serverRev',
  );
  @override
  late final GeneratedColumn<int> serverRev = GeneratedColumn<int>(
    'server_rev',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    calendarId,
    summary,
    dueDate,
    dueHasTime,
    completionReversibleUntil,
    startDate,
    priority,
    status,
    description,
    rrule,
    recurrenceAnchorSource,
    recurrenceValueType,
    recurrenceAnchorValue,
    recurrenceTimeZone,
    recurrenceRule,
    recurrenceLegacyState,
    recurrenceEvidence,
    recurrenceRevision,
    completedAt,
    percentComplete,
    createdAt,
    updatedAt,
    deletedAt,
    sortOrder,
    parentId,
    syncId,
    icsUid,
    serverRev,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'todos';
  @override
  VerificationContext validateIntegrity(
    Insertable<Todo> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('calendar_id')) {
      context.handle(
        _calendarIdMeta,
        calendarId.isAcceptableOrUnknown(data['calendar_id']!, _calendarIdMeta),
      );
    } else if (isInserting) {
      context.missing(_calendarIdMeta);
    }
    if (data.containsKey('summary')) {
      context.handle(
        _summaryMeta,
        summary.isAcceptableOrUnknown(data['summary']!, _summaryMeta),
      );
    } else if (isInserting) {
      context.missing(_summaryMeta);
    }
    if (data.containsKey('due_date')) {
      context.handle(
        _dueDateMeta,
        dueDate.isAcceptableOrUnknown(data['due_date']!, _dueDateMeta),
      );
    }
    if (data.containsKey('due_has_time')) {
      context.handle(
        _dueHasTimeMeta,
        dueHasTime.isAcceptableOrUnknown(
          data['due_has_time']!,
          _dueHasTimeMeta,
        ),
      );
    }
    if (data.containsKey('completion_reversible_until')) {
      context.handle(
        _completionReversibleUntilMeta,
        completionReversibleUntil.isAcceptableOrUnknown(
          data['completion_reversible_until']!,
          _completionReversibleUntilMeta,
        ),
      );
    }
    if (data.containsKey('start_date')) {
      context.handle(
        _startDateMeta,
        startDate.isAcceptableOrUnknown(data['start_date']!, _startDateMeta),
      );
    }
    if (data.containsKey('priority')) {
      context.handle(
        _priorityMeta,
        priority.isAcceptableOrUnknown(data['priority']!, _priorityMeta),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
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
    if (data.containsKey('rrule')) {
      context.handle(
        _rruleMeta,
        rrule.isAcceptableOrUnknown(data['rrule']!, _rruleMeta),
      );
    }
    if (data.containsKey('recurrence_anchor_source')) {
      context.handle(
        _recurrenceAnchorSourceMeta,
        recurrenceAnchorSource.isAcceptableOrUnknown(
          data['recurrence_anchor_source']!,
          _recurrenceAnchorSourceMeta,
        ),
      );
    }
    if (data.containsKey('recurrence_value_type')) {
      context.handle(
        _recurrenceValueTypeMeta,
        recurrenceValueType.isAcceptableOrUnknown(
          data['recurrence_value_type']!,
          _recurrenceValueTypeMeta,
        ),
      );
    }
    if (data.containsKey('recurrence_anchor_value')) {
      context.handle(
        _recurrenceAnchorValueMeta,
        recurrenceAnchorValue.isAcceptableOrUnknown(
          data['recurrence_anchor_value']!,
          _recurrenceAnchorValueMeta,
        ),
      );
    }
    if (data.containsKey('recurrence_time_zone')) {
      context.handle(
        _recurrenceTimeZoneMeta,
        recurrenceTimeZone.isAcceptableOrUnknown(
          data['recurrence_time_zone']!,
          _recurrenceTimeZoneMeta,
        ),
      );
    }
    if (data.containsKey('recurrence_rule')) {
      context.handle(
        _recurrenceRuleMeta,
        recurrenceRule.isAcceptableOrUnknown(
          data['recurrence_rule']!,
          _recurrenceRuleMeta,
        ),
      );
    }
    if (data.containsKey('recurrence_legacy_state')) {
      context.handle(
        _recurrenceLegacyStateMeta,
        recurrenceLegacyState.isAcceptableOrUnknown(
          data['recurrence_legacy_state']!,
          _recurrenceLegacyStateMeta,
        ),
      );
    }
    if (data.containsKey('recurrence_evidence')) {
      context.handle(
        _recurrenceEvidenceMeta,
        recurrenceEvidence.isAcceptableOrUnknown(
          data['recurrence_evidence']!,
          _recurrenceEvidenceMeta,
        ),
      );
    }
    if (data.containsKey('recurrence_revision')) {
      context.handle(
        _recurrenceRevisionMeta,
        recurrenceRevision.isAcceptableOrUnknown(
          data['recurrence_revision']!,
          _recurrenceRevisionMeta,
        ),
      );
    }
    if (data.containsKey('completed_at')) {
      context.handle(
        _completedAtMeta,
        completedAt.isAcceptableOrUnknown(
          data['completed_at']!,
          _completedAtMeta,
        ),
      );
    }
    if (data.containsKey('percent_complete')) {
      context.handle(
        _percentCompleteMeta,
        percentComplete.isAcceptableOrUnknown(
          data['percent_complete']!,
          _percentCompleteMeta,
        ),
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
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    }
    if (data.containsKey('parent_id')) {
      context.handle(
        _parentIdMeta,
        parentId.isAcceptableOrUnknown(data['parent_id']!, _parentIdMeta),
      );
    }
    if (data.containsKey('sync_id')) {
      context.handle(
        _syncIdMeta,
        syncId.isAcceptableOrUnknown(data['sync_id']!, _syncIdMeta),
      );
    }
    if (data.containsKey('ics_uid')) {
      context.handle(
        _icsUidMeta,
        icsUid.isAcceptableOrUnknown(data['ics_uid']!, _icsUidMeta),
      );
    }
    if (data.containsKey('server_rev')) {
      context.handle(
        _serverRevMeta,
        serverRev.isAcceptableOrUnknown(data['server_rev']!, _serverRevMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Todo map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Todo(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      calendarId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}calendar_id'],
      )!,
      summary: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}summary'],
      )!,
      dueDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}due_date'],
      ),
      dueHasTime: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}due_has_time'],
      ),
      completionReversibleUntil: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}completion_reversible_until'],
      ),
      startDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}start_date'],
      ),
      priority: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}priority'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      ),
      rrule: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}rrule'],
      ),
      recurrenceAnchorSource: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}recurrence_anchor_source'],
      ),
      recurrenceValueType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}recurrence_value_type'],
      ),
      recurrenceAnchorValue: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}recurrence_anchor_value'],
      ),
      recurrenceTimeZone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}recurrence_time_zone'],
      ),
      recurrenceRule: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}recurrence_rule'],
      ),
      recurrenceLegacyState: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}recurrence_legacy_state'],
      ),
      recurrenceEvidence: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}recurrence_evidence'],
      ),
      recurrenceRevision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}recurrence_revision'],
      )!,
      completedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}completed_at'],
      ),
      percentComplete: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}percent_complete'],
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
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
      parentId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}parent_id'],
      ),
      syncId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_id'],
      ),
      icsUid: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}ics_uid'],
      ),
      serverRev: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}server_rev'],
      )!,
    );
  }

  @override
  $TodosTable createAlias(String alias) {
    return $TodosTable(attachedDatabase, alias);
  }
}

class Todo extends DataClass implements Insertable<Todo> {
  final int id;
  final int calendarId;
  final String summary;
  final DateTime? dueDate;

  /// R9.1 §23: whether [dueDate] means a calendar day or a moment in the day.
  ///
  /// Stored explicitly because a midnight value cannot tell the two apart —
  /// a deadline the user set for "today" and one they set for "today at 00:00"
  /// were written identically. Null on legacy rows; the readers fall back to
  /// the old midnight test until the next write stamps it.
  final bool? dueHasTime;

  /// Until when cancelling this completion restores the allocations it
  /// released (§8.4: about 5 seconds). Null means the window is closed.
  final DateTime? completionReversibleUntil;
  final DateTime? startDate;
  final int priority;
  final String status;
  final String? description;
  final String? rrule;
  final String? recurrenceAnchorSource;
  final String? recurrenceValueType;
  final String? recurrenceAnchorValue;
  final String? recurrenceTimeZone;
  final String? recurrenceRule;
  final String? recurrenceLegacyState;
  final String? recurrenceEvidence;
  final int recurrenceRevision;
  final DateTime? completedAt;
  final int percentComplete;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final int sortOrder;
  final int? parentId;
  final String? syncId;
  final String? icsUid;
  final int serverRev;
  const Todo({
    required this.id,
    required this.calendarId,
    required this.summary,
    this.dueDate,
    this.dueHasTime,
    this.completionReversibleUntil,
    this.startDate,
    required this.priority,
    required this.status,
    this.description,
    this.rrule,
    this.recurrenceAnchorSource,
    this.recurrenceValueType,
    this.recurrenceAnchorValue,
    this.recurrenceTimeZone,
    this.recurrenceRule,
    this.recurrenceLegacyState,
    this.recurrenceEvidence,
    required this.recurrenceRevision,
    this.completedAt,
    required this.percentComplete,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    required this.sortOrder,
    this.parentId,
    this.syncId,
    this.icsUid,
    required this.serverRev,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['calendar_id'] = Variable<int>(calendarId);
    map['summary'] = Variable<String>(summary);
    if (!nullToAbsent || dueDate != null) {
      map['due_date'] = Variable<DateTime>(dueDate);
    }
    if (!nullToAbsent || dueHasTime != null) {
      map['due_has_time'] = Variable<bool>(dueHasTime);
    }
    if (!nullToAbsent || completionReversibleUntil != null) {
      map['completion_reversible_until'] = Variable<DateTime>(
        completionReversibleUntil,
      );
    }
    if (!nullToAbsent || startDate != null) {
      map['start_date'] = Variable<DateTime>(startDate);
    }
    map['priority'] = Variable<int>(priority);
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    if (!nullToAbsent || rrule != null) {
      map['rrule'] = Variable<String>(rrule);
    }
    if (!nullToAbsent || recurrenceAnchorSource != null) {
      map['recurrence_anchor_source'] = Variable<String>(
        recurrenceAnchorSource,
      );
    }
    if (!nullToAbsent || recurrenceValueType != null) {
      map['recurrence_value_type'] = Variable<String>(recurrenceValueType);
    }
    if (!nullToAbsent || recurrenceAnchorValue != null) {
      map['recurrence_anchor_value'] = Variable<String>(recurrenceAnchorValue);
    }
    if (!nullToAbsent || recurrenceTimeZone != null) {
      map['recurrence_time_zone'] = Variable<String>(recurrenceTimeZone);
    }
    if (!nullToAbsent || recurrenceRule != null) {
      map['recurrence_rule'] = Variable<String>(recurrenceRule);
    }
    if (!nullToAbsent || recurrenceLegacyState != null) {
      map['recurrence_legacy_state'] = Variable<String>(recurrenceLegacyState);
    }
    if (!nullToAbsent || recurrenceEvidence != null) {
      map['recurrence_evidence'] = Variable<String>(recurrenceEvidence);
    }
    map['recurrence_revision'] = Variable<int>(recurrenceRevision);
    if (!nullToAbsent || completedAt != null) {
      map['completed_at'] = Variable<DateTime>(completedAt);
    }
    map['percent_complete'] = Variable<int>(percentComplete);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    map['sort_order'] = Variable<int>(sortOrder);
    if (!nullToAbsent || parentId != null) {
      map['parent_id'] = Variable<int>(parentId);
    }
    if (!nullToAbsent || syncId != null) {
      map['sync_id'] = Variable<String>(syncId);
    }
    if (!nullToAbsent || icsUid != null) {
      map['ics_uid'] = Variable<String>(icsUid);
    }
    map['server_rev'] = Variable<int>(serverRev);
    return map;
  }

  TodosCompanion toCompanion(bool nullToAbsent) {
    return TodosCompanion(
      id: Value(id),
      calendarId: Value(calendarId),
      summary: Value(summary),
      dueDate: dueDate == null && nullToAbsent
          ? const Value.absent()
          : Value(dueDate),
      dueHasTime: dueHasTime == null && nullToAbsent
          ? const Value.absent()
          : Value(dueHasTime),
      completionReversibleUntil:
          completionReversibleUntil == null && nullToAbsent
          ? const Value.absent()
          : Value(completionReversibleUntil),
      startDate: startDate == null && nullToAbsent
          ? const Value.absent()
          : Value(startDate),
      priority: Value(priority),
      status: Value(status),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      rrule: rrule == null && nullToAbsent
          ? const Value.absent()
          : Value(rrule),
      recurrenceAnchorSource: recurrenceAnchorSource == null && nullToAbsent
          ? const Value.absent()
          : Value(recurrenceAnchorSource),
      recurrenceValueType: recurrenceValueType == null && nullToAbsent
          ? const Value.absent()
          : Value(recurrenceValueType),
      recurrenceAnchorValue: recurrenceAnchorValue == null && nullToAbsent
          ? const Value.absent()
          : Value(recurrenceAnchorValue),
      recurrenceTimeZone: recurrenceTimeZone == null && nullToAbsent
          ? const Value.absent()
          : Value(recurrenceTimeZone),
      recurrenceRule: recurrenceRule == null && nullToAbsent
          ? const Value.absent()
          : Value(recurrenceRule),
      recurrenceLegacyState: recurrenceLegacyState == null && nullToAbsent
          ? const Value.absent()
          : Value(recurrenceLegacyState),
      recurrenceEvidence: recurrenceEvidence == null && nullToAbsent
          ? const Value.absent()
          : Value(recurrenceEvidence),
      recurrenceRevision: Value(recurrenceRevision),
      completedAt: completedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(completedAt),
      percentComplete: Value(percentComplete),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      sortOrder: Value(sortOrder),
      parentId: parentId == null && nullToAbsent
          ? const Value.absent()
          : Value(parentId),
      syncId: syncId == null && nullToAbsent
          ? const Value.absent()
          : Value(syncId),
      icsUid: icsUid == null && nullToAbsent
          ? const Value.absent()
          : Value(icsUid),
      serverRev: Value(serverRev),
    );
  }

  factory Todo.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Todo(
      id: serializer.fromJson<int>(json['id']),
      calendarId: serializer.fromJson<int>(json['calendarId']),
      summary: serializer.fromJson<String>(json['summary']),
      dueDate: serializer.fromJson<DateTime?>(json['dueDate']),
      dueHasTime: serializer.fromJson<bool?>(json['dueHasTime']),
      completionReversibleUntil: serializer.fromJson<DateTime?>(
        json['completionReversibleUntil'],
      ),
      startDate: serializer.fromJson<DateTime?>(json['startDate']),
      priority: serializer.fromJson<int>(json['priority']),
      status: serializer.fromJson<String>(json['status']),
      description: serializer.fromJson<String?>(json['description']),
      rrule: serializer.fromJson<String?>(json['rrule']),
      recurrenceAnchorSource: serializer.fromJson<String?>(
        json['recurrenceAnchorSource'],
      ),
      recurrenceValueType: serializer.fromJson<String?>(
        json['recurrenceValueType'],
      ),
      recurrenceAnchorValue: serializer.fromJson<String?>(
        json['recurrenceAnchorValue'],
      ),
      recurrenceTimeZone: serializer.fromJson<String?>(
        json['recurrenceTimeZone'],
      ),
      recurrenceRule: serializer.fromJson<String?>(json['recurrenceRule']),
      recurrenceLegacyState: serializer.fromJson<String?>(
        json['recurrenceLegacyState'],
      ),
      recurrenceEvidence: serializer.fromJson<String?>(
        json['recurrenceEvidence'],
      ),
      recurrenceRevision: serializer.fromJson<int>(json['recurrenceRevision']),
      completedAt: serializer.fromJson<DateTime?>(json['completedAt']),
      percentComplete: serializer.fromJson<int>(json['percentComplete']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      parentId: serializer.fromJson<int?>(json['parentId']),
      syncId: serializer.fromJson<String?>(json['syncId']),
      icsUid: serializer.fromJson<String?>(json['icsUid']),
      serverRev: serializer.fromJson<int>(json['serverRev']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'calendarId': serializer.toJson<int>(calendarId),
      'summary': serializer.toJson<String>(summary),
      'dueDate': serializer.toJson<DateTime?>(dueDate),
      'dueHasTime': serializer.toJson<bool?>(dueHasTime),
      'completionReversibleUntil': serializer.toJson<DateTime?>(
        completionReversibleUntil,
      ),
      'startDate': serializer.toJson<DateTime?>(startDate),
      'priority': serializer.toJson<int>(priority),
      'status': serializer.toJson<String>(status),
      'description': serializer.toJson<String?>(description),
      'rrule': serializer.toJson<String?>(rrule),
      'recurrenceAnchorSource': serializer.toJson<String?>(
        recurrenceAnchorSource,
      ),
      'recurrenceValueType': serializer.toJson<String?>(recurrenceValueType),
      'recurrenceAnchorValue': serializer.toJson<String?>(
        recurrenceAnchorValue,
      ),
      'recurrenceTimeZone': serializer.toJson<String?>(recurrenceTimeZone),
      'recurrenceRule': serializer.toJson<String?>(recurrenceRule),
      'recurrenceLegacyState': serializer.toJson<String?>(
        recurrenceLegacyState,
      ),
      'recurrenceEvidence': serializer.toJson<String?>(recurrenceEvidence),
      'recurrenceRevision': serializer.toJson<int>(recurrenceRevision),
      'completedAt': serializer.toJson<DateTime?>(completedAt),
      'percentComplete': serializer.toJson<int>(percentComplete),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'parentId': serializer.toJson<int?>(parentId),
      'syncId': serializer.toJson<String?>(syncId),
      'icsUid': serializer.toJson<String?>(icsUid),
      'serverRev': serializer.toJson<int>(serverRev),
    };
  }

  Todo copyWith({
    int? id,
    int? calendarId,
    String? summary,
    Value<DateTime?> dueDate = const Value.absent(),
    Value<bool?> dueHasTime = const Value.absent(),
    Value<DateTime?> completionReversibleUntil = const Value.absent(),
    Value<DateTime?> startDate = const Value.absent(),
    int? priority,
    String? status,
    Value<String?> description = const Value.absent(),
    Value<String?> rrule = const Value.absent(),
    Value<String?> recurrenceAnchorSource = const Value.absent(),
    Value<String?> recurrenceValueType = const Value.absent(),
    Value<String?> recurrenceAnchorValue = const Value.absent(),
    Value<String?> recurrenceTimeZone = const Value.absent(),
    Value<String?> recurrenceRule = const Value.absent(),
    Value<String?> recurrenceLegacyState = const Value.absent(),
    Value<String?> recurrenceEvidence = const Value.absent(),
    int? recurrenceRevision,
    Value<DateTime?> completedAt = const Value.absent(),
    int? percentComplete,
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
    int? sortOrder,
    Value<int?> parentId = const Value.absent(),
    Value<String?> syncId = const Value.absent(),
    Value<String?> icsUid = const Value.absent(),
    int? serverRev,
  }) => Todo(
    id: id ?? this.id,
    calendarId: calendarId ?? this.calendarId,
    summary: summary ?? this.summary,
    dueDate: dueDate.present ? dueDate.value : this.dueDate,
    dueHasTime: dueHasTime.present ? dueHasTime.value : this.dueHasTime,
    completionReversibleUntil: completionReversibleUntil.present
        ? completionReversibleUntil.value
        : this.completionReversibleUntil,
    startDate: startDate.present ? startDate.value : this.startDate,
    priority: priority ?? this.priority,
    status: status ?? this.status,
    description: description.present ? description.value : this.description,
    rrule: rrule.present ? rrule.value : this.rrule,
    recurrenceAnchorSource: recurrenceAnchorSource.present
        ? recurrenceAnchorSource.value
        : this.recurrenceAnchorSource,
    recurrenceValueType: recurrenceValueType.present
        ? recurrenceValueType.value
        : this.recurrenceValueType,
    recurrenceAnchorValue: recurrenceAnchorValue.present
        ? recurrenceAnchorValue.value
        : this.recurrenceAnchorValue,
    recurrenceTimeZone: recurrenceTimeZone.present
        ? recurrenceTimeZone.value
        : this.recurrenceTimeZone,
    recurrenceRule: recurrenceRule.present
        ? recurrenceRule.value
        : this.recurrenceRule,
    recurrenceLegacyState: recurrenceLegacyState.present
        ? recurrenceLegacyState.value
        : this.recurrenceLegacyState,
    recurrenceEvidence: recurrenceEvidence.present
        ? recurrenceEvidence.value
        : this.recurrenceEvidence,
    recurrenceRevision: recurrenceRevision ?? this.recurrenceRevision,
    completedAt: completedAt.present ? completedAt.value : this.completedAt,
    percentComplete: percentComplete ?? this.percentComplete,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    sortOrder: sortOrder ?? this.sortOrder,
    parentId: parentId.present ? parentId.value : this.parentId,
    syncId: syncId.present ? syncId.value : this.syncId,
    icsUid: icsUid.present ? icsUid.value : this.icsUid,
    serverRev: serverRev ?? this.serverRev,
  );
  Todo copyWithCompanion(TodosCompanion data) {
    return Todo(
      id: data.id.present ? data.id.value : this.id,
      calendarId: data.calendarId.present
          ? data.calendarId.value
          : this.calendarId,
      summary: data.summary.present ? data.summary.value : this.summary,
      dueDate: data.dueDate.present ? data.dueDate.value : this.dueDate,
      dueHasTime: data.dueHasTime.present
          ? data.dueHasTime.value
          : this.dueHasTime,
      completionReversibleUntil: data.completionReversibleUntil.present
          ? data.completionReversibleUntil.value
          : this.completionReversibleUntil,
      startDate: data.startDate.present ? data.startDate.value : this.startDate,
      priority: data.priority.present ? data.priority.value : this.priority,
      status: data.status.present ? data.status.value : this.status,
      description: data.description.present
          ? data.description.value
          : this.description,
      rrule: data.rrule.present ? data.rrule.value : this.rrule,
      recurrenceAnchorSource: data.recurrenceAnchorSource.present
          ? data.recurrenceAnchorSource.value
          : this.recurrenceAnchorSource,
      recurrenceValueType: data.recurrenceValueType.present
          ? data.recurrenceValueType.value
          : this.recurrenceValueType,
      recurrenceAnchorValue: data.recurrenceAnchorValue.present
          ? data.recurrenceAnchorValue.value
          : this.recurrenceAnchorValue,
      recurrenceTimeZone: data.recurrenceTimeZone.present
          ? data.recurrenceTimeZone.value
          : this.recurrenceTimeZone,
      recurrenceRule: data.recurrenceRule.present
          ? data.recurrenceRule.value
          : this.recurrenceRule,
      recurrenceLegacyState: data.recurrenceLegacyState.present
          ? data.recurrenceLegacyState.value
          : this.recurrenceLegacyState,
      recurrenceEvidence: data.recurrenceEvidence.present
          ? data.recurrenceEvidence.value
          : this.recurrenceEvidence,
      recurrenceRevision: data.recurrenceRevision.present
          ? data.recurrenceRevision.value
          : this.recurrenceRevision,
      completedAt: data.completedAt.present
          ? data.completedAt.value
          : this.completedAt,
      percentComplete: data.percentComplete.present
          ? data.percentComplete.value
          : this.percentComplete,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      parentId: data.parentId.present ? data.parentId.value : this.parentId,
      syncId: data.syncId.present ? data.syncId.value : this.syncId,
      icsUid: data.icsUid.present ? data.icsUid.value : this.icsUid,
      serverRev: data.serverRev.present ? data.serverRev.value : this.serverRev,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Todo(')
          ..write('id: $id, ')
          ..write('calendarId: $calendarId, ')
          ..write('summary: $summary, ')
          ..write('dueDate: $dueDate, ')
          ..write('dueHasTime: $dueHasTime, ')
          ..write('completionReversibleUntil: $completionReversibleUntil, ')
          ..write('startDate: $startDate, ')
          ..write('priority: $priority, ')
          ..write('status: $status, ')
          ..write('description: $description, ')
          ..write('rrule: $rrule, ')
          ..write('recurrenceAnchorSource: $recurrenceAnchorSource, ')
          ..write('recurrenceValueType: $recurrenceValueType, ')
          ..write('recurrenceAnchorValue: $recurrenceAnchorValue, ')
          ..write('recurrenceTimeZone: $recurrenceTimeZone, ')
          ..write('recurrenceRule: $recurrenceRule, ')
          ..write('recurrenceLegacyState: $recurrenceLegacyState, ')
          ..write('recurrenceEvidence: $recurrenceEvidence, ')
          ..write('recurrenceRevision: $recurrenceRevision, ')
          ..write('completedAt: $completedAt, ')
          ..write('percentComplete: $percentComplete, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('parentId: $parentId, ')
          ..write('syncId: $syncId, ')
          ..write('icsUid: $icsUid, ')
          ..write('serverRev: $serverRev')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    calendarId,
    summary,
    dueDate,
    dueHasTime,
    completionReversibleUntil,
    startDate,
    priority,
    status,
    description,
    rrule,
    recurrenceAnchorSource,
    recurrenceValueType,
    recurrenceAnchorValue,
    recurrenceTimeZone,
    recurrenceRule,
    recurrenceLegacyState,
    recurrenceEvidence,
    recurrenceRevision,
    completedAt,
    percentComplete,
    createdAt,
    updatedAt,
    deletedAt,
    sortOrder,
    parentId,
    syncId,
    icsUid,
    serverRev,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Todo &&
          other.id == this.id &&
          other.calendarId == this.calendarId &&
          other.summary == this.summary &&
          other.dueDate == this.dueDate &&
          other.dueHasTime == this.dueHasTime &&
          other.completionReversibleUntil == this.completionReversibleUntil &&
          other.startDate == this.startDate &&
          other.priority == this.priority &&
          other.status == this.status &&
          other.description == this.description &&
          other.rrule == this.rrule &&
          other.recurrenceAnchorSource == this.recurrenceAnchorSource &&
          other.recurrenceValueType == this.recurrenceValueType &&
          other.recurrenceAnchorValue == this.recurrenceAnchorValue &&
          other.recurrenceTimeZone == this.recurrenceTimeZone &&
          other.recurrenceRule == this.recurrenceRule &&
          other.recurrenceLegacyState == this.recurrenceLegacyState &&
          other.recurrenceEvidence == this.recurrenceEvidence &&
          other.recurrenceRevision == this.recurrenceRevision &&
          other.completedAt == this.completedAt &&
          other.percentComplete == this.percentComplete &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.sortOrder == this.sortOrder &&
          other.parentId == this.parentId &&
          other.syncId == this.syncId &&
          other.icsUid == this.icsUid &&
          other.serverRev == this.serverRev);
}

class TodosCompanion extends UpdateCompanion<Todo> {
  final Value<int> id;
  final Value<int> calendarId;
  final Value<String> summary;
  final Value<DateTime?> dueDate;
  final Value<bool?> dueHasTime;
  final Value<DateTime?> completionReversibleUntil;
  final Value<DateTime?> startDate;
  final Value<int> priority;
  final Value<String> status;
  final Value<String?> description;
  final Value<String?> rrule;
  final Value<String?> recurrenceAnchorSource;
  final Value<String?> recurrenceValueType;
  final Value<String?> recurrenceAnchorValue;
  final Value<String?> recurrenceTimeZone;
  final Value<String?> recurrenceRule;
  final Value<String?> recurrenceLegacyState;
  final Value<String?> recurrenceEvidence;
  final Value<int> recurrenceRevision;
  final Value<DateTime?> completedAt;
  final Value<int> percentComplete;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<int> sortOrder;
  final Value<int?> parentId;
  final Value<String?> syncId;
  final Value<String?> icsUid;
  final Value<int> serverRev;
  const TodosCompanion({
    this.id = const Value.absent(),
    this.calendarId = const Value.absent(),
    this.summary = const Value.absent(),
    this.dueDate = const Value.absent(),
    this.dueHasTime = const Value.absent(),
    this.completionReversibleUntil = const Value.absent(),
    this.startDate = const Value.absent(),
    this.priority = const Value.absent(),
    this.status = const Value.absent(),
    this.description = const Value.absent(),
    this.rrule = const Value.absent(),
    this.recurrenceAnchorSource = const Value.absent(),
    this.recurrenceValueType = const Value.absent(),
    this.recurrenceAnchorValue = const Value.absent(),
    this.recurrenceTimeZone = const Value.absent(),
    this.recurrenceRule = const Value.absent(),
    this.recurrenceLegacyState = const Value.absent(),
    this.recurrenceEvidence = const Value.absent(),
    this.recurrenceRevision = const Value.absent(),
    this.completedAt = const Value.absent(),
    this.percentComplete = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.parentId = const Value.absent(),
    this.syncId = const Value.absent(),
    this.icsUid = const Value.absent(),
    this.serverRev = const Value.absent(),
  });
  TodosCompanion.insert({
    this.id = const Value.absent(),
    required int calendarId,
    required String summary,
    this.dueDate = const Value.absent(),
    this.dueHasTime = const Value.absent(),
    this.completionReversibleUntil = const Value.absent(),
    this.startDate = const Value.absent(),
    this.priority = const Value.absent(),
    this.status = const Value.absent(),
    this.description = const Value.absent(),
    this.rrule = const Value.absent(),
    this.recurrenceAnchorSource = const Value.absent(),
    this.recurrenceValueType = const Value.absent(),
    this.recurrenceAnchorValue = const Value.absent(),
    this.recurrenceTimeZone = const Value.absent(),
    this.recurrenceRule = const Value.absent(),
    this.recurrenceLegacyState = const Value.absent(),
    this.recurrenceEvidence = const Value.absent(),
    this.recurrenceRevision = const Value.absent(),
    this.completedAt = const Value.absent(),
    this.percentComplete = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.parentId = const Value.absent(),
    this.syncId = const Value.absent(),
    this.icsUid = const Value.absent(),
    this.serverRev = const Value.absent(),
  }) : calendarId = Value(calendarId),
       summary = Value(summary);
  static Insertable<Todo> custom({
    Expression<int>? id,
    Expression<int>? calendarId,
    Expression<String>? summary,
    Expression<DateTime>? dueDate,
    Expression<bool>? dueHasTime,
    Expression<DateTime>? completionReversibleUntil,
    Expression<DateTime>? startDate,
    Expression<int>? priority,
    Expression<String>? status,
    Expression<String>? description,
    Expression<String>? rrule,
    Expression<String>? recurrenceAnchorSource,
    Expression<String>? recurrenceValueType,
    Expression<String>? recurrenceAnchorValue,
    Expression<String>? recurrenceTimeZone,
    Expression<String>? recurrenceRule,
    Expression<String>? recurrenceLegacyState,
    Expression<String>? recurrenceEvidence,
    Expression<int>? recurrenceRevision,
    Expression<DateTime>? completedAt,
    Expression<int>? percentComplete,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? deletedAt,
    Expression<int>? sortOrder,
    Expression<int>? parentId,
    Expression<String>? syncId,
    Expression<String>? icsUid,
    Expression<int>? serverRev,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (calendarId != null) 'calendar_id': calendarId,
      if (summary != null) 'summary': summary,
      if (dueDate != null) 'due_date': dueDate,
      if (dueHasTime != null) 'due_has_time': dueHasTime,
      if (completionReversibleUntil != null)
        'completion_reversible_until': completionReversibleUntil,
      if (startDate != null) 'start_date': startDate,
      if (priority != null) 'priority': priority,
      if (status != null) 'status': status,
      if (description != null) 'description': description,
      if (rrule != null) 'rrule': rrule,
      if (recurrenceAnchorSource != null)
        'recurrence_anchor_source': recurrenceAnchorSource,
      if (recurrenceValueType != null)
        'recurrence_value_type': recurrenceValueType,
      if (recurrenceAnchorValue != null)
        'recurrence_anchor_value': recurrenceAnchorValue,
      if (recurrenceTimeZone != null)
        'recurrence_time_zone': recurrenceTimeZone,
      if (recurrenceRule != null) 'recurrence_rule': recurrenceRule,
      if (recurrenceLegacyState != null)
        'recurrence_legacy_state': recurrenceLegacyState,
      if (recurrenceEvidence != null) 'recurrence_evidence': recurrenceEvidence,
      if (recurrenceRevision != null) 'recurrence_revision': recurrenceRevision,
      if (completedAt != null) 'completed_at': completedAt,
      if (percentComplete != null) 'percent_complete': percentComplete,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (parentId != null) 'parent_id': parentId,
      if (syncId != null) 'sync_id': syncId,
      if (icsUid != null) 'ics_uid': icsUid,
      if (serverRev != null) 'server_rev': serverRev,
    });
  }

  TodosCompanion copyWith({
    Value<int>? id,
    Value<int>? calendarId,
    Value<String>? summary,
    Value<DateTime?>? dueDate,
    Value<bool?>? dueHasTime,
    Value<DateTime?>? completionReversibleUntil,
    Value<DateTime?>? startDate,
    Value<int>? priority,
    Value<String>? status,
    Value<String?>? description,
    Value<String?>? rrule,
    Value<String?>? recurrenceAnchorSource,
    Value<String?>? recurrenceValueType,
    Value<String?>? recurrenceAnchorValue,
    Value<String?>? recurrenceTimeZone,
    Value<String?>? recurrenceRule,
    Value<String?>? recurrenceLegacyState,
    Value<String?>? recurrenceEvidence,
    Value<int>? recurrenceRevision,
    Value<DateTime?>? completedAt,
    Value<int>? percentComplete,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<int>? sortOrder,
    Value<int?>? parentId,
    Value<String?>? syncId,
    Value<String?>? icsUid,
    Value<int>? serverRev,
  }) {
    return TodosCompanion(
      id: id ?? this.id,
      calendarId: calendarId ?? this.calendarId,
      summary: summary ?? this.summary,
      dueDate: dueDate ?? this.dueDate,
      dueHasTime: dueHasTime ?? this.dueHasTime,
      completionReversibleUntil:
          completionReversibleUntil ?? this.completionReversibleUntil,
      startDate: startDate ?? this.startDate,
      priority: priority ?? this.priority,
      status: status ?? this.status,
      description: description ?? this.description,
      rrule: rrule ?? this.rrule,
      recurrenceAnchorSource:
          recurrenceAnchorSource ?? this.recurrenceAnchorSource,
      recurrenceValueType: recurrenceValueType ?? this.recurrenceValueType,
      recurrenceAnchorValue:
          recurrenceAnchorValue ?? this.recurrenceAnchorValue,
      recurrenceTimeZone: recurrenceTimeZone ?? this.recurrenceTimeZone,
      recurrenceRule: recurrenceRule ?? this.recurrenceRule,
      recurrenceLegacyState:
          recurrenceLegacyState ?? this.recurrenceLegacyState,
      recurrenceEvidence: recurrenceEvidence ?? this.recurrenceEvidence,
      recurrenceRevision: recurrenceRevision ?? this.recurrenceRevision,
      completedAt: completedAt ?? this.completedAt,
      percentComplete: percentComplete ?? this.percentComplete,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      sortOrder: sortOrder ?? this.sortOrder,
      parentId: parentId ?? this.parentId,
      syncId: syncId ?? this.syncId,
      icsUid: icsUid ?? this.icsUid,
      serverRev: serverRev ?? this.serverRev,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (calendarId.present) {
      map['calendar_id'] = Variable<int>(calendarId.value);
    }
    if (summary.present) {
      map['summary'] = Variable<String>(summary.value);
    }
    if (dueDate.present) {
      map['due_date'] = Variable<DateTime>(dueDate.value);
    }
    if (dueHasTime.present) {
      map['due_has_time'] = Variable<bool>(dueHasTime.value);
    }
    if (completionReversibleUntil.present) {
      map['completion_reversible_until'] = Variable<DateTime>(
        completionReversibleUntil.value,
      );
    }
    if (startDate.present) {
      map['start_date'] = Variable<DateTime>(startDate.value);
    }
    if (priority.present) {
      map['priority'] = Variable<int>(priority.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (rrule.present) {
      map['rrule'] = Variable<String>(rrule.value);
    }
    if (recurrenceAnchorSource.present) {
      map['recurrence_anchor_source'] = Variable<String>(
        recurrenceAnchorSource.value,
      );
    }
    if (recurrenceValueType.present) {
      map['recurrence_value_type'] = Variable<String>(
        recurrenceValueType.value,
      );
    }
    if (recurrenceAnchorValue.present) {
      map['recurrence_anchor_value'] = Variable<String>(
        recurrenceAnchorValue.value,
      );
    }
    if (recurrenceTimeZone.present) {
      map['recurrence_time_zone'] = Variable<String>(recurrenceTimeZone.value);
    }
    if (recurrenceRule.present) {
      map['recurrence_rule'] = Variable<String>(recurrenceRule.value);
    }
    if (recurrenceLegacyState.present) {
      map['recurrence_legacy_state'] = Variable<String>(
        recurrenceLegacyState.value,
      );
    }
    if (recurrenceEvidence.present) {
      map['recurrence_evidence'] = Variable<String>(recurrenceEvidence.value);
    }
    if (recurrenceRevision.present) {
      map['recurrence_revision'] = Variable<int>(recurrenceRevision.value);
    }
    if (completedAt.present) {
      map['completed_at'] = Variable<DateTime>(completedAt.value);
    }
    if (percentComplete.present) {
      map['percent_complete'] = Variable<int>(percentComplete.value);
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
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (parentId.present) {
      map['parent_id'] = Variable<int>(parentId.value);
    }
    if (syncId.present) {
      map['sync_id'] = Variable<String>(syncId.value);
    }
    if (icsUid.present) {
      map['ics_uid'] = Variable<String>(icsUid.value);
    }
    if (serverRev.present) {
      map['server_rev'] = Variable<int>(serverRev.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TodosCompanion(')
          ..write('id: $id, ')
          ..write('calendarId: $calendarId, ')
          ..write('summary: $summary, ')
          ..write('dueDate: $dueDate, ')
          ..write('dueHasTime: $dueHasTime, ')
          ..write('completionReversibleUntil: $completionReversibleUntil, ')
          ..write('startDate: $startDate, ')
          ..write('priority: $priority, ')
          ..write('status: $status, ')
          ..write('description: $description, ')
          ..write('rrule: $rrule, ')
          ..write('recurrenceAnchorSource: $recurrenceAnchorSource, ')
          ..write('recurrenceValueType: $recurrenceValueType, ')
          ..write('recurrenceAnchorValue: $recurrenceAnchorValue, ')
          ..write('recurrenceTimeZone: $recurrenceTimeZone, ')
          ..write('recurrenceRule: $recurrenceRule, ')
          ..write('recurrenceLegacyState: $recurrenceLegacyState, ')
          ..write('recurrenceEvidence: $recurrenceEvidence, ')
          ..write('recurrenceRevision: $recurrenceRevision, ')
          ..write('completedAt: $completedAt, ')
          ..write('percentComplete: $percentComplete, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('parentId: $parentId, ')
          ..write('syncId: $syncId, ')
          ..write('icsUid: $icsUid, ')
          ..write('serverRev: $serverRev')
          ..write(')'))
        .toString();
  }
}

class $TagsTable extends Tags with TableInfo<$TagsTable, Tag> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TagsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 50,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _colorMeta = const VerificationMeta('color');
  @override
  late final GeneratedColumn<String> color = GeneratedColumn<String>(
    'color',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('#6B7280'),
  );
  static const VerificationMeta _syncIdMeta = const VerificationMeta('syncId');
  @override
  late final GeneratedColumn<String> syncId = GeneratedColumn<String>(
    'sync_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _serverRevMeta = const VerificationMeta(
    'serverRev',
  );
  @override
  late final GeneratedColumn<int> serverRev = GeneratedColumn<int>(
    'server_rev',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, color, syncId, serverRev];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'tags';
  @override
  VerificationContext validateIntegrity(
    Insertable<Tag> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('color')) {
      context.handle(
        _colorMeta,
        color.isAcceptableOrUnknown(data['color']!, _colorMeta),
      );
    }
    if (data.containsKey('sync_id')) {
      context.handle(
        _syncIdMeta,
        syncId.isAcceptableOrUnknown(data['sync_id']!, _syncIdMeta),
      );
    }
    if (data.containsKey('server_rev')) {
      context.handle(
        _serverRevMeta,
        serverRev.isAcceptableOrUnknown(data['server_rev']!, _serverRevMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Tag map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Tag(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      color: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}color'],
      )!,
      syncId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_id'],
      ),
      serverRev: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}server_rev'],
      )!,
    );
  }

  @override
  $TagsTable createAlias(String alias) {
    return $TagsTable(attachedDatabase, alias);
  }
}

class Tag extends DataClass implements Insertable<Tag> {
  final int id;
  final String name;
  final String color;
  final String? syncId;
  final int serverRev;
  const Tag({
    required this.id,
    required this.name,
    required this.color,
    this.syncId,
    required this.serverRev,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['color'] = Variable<String>(color);
    if (!nullToAbsent || syncId != null) {
      map['sync_id'] = Variable<String>(syncId);
    }
    map['server_rev'] = Variable<int>(serverRev);
    return map;
  }

  TagsCompanion toCompanion(bool nullToAbsent) {
    return TagsCompanion(
      id: Value(id),
      name: Value(name),
      color: Value(color),
      syncId: syncId == null && nullToAbsent
          ? const Value.absent()
          : Value(syncId),
      serverRev: Value(serverRev),
    );
  }

  factory Tag.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Tag(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      color: serializer.fromJson<String>(json['color']),
      syncId: serializer.fromJson<String?>(json['syncId']),
      serverRev: serializer.fromJson<int>(json['serverRev']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'color': serializer.toJson<String>(color),
      'syncId': serializer.toJson<String?>(syncId),
      'serverRev': serializer.toJson<int>(serverRev),
    };
  }

  Tag copyWith({
    int? id,
    String? name,
    String? color,
    Value<String?> syncId = const Value.absent(),
    int? serverRev,
  }) => Tag(
    id: id ?? this.id,
    name: name ?? this.name,
    color: color ?? this.color,
    syncId: syncId.present ? syncId.value : this.syncId,
    serverRev: serverRev ?? this.serverRev,
  );
  Tag copyWithCompanion(TagsCompanion data) {
    return Tag(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      color: data.color.present ? data.color.value : this.color,
      syncId: data.syncId.present ? data.syncId.value : this.syncId,
      serverRev: data.serverRev.present ? data.serverRev.value : this.serverRev,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Tag(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('color: $color, ')
          ..write('syncId: $syncId, ')
          ..write('serverRev: $serverRev')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, color, syncId, serverRev);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Tag &&
          other.id == this.id &&
          other.name == this.name &&
          other.color == this.color &&
          other.syncId == this.syncId &&
          other.serverRev == this.serverRev);
}

class TagsCompanion extends UpdateCompanion<Tag> {
  final Value<int> id;
  final Value<String> name;
  final Value<String> color;
  final Value<String?> syncId;
  final Value<int> serverRev;
  const TagsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.color = const Value.absent(),
    this.syncId = const Value.absent(),
    this.serverRev = const Value.absent(),
  });
  TagsCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.color = const Value.absent(),
    this.syncId = const Value.absent(),
    this.serverRev = const Value.absent(),
  }) : name = Value(name);
  static Insertable<Tag> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? color,
    Expression<String>? syncId,
    Expression<int>? serverRev,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (color != null) 'color': color,
      if (syncId != null) 'sync_id': syncId,
      if (serverRev != null) 'server_rev': serverRev,
    });
  }

  TagsCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<String>? color,
    Value<String?>? syncId,
    Value<int>? serverRev,
  }) {
    return TagsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      color: color ?? this.color,
      syncId: syncId ?? this.syncId,
      serverRev: serverRev ?? this.serverRev,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (color.present) {
      map['color'] = Variable<String>(color.value);
    }
    if (syncId.present) {
      map['sync_id'] = Variable<String>(syncId.value);
    }
    if (serverRev.present) {
      map['server_rev'] = Variable<int>(serverRev.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TagsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('color: $color, ')
          ..write('syncId: $syncId, ')
          ..write('serverRev: $serverRev')
          ..write(')'))
        .toString();
  }
}

class $EventTagsTable extends EventTags
    with TableInfo<$EventTagsTable, EventTag> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $EventTagsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _eventIdMeta = const VerificationMeta(
    'eventId',
  );
  @override
  late final GeneratedColumn<int> eventId = GeneratedColumn<int>(
    'event_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES events (id)',
    ),
  );
  static const VerificationMeta _tagIdMeta = const VerificationMeta('tagId');
  @override
  late final GeneratedColumn<int> tagId = GeneratedColumn<int>(
    'tag_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES tags (id)',
    ),
  );
  static const VerificationMeta _syncIdMeta = const VerificationMeta('syncId');
  @override
  late final GeneratedColumn<String> syncId = GeneratedColumn<String>(
    'sync_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _serverRevMeta = const VerificationMeta(
    'serverRev',
  );
  @override
  late final GeneratedColumn<int> serverRev = GeneratedColumn<int>(
    'server_rev',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [eventId, tagId, syncId, serverRev];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'event_tags';
  @override
  VerificationContext validateIntegrity(
    Insertable<EventTag> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('event_id')) {
      context.handle(
        _eventIdMeta,
        eventId.isAcceptableOrUnknown(data['event_id']!, _eventIdMeta),
      );
    } else if (isInserting) {
      context.missing(_eventIdMeta);
    }
    if (data.containsKey('tag_id')) {
      context.handle(
        _tagIdMeta,
        tagId.isAcceptableOrUnknown(data['tag_id']!, _tagIdMeta),
      );
    } else if (isInserting) {
      context.missing(_tagIdMeta);
    }
    if (data.containsKey('sync_id')) {
      context.handle(
        _syncIdMeta,
        syncId.isAcceptableOrUnknown(data['sync_id']!, _syncIdMeta),
      );
    }
    if (data.containsKey('server_rev')) {
      context.handle(
        _serverRevMeta,
        serverRev.isAcceptableOrUnknown(data['server_rev']!, _serverRevMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {eventId, tagId};
  @override
  EventTag map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return EventTag(
      eventId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}event_id'],
      )!,
      tagId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}tag_id'],
      )!,
      syncId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_id'],
      ),
      serverRev: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}server_rev'],
      )!,
    );
  }

  @override
  $EventTagsTable createAlias(String alias) {
    return $EventTagsTable(attachedDatabase, alias);
  }
}

class EventTag extends DataClass implements Insertable<EventTag> {
  final int eventId;
  final int tagId;
  final String? syncId;
  final int serverRev;
  const EventTag({
    required this.eventId,
    required this.tagId,
    this.syncId,
    required this.serverRev,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['event_id'] = Variable<int>(eventId);
    map['tag_id'] = Variable<int>(tagId);
    if (!nullToAbsent || syncId != null) {
      map['sync_id'] = Variable<String>(syncId);
    }
    map['server_rev'] = Variable<int>(serverRev);
    return map;
  }

  EventTagsCompanion toCompanion(bool nullToAbsent) {
    return EventTagsCompanion(
      eventId: Value(eventId),
      tagId: Value(tagId),
      syncId: syncId == null && nullToAbsent
          ? const Value.absent()
          : Value(syncId),
      serverRev: Value(serverRev),
    );
  }

  factory EventTag.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return EventTag(
      eventId: serializer.fromJson<int>(json['eventId']),
      tagId: serializer.fromJson<int>(json['tagId']),
      syncId: serializer.fromJson<String?>(json['syncId']),
      serverRev: serializer.fromJson<int>(json['serverRev']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'eventId': serializer.toJson<int>(eventId),
      'tagId': serializer.toJson<int>(tagId),
      'syncId': serializer.toJson<String?>(syncId),
      'serverRev': serializer.toJson<int>(serverRev),
    };
  }

  EventTag copyWith({
    int? eventId,
    int? tagId,
    Value<String?> syncId = const Value.absent(),
    int? serverRev,
  }) => EventTag(
    eventId: eventId ?? this.eventId,
    tagId: tagId ?? this.tagId,
    syncId: syncId.present ? syncId.value : this.syncId,
    serverRev: serverRev ?? this.serverRev,
  );
  EventTag copyWithCompanion(EventTagsCompanion data) {
    return EventTag(
      eventId: data.eventId.present ? data.eventId.value : this.eventId,
      tagId: data.tagId.present ? data.tagId.value : this.tagId,
      syncId: data.syncId.present ? data.syncId.value : this.syncId,
      serverRev: data.serverRev.present ? data.serverRev.value : this.serverRev,
    );
  }

  @override
  String toString() {
    return (StringBuffer('EventTag(')
          ..write('eventId: $eventId, ')
          ..write('tagId: $tagId, ')
          ..write('syncId: $syncId, ')
          ..write('serverRev: $serverRev')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(eventId, tagId, syncId, serverRev);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is EventTag &&
          other.eventId == this.eventId &&
          other.tagId == this.tagId &&
          other.syncId == this.syncId &&
          other.serverRev == this.serverRev);
}

class EventTagsCompanion extends UpdateCompanion<EventTag> {
  final Value<int> eventId;
  final Value<int> tagId;
  final Value<String?> syncId;
  final Value<int> serverRev;
  final Value<int> rowid;
  const EventTagsCompanion({
    this.eventId = const Value.absent(),
    this.tagId = const Value.absent(),
    this.syncId = const Value.absent(),
    this.serverRev = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  EventTagsCompanion.insert({
    required int eventId,
    required int tagId,
    this.syncId = const Value.absent(),
    this.serverRev = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : eventId = Value(eventId),
       tagId = Value(tagId);
  static Insertable<EventTag> custom({
    Expression<int>? eventId,
    Expression<int>? tagId,
    Expression<String>? syncId,
    Expression<int>? serverRev,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (eventId != null) 'event_id': eventId,
      if (tagId != null) 'tag_id': tagId,
      if (syncId != null) 'sync_id': syncId,
      if (serverRev != null) 'server_rev': serverRev,
      if (rowid != null) 'rowid': rowid,
    });
  }

  EventTagsCompanion copyWith({
    Value<int>? eventId,
    Value<int>? tagId,
    Value<String?>? syncId,
    Value<int>? serverRev,
    Value<int>? rowid,
  }) {
    return EventTagsCompanion(
      eventId: eventId ?? this.eventId,
      tagId: tagId ?? this.tagId,
      syncId: syncId ?? this.syncId,
      serverRev: serverRev ?? this.serverRev,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (eventId.present) {
      map['event_id'] = Variable<int>(eventId.value);
    }
    if (tagId.present) {
      map['tag_id'] = Variable<int>(tagId.value);
    }
    if (syncId.present) {
      map['sync_id'] = Variable<String>(syncId.value);
    }
    if (serverRev.present) {
      map['server_rev'] = Variable<int>(serverRev.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('EventTagsCompanion(')
          ..write('eventId: $eventId, ')
          ..write('tagId: $tagId, ')
          ..write('syncId: $syncId, ')
          ..write('serverRev: $serverRev, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TodoTagsTable extends TodoTags with TableInfo<$TodoTagsTable, TodoTag> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TodoTagsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _todoIdMeta = const VerificationMeta('todoId');
  @override
  late final GeneratedColumn<int> todoId = GeneratedColumn<int>(
    'todo_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES todos (id)',
    ),
  );
  static const VerificationMeta _tagIdMeta = const VerificationMeta('tagId');
  @override
  late final GeneratedColumn<int> tagId = GeneratedColumn<int>(
    'tag_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES tags (id)',
    ),
  );
  static const VerificationMeta _syncIdMeta = const VerificationMeta('syncId');
  @override
  late final GeneratedColumn<String> syncId = GeneratedColumn<String>(
    'sync_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _serverRevMeta = const VerificationMeta(
    'serverRev',
  );
  @override
  late final GeneratedColumn<int> serverRev = GeneratedColumn<int>(
    'server_rev',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [todoId, tagId, syncId, serverRev];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'todo_tags';
  @override
  VerificationContext validateIntegrity(
    Insertable<TodoTag> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('todo_id')) {
      context.handle(
        _todoIdMeta,
        todoId.isAcceptableOrUnknown(data['todo_id']!, _todoIdMeta),
      );
    } else if (isInserting) {
      context.missing(_todoIdMeta);
    }
    if (data.containsKey('tag_id')) {
      context.handle(
        _tagIdMeta,
        tagId.isAcceptableOrUnknown(data['tag_id']!, _tagIdMeta),
      );
    } else if (isInserting) {
      context.missing(_tagIdMeta);
    }
    if (data.containsKey('sync_id')) {
      context.handle(
        _syncIdMeta,
        syncId.isAcceptableOrUnknown(data['sync_id']!, _syncIdMeta),
      );
    }
    if (data.containsKey('server_rev')) {
      context.handle(
        _serverRevMeta,
        serverRev.isAcceptableOrUnknown(data['server_rev']!, _serverRevMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {todoId, tagId};
  @override
  TodoTag map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TodoTag(
      todoId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}todo_id'],
      )!,
      tagId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}tag_id'],
      )!,
      syncId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_id'],
      ),
      serverRev: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}server_rev'],
      )!,
    );
  }

  @override
  $TodoTagsTable createAlias(String alias) {
    return $TodoTagsTable(attachedDatabase, alias);
  }
}

class TodoTag extends DataClass implements Insertable<TodoTag> {
  final int todoId;
  final int tagId;
  final String? syncId;
  final int serverRev;
  const TodoTag({
    required this.todoId,
    required this.tagId,
    this.syncId,
    required this.serverRev,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['todo_id'] = Variable<int>(todoId);
    map['tag_id'] = Variable<int>(tagId);
    if (!nullToAbsent || syncId != null) {
      map['sync_id'] = Variable<String>(syncId);
    }
    map['server_rev'] = Variable<int>(serverRev);
    return map;
  }

  TodoTagsCompanion toCompanion(bool nullToAbsent) {
    return TodoTagsCompanion(
      todoId: Value(todoId),
      tagId: Value(tagId),
      syncId: syncId == null && nullToAbsent
          ? const Value.absent()
          : Value(syncId),
      serverRev: Value(serverRev),
    );
  }

  factory TodoTag.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TodoTag(
      todoId: serializer.fromJson<int>(json['todoId']),
      tagId: serializer.fromJson<int>(json['tagId']),
      syncId: serializer.fromJson<String?>(json['syncId']),
      serverRev: serializer.fromJson<int>(json['serverRev']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'todoId': serializer.toJson<int>(todoId),
      'tagId': serializer.toJson<int>(tagId),
      'syncId': serializer.toJson<String?>(syncId),
      'serverRev': serializer.toJson<int>(serverRev),
    };
  }

  TodoTag copyWith({
    int? todoId,
    int? tagId,
    Value<String?> syncId = const Value.absent(),
    int? serverRev,
  }) => TodoTag(
    todoId: todoId ?? this.todoId,
    tagId: tagId ?? this.tagId,
    syncId: syncId.present ? syncId.value : this.syncId,
    serverRev: serverRev ?? this.serverRev,
  );
  TodoTag copyWithCompanion(TodoTagsCompanion data) {
    return TodoTag(
      todoId: data.todoId.present ? data.todoId.value : this.todoId,
      tagId: data.tagId.present ? data.tagId.value : this.tagId,
      syncId: data.syncId.present ? data.syncId.value : this.syncId,
      serverRev: data.serverRev.present ? data.serverRev.value : this.serverRev,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TodoTag(')
          ..write('todoId: $todoId, ')
          ..write('tagId: $tagId, ')
          ..write('syncId: $syncId, ')
          ..write('serverRev: $serverRev')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(todoId, tagId, syncId, serverRev);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TodoTag &&
          other.todoId == this.todoId &&
          other.tagId == this.tagId &&
          other.syncId == this.syncId &&
          other.serverRev == this.serverRev);
}

class TodoTagsCompanion extends UpdateCompanion<TodoTag> {
  final Value<int> todoId;
  final Value<int> tagId;
  final Value<String?> syncId;
  final Value<int> serverRev;
  final Value<int> rowid;
  const TodoTagsCompanion({
    this.todoId = const Value.absent(),
    this.tagId = const Value.absent(),
    this.syncId = const Value.absent(),
    this.serverRev = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TodoTagsCompanion.insert({
    required int todoId,
    required int tagId,
    this.syncId = const Value.absent(),
    this.serverRev = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : todoId = Value(todoId),
       tagId = Value(tagId);
  static Insertable<TodoTag> custom({
    Expression<int>? todoId,
    Expression<int>? tagId,
    Expression<String>? syncId,
    Expression<int>? serverRev,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (todoId != null) 'todo_id': todoId,
      if (tagId != null) 'tag_id': tagId,
      if (syncId != null) 'sync_id': syncId,
      if (serverRev != null) 'server_rev': serverRev,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TodoTagsCompanion copyWith({
    Value<int>? todoId,
    Value<int>? tagId,
    Value<String?>? syncId,
    Value<int>? serverRev,
    Value<int>? rowid,
  }) {
    return TodoTagsCompanion(
      todoId: todoId ?? this.todoId,
      tagId: tagId ?? this.tagId,
      syncId: syncId ?? this.syncId,
      serverRev: serverRev ?? this.serverRev,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (todoId.present) {
      map['todo_id'] = Variable<int>(todoId.value);
    }
    if (tagId.present) {
      map['tag_id'] = Variable<int>(tagId.value);
    }
    if (syncId.present) {
      map['sync_id'] = Variable<String>(syncId.value);
    }
    if (serverRev.present) {
      map['server_rev'] = Variable<int>(serverRev.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TodoTagsCompanion(')
          ..write('todoId: $todoId, ')
          ..write('tagId: $tagId, ')
          ..write('syncId: $syncId, ')
          ..write('serverRev: $serverRev, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AttachmentsTable extends Attachments
    with TableInfo<$AttachmentsTable, Attachment> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AttachmentsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _parentTypeMeta = const VerificationMeta(
    'parentType',
  );
  @override
  late final GeneratedColumn<String> parentType = GeneratedColumn<String>(
    'parent_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _parentIdMeta = const VerificationMeta(
    'parentId',
  );
  @override
  late final GeneratedColumn<int> parentId = GeneratedColumn<int>(
    'parent_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _filePathMeta = const VerificationMeta(
    'filePath',
  );
  @override
  late final GeneratedColumn<String> filePath = GeneratedColumn<String>(
    'file_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fileNameMeta = const VerificationMeta(
    'fileName',
  );
  @override
  late final GeneratedColumn<String> fileName = GeneratedColumn<String>(
    'file_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fileSizeMeta = const VerificationMeta(
    'fileSize',
  );
  @override
  late final GeneratedColumn<int> fileSize = GeneratedColumn<int>(
    'file_size',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _mimeTypeMeta = const VerificationMeta(
    'mimeType',
  );
  @override
  late final GeneratedColumn<String> mimeType = GeneratedColumn<String>(
    'mime_type',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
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
  static const VerificationMeta _syncIdMeta = const VerificationMeta('syncId');
  @override
  late final GeneratedColumn<String> syncId = GeneratedColumn<String>(
    'sync_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _parentSyncIdMeta = const VerificationMeta(
    'parentSyncId',
  );
  @override
  late final GeneratedColumn<String> parentSyncId = GeneratedColumn<String>(
    'parent_sync_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _serverFileRefMeta = const VerificationMeta(
    'serverFileRef',
  );
  @override
  late final GeneratedColumn<String> serverFileRef = GeneratedColumn<String>(
    'server_file_ref',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _serverRevMeta = const VerificationMeta(
    'serverRev',
  );
  @override
  late final GeneratedColumn<int> serverRev = GeneratedColumn<int>(
    'server_rev',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    parentType,
    parentId,
    filePath,
    fileName,
    fileSize,
    mimeType,
    createdAt,
    syncId,
    parentSyncId,
    serverFileRef,
    serverRev,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'attachments';
  @override
  VerificationContext validateIntegrity(
    Insertable<Attachment> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('parent_type')) {
      context.handle(
        _parentTypeMeta,
        parentType.isAcceptableOrUnknown(data['parent_type']!, _parentTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_parentTypeMeta);
    }
    if (data.containsKey('parent_id')) {
      context.handle(
        _parentIdMeta,
        parentId.isAcceptableOrUnknown(data['parent_id']!, _parentIdMeta),
      );
    } else if (isInserting) {
      context.missing(_parentIdMeta);
    }
    if (data.containsKey('file_path')) {
      context.handle(
        _filePathMeta,
        filePath.isAcceptableOrUnknown(data['file_path']!, _filePathMeta),
      );
    } else if (isInserting) {
      context.missing(_filePathMeta);
    }
    if (data.containsKey('file_name')) {
      context.handle(
        _fileNameMeta,
        fileName.isAcceptableOrUnknown(data['file_name']!, _fileNameMeta),
      );
    } else if (isInserting) {
      context.missing(_fileNameMeta);
    }
    if (data.containsKey('file_size')) {
      context.handle(
        _fileSizeMeta,
        fileSize.isAcceptableOrUnknown(data['file_size']!, _fileSizeMeta),
      );
    }
    if (data.containsKey('mime_type')) {
      context.handle(
        _mimeTypeMeta,
        mimeType.isAcceptableOrUnknown(data['mime_type']!, _mimeTypeMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('sync_id')) {
      context.handle(
        _syncIdMeta,
        syncId.isAcceptableOrUnknown(data['sync_id']!, _syncIdMeta),
      );
    }
    if (data.containsKey('parent_sync_id')) {
      context.handle(
        _parentSyncIdMeta,
        parentSyncId.isAcceptableOrUnknown(
          data['parent_sync_id']!,
          _parentSyncIdMeta,
        ),
      );
    }
    if (data.containsKey('server_file_ref')) {
      context.handle(
        _serverFileRefMeta,
        serverFileRef.isAcceptableOrUnknown(
          data['server_file_ref']!,
          _serverFileRefMeta,
        ),
      );
    }
    if (data.containsKey('server_rev')) {
      context.handle(
        _serverRevMeta,
        serverRev.isAcceptableOrUnknown(data['server_rev']!, _serverRevMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Attachment map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Attachment(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      parentType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}parent_type'],
      )!,
      parentId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}parent_id'],
      )!,
      filePath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_path'],
      )!,
      fileName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_name'],
      )!,
      fileSize: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}file_size'],
      )!,
      mimeType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mime_type'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      syncId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_id'],
      ),
      parentSyncId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}parent_sync_id'],
      ),
      serverFileRef: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}server_file_ref'],
      ),
      serverRev: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}server_rev'],
      )!,
    );
  }

  @override
  $AttachmentsTable createAlias(String alias) {
    return $AttachmentsTable(attachedDatabase, alias);
  }
}

class Attachment extends DataClass implements Insertable<Attachment> {
  final int id;
  final String parentType;
  final int parentId;
  final String filePath;
  final String fileName;
  final int fileSize;
  final String? mimeType;
  final DateTime createdAt;
  final String? syncId;
  final String? parentSyncId;
  final String? serverFileRef;
  final int serverRev;
  const Attachment({
    required this.id,
    required this.parentType,
    required this.parentId,
    required this.filePath,
    required this.fileName,
    required this.fileSize,
    this.mimeType,
    required this.createdAt,
    this.syncId,
    this.parentSyncId,
    this.serverFileRef,
    required this.serverRev,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['parent_type'] = Variable<String>(parentType);
    map['parent_id'] = Variable<int>(parentId);
    map['file_path'] = Variable<String>(filePath);
    map['file_name'] = Variable<String>(fileName);
    map['file_size'] = Variable<int>(fileSize);
    if (!nullToAbsent || mimeType != null) {
      map['mime_type'] = Variable<String>(mimeType);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    if (!nullToAbsent || syncId != null) {
      map['sync_id'] = Variable<String>(syncId);
    }
    if (!nullToAbsent || parentSyncId != null) {
      map['parent_sync_id'] = Variable<String>(parentSyncId);
    }
    if (!nullToAbsent || serverFileRef != null) {
      map['server_file_ref'] = Variable<String>(serverFileRef);
    }
    map['server_rev'] = Variable<int>(serverRev);
    return map;
  }

  AttachmentsCompanion toCompanion(bool nullToAbsent) {
    return AttachmentsCompanion(
      id: Value(id),
      parentType: Value(parentType),
      parentId: Value(parentId),
      filePath: Value(filePath),
      fileName: Value(fileName),
      fileSize: Value(fileSize),
      mimeType: mimeType == null && nullToAbsent
          ? const Value.absent()
          : Value(mimeType),
      createdAt: Value(createdAt),
      syncId: syncId == null && nullToAbsent
          ? const Value.absent()
          : Value(syncId),
      parentSyncId: parentSyncId == null && nullToAbsent
          ? const Value.absent()
          : Value(parentSyncId),
      serverFileRef: serverFileRef == null && nullToAbsent
          ? const Value.absent()
          : Value(serverFileRef),
      serverRev: Value(serverRev),
    );
  }

  factory Attachment.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Attachment(
      id: serializer.fromJson<int>(json['id']),
      parentType: serializer.fromJson<String>(json['parentType']),
      parentId: serializer.fromJson<int>(json['parentId']),
      filePath: serializer.fromJson<String>(json['filePath']),
      fileName: serializer.fromJson<String>(json['fileName']),
      fileSize: serializer.fromJson<int>(json['fileSize']),
      mimeType: serializer.fromJson<String?>(json['mimeType']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      syncId: serializer.fromJson<String?>(json['syncId']),
      parentSyncId: serializer.fromJson<String?>(json['parentSyncId']),
      serverFileRef: serializer.fromJson<String?>(json['serverFileRef']),
      serverRev: serializer.fromJson<int>(json['serverRev']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'parentType': serializer.toJson<String>(parentType),
      'parentId': serializer.toJson<int>(parentId),
      'filePath': serializer.toJson<String>(filePath),
      'fileName': serializer.toJson<String>(fileName),
      'fileSize': serializer.toJson<int>(fileSize),
      'mimeType': serializer.toJson<String?>(mimeType),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'syncId': serializer.toJson<String?>(syncId),
      'parentSyncId': serializer.toJson<String?>(parentSyncId),
      'serverFileRef': serializer.toJson<String?>(serverFileRef),
      'serverRev': serializer.toJson<int>(serverRev),
    };
  }

  Attachment copyWith({
    int? id,
    String? parentType,
    int? parentId,
    String? filePath,
    String? fileName,
    int? fileSize,
    Value<String?> mimeType = const Value.absent(),
    DateTime? createdAt,
    Value<String?> syncId = const Value.absent(),
    Value<String?> parentSyncId = const Value.absent(),
    Value<String?> serverFileRef = const Value.absent(),
    int? serverRev,
  }) => Attachment(
    id: id ?? this.id,
    parentType: parentType ?? this.parentType,
    parentId: parentId ?? this.parentId,
    filePath: filePath ?? this.filePath,
    fileName: fileName ?? this.fileName,
    fileSize: fileSize ?? this.fileSize,
    mimeType: mimeType.present ? mimeType.value : this.mimeType,
    createdAt: createdAt ?? this.createdAt,
    syncId: syncId.present ? syncId.value : this.syncId,
    parentSyncId: parentSyncId.present ? parentSyncId.value : this.parentSyncId,
    serverFileRef: serverFileRef.present
        ? serverFileRef.value
        : this.serverFileRef,
    serverRev: serverRev ?? this.serverRev,
  );
  Attachment copyWithCompanion(AttachmentsCompanion data) {
    return Attachment(
      id: data.id.present ? data.id.value : this.id,
      parentType: data.parentType.present
          ? data.parentType.value
          : this.parentType,
      parentId: data.parentId.present ? data.parentId.value : this.parentId,
      filePath: data.filePath.present ? data.filePath.value : this.filePath,
      fileName: data.fileName.present ? data.fileName.value : this.fileName,
      fileSize: data.fileSize.present ? data.fileSize.value : this.fileSize,
      mimeType: data.mimeType.present ? data.mimeType.value : this.mimeType,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      syncId: data.syncId.present ? data.syncId.value : this.syncId,
      parentSyncId: data.parentSyncId.present
          ? data.parentSyncId.value
          : this.parentSyncId,
      serverFileRef: data.serverFileRef.present
          ? data.serverFileRef.value
          : this.serverFileRef,
      serverRev: data.serverRev.present ? data.serverRev.value : this.serverRev,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Attachment(')
          ..write('id: $id, ')
          ..write('parentType: $parentType, ')
          ..write('parentId: $parentId, ')
          ..write('filePath: $filePath, ')
          ..write('fileName: $fileName, ')
          ..write('fileSize: $fileSize, ')
          ..write('mimeType: $mimeType, ')
          ..write('createdAt: $createdAt, ')
          ..write('syncId: $syncId, ')
          ..write('parentSyncId: $parentSyncId, ')
          ..write('serverFileRef: $serverFileRef, ')
          ..write('serverRev: $serverRev')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    parentType,
    parentId,
    filePath,
    fileName,
    fileSize,
    mimeType,
    createdAt,
    syncId,
    parentSyncId,
    serverFileRef,
    serverRev,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Attachment &&
          other.id == this.id &&
          other.parentType == this.parentType &&
          other.parentId == this.parentId &&
          other.filePath == this.filePath &&
          other.fileName == this.fileName &&
          other.fileSize == this.fileSize &&
          other.mimeType == this.mimeType &&
          other.createdAt == this.createdAt &&
          other.syncId == this.syncId &&
          other.parentSyncId == this.parentSyncId &&
          other.serverFileRef == this.serverFileRef &&
          other.serverRev == this.serverRev);
}

class AttachmentsCompanion extends UpdateCompanion<Attachment> {
  final Value<int> id;
  final Value<String> parentType;
  final Value<int> parentId;
  final Value<String> filePath;
  final Value<String> fileName;
  final Value<int> fileSize;
  final Value<String?> mimeType;
  final Value<DateTime> createdAt;
  final Value<String?> syncId;
  final Value<String?> parentSyncId;
  final Value<String?> serverFileRef;
  final Value<int> serverRev;
  const AttachmentsCompanion({
    this.id = const Value.absent(),
    this.parentType = const Value.absent(),
    this.parentId = const Value.absent(),
    this.filePath = const Value.absent(),
    this.fileName = const Value.absent(),
    this.fileSize = const Value.absent(),
    this.mimeType = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.syncId = const Value.absent(),
    this.parentSyncId = const Value.absent(),
    this.serverFileRef = const Value.absent(),
    this.serverRev = const Value.absent(),
  });
  AttachmentsCompanion.insert({
    this.id = const Value.absent(),
    required String parentType,
    required int parentId,
    required String filePath,
    required String fileName,
    this.fileSize = const Value.absent(),
    this.mimeType = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.syncId = const Value.absent(),
    this.parentSyncId = const Value.absent(),
    this.serverFileRef = const Value.absent(),
    this.serverRev = const Value.absent(),
  }) : parentType = Value(parentType),
       parentId = Value(parentId),
       filePath = Value(filePath),
       fileName = Value(fileName);
  static Insertable<Attachment> custom({
    Expression<int>? id,
    Expression<String>? parentType,
    Expression<int>? parentId,
    Expression<String>? filePath,
    Expression<String>? fileName,
    Expression<int>? fileSize,
    Expression<String>? mimeType,
    Expression<DateTime>? createdAt,
    Expression<String>? syncId,
    Expression<String>? parentSyncId,
    Expression<String>? serverFileRef,
    Expression<int>? serverRev,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (parentType != null) 'parent_type': parentType,
      if (parentId != null) 'parent_id': parentId,
      if (filePath != null) 'file_path': filePath,
      if (fileName != null) 'file_name': fileName,
      if (fileSize != null) 'file_size': fileSize,
      if (mimeType != null) 'mime_type': mimeType,
      if (createdAt != null) 'created_at': createdAt,
      if (syncId != null) 'sync_id': syncId,
      if (parentSyncId != null) 'parent_sync_id': parentSyncId,
      if (serverFileRef != null) 'server_file_ref': serverFileRef,
      if (serverRev != null) 'server_rev': serverRev,
    });
  }

  AttachmentsCompanion copyWith({
    Value<int>? id,
    Value<String>? parentType,
    Value<int>? parentId,
    Value<String>? filePath,
    Value<String>? fileName,
    Value<int>? fileSize,
    Value<String?>? mimeType,
    Value<DateTime>? createdAt,
    Value<String?>? syncId,
    Value<String?>? parentSyncId,
    Value<String?>? serverFileRef,
    Value<int>? serverRev,
  }) {
    return AttachmentsCompanion(
      id: id ?? this.id,
      parentType: parentType ?? this.parentType,
      parentId: parentId ?? this.parentId,
      filePath: filePath ?? this.filePath,
      fileName: fileName ?? this.fileName,
      fileSize: fileSize ?? this.fileSize,
      mimeType: mimeType ?? this.mimeType,
      createdAt: createdAt ?? this.createdAt,
      syncId: syncId ?? this.syncId,
      parentSyncId: parentSyncId ?? this.parentSyncId,
      serverFileRef: serverFileRef ?? this.serverFileRef,
      serverRev: serverRev ?? this.serverRev,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (parentType.present) {
      map['parent_type'] = Variable<String>(parentType.value);
    }
    if (parentId.present) {
      map['parent_id'] = Variable<int>(parentId.value);
    }
    if (filePath.present) {
      map['file_path'] = Variable<String>(filePath.value);
    }
    if (fileName.present) {
      map['file_name'] = Variable<String>(fileName.value);
    }
    if (fileSize.present) {
      map['file_size'] = Variable<int>(fileSize.value);
    }
    if (mimeType.present) {
      map['mime_type'] = Variable<String>(mimeType.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (syncId.present) {
      map['sync_id'] = Variable<String>(syncId.value);
    }
    if (parentSyncId.present) {
      map['parent_sync_id'] = Variable<String>(parentSyncId.value);
    }
    if (serverFileRef.present) {
      map['server_file_ref'] = Variable<String>(serverFileRef.value);
    }
    if (serverRev.present) {
      map['server_rev'] = Variable<int>(serverRev.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AttachmentsCompanion(')
          ..write('id: $id, ')
          ..write('parentType: $parentType, ')
          ..write('parentId: $parentId, ')
          ..write('filePath: $filePath, ')
          ..write('fileName: $fileName, ')
          ..write('fileSize: $fileSize, ')
          ..write('mimeType: $mimeType, ')
          ..write('createdAt: $createdAt, ')
          ..write('syncId: $syncId, ')
          ..write('parentSyncId: $parentSyncId, ')
          ..write('serverFileRef: $serverFileRef, ')
          ..write('serverRev: $serverRev')
          ..write(')'))
        .toString();
  }
}

class $RemindersTable extends Reminders
    with TableInfo<$RemindersTable, Reminder> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RemindersTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _parentTypeMeta = const VerificationMeta(
    'parentType',
  );
  @override
  late final GeneratedColumn<String> parentType = GeneratedColumn<String>(
    'parent_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _parentIdMeta = const VerificationMeta(
    'parentId',
  );
  @override
  late final GeneratedColumn<int> parentId = GeneratedColumn<int>(
    'parent_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _triggerTimeMeta = const VerificationMeta(
    'triggerTime',
  );
  @override
  late final GeneratedColumn<DateTime> triggerTime = GeneratedColumn<DateTime>(
    'trigger_time',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _offsetSecondsMeta = const VerificationMeta(
    'offsetSeconds',
  );
  @override
  late final GeneratedColumn<int> offsetSeconds = GeneratedColumn<int>(
    'offset_seconds',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isTriggeredMeta = const VerificationMeta(
    'isTriggered',
  );
  @override
  late final GeneratedColumn<bool> isTriggered = GeneratedColumn<bool>(
    'is_triggered',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_triggered" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _syncIdMeta = const VerificationMeta('syncId');
  @override
  late final GeneratedColumn<String> syncId = GeneratedColumn<String>(
    'sync_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _parentSyncIdMeta = const VerificationMeta(
    'parentSyncId',
  );
  @override
  late final GeneratedColumn<String> parentSyncId = GeneratedColumn<String>(
    'parent_sync_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _serverRevMeta = const VerificationMeta(
    'serverRev',
  );
  @override
  late final GeneratedColumn<int> serverRev = GeneratedColumn<int>(
    'server_rev',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    parentType,
    parentId,
    triggerTime,
    offsetSeconds,
    isTriggered,
    syncId,
    parentSyncId,
    serverRev,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'reminders';
  @override
  VerificationContext validateIntegrity(
    Insertable<Reminder> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('parent_type')) {
      context.handle(
        _parentTypeMeta,
        parentType.isAcceptableOrUnknown(data['parent_type']!, _parentTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_parentTypeMeta);
    }
    if (data.containsKey('parent_id')) {
      context.handle(
        _parentIdMeta,
        parentId.isAcceptableOrUnknown(data['parent_id']!, _parentIdMeta),
      );
    } else if (isInserting) {
      context.missing(_parentIdMeta);
    }
    if (data.containsKey('trigger_time')) {
      context.handle(
        _triggerTimeMeta,
        triggerTime.isAcceptableOrUnknown(
          data['trigger_time']!,
          _triggerTimeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_triggerTimeMeta);
    }
    if (data.containsKey('offset_seconds')) {
      context.handle(
        _offsetSecondsMeta,
        offsetSeconds.isAcceptableOrUnknown(
          data['offset_seconds']!,
          _offsetSecondsMeta,
        ),
      );
    }
    if (data.containsKey('is_triggered')) {
      context.handle(
        _isTriggeredMeta,
        isTriggered.isAcceptableOrUnknown(
          data['is_triggered']!,
          _isTriggeredMeta,
        ),
      );
    }
    if (data.containsKey('sync_id')) {
      context.handle(
        _syncIdMeta,
        syncId.isAcceptableOrUnknown(data['sync_id']!, _syncIdMeta),
      );
    }
    if (data.containsKey('parent_sync_id')) {
      context.handle(
        _parentSyncIdMeta,
        parentSyncId.isAcceptableOrUnknown(
          data['parent_sync_id']!,
          _parentSyncIdMeta,
        ),
      );
    }
    if (data.containsKey('server_rev')) {
      context.handle(
        _serverRevMeta,
        serverRev.isAcceptableOrUnknown(data['server_rev']!, _serverRevMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Reminder map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Reminder(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      parentType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}parent_type'],
      )!,
      parentId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}parent_id'],
      )!,
      triggerTime: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}trigger_time'],
      )!,
      offsetSeconds: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}offset_seconds'],
      ),
      isTriggered: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_triggered'],
      )!,
      syncId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_id'],
      ),
      parentSyncId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}parent_sync_id'],
      ),
      serverRev: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}server_rev'],
      )!,
    );
  }

  @override
  $RemindersTable createAlias(String alias) {
    return $RemindersTable(attachedDatabase, alias);
  }
}

class Reminder extends DataClass implements Insertable<Reminder> {
  final int id;
  final String parentType;
  final int parentId;
  final DateTime triggerTime;

  /// The rule, not the instant: how far before the parent's reference time
  /// this reminder fires. The reminder "fires 1 hour before the due date", so
  /// moving the due date moves the projection without editing the rule.
  ///
  /// Null on rows that predate the column (the v20 migration backfills them
  /// from `reference − trigger_time`) and on rows whose parent has no
  /// reference time (nothing to be relative to).
  final int? offsetSeconds;
  final bool isTriggered;
  final String? syncId;
  final String? parentSyncId;
  final int serverRev;
  const Reminder({
    required this.id,
    required this.parentType,
    required this.parentId,
    required this.triggerTime,
    this.offsetSeconds,
    required this.isTriggered,
    this.syncId,
    this.parentSyncId,
    required this.serverRev,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['parent_type'] = Variable<String>(parentType);
    map['parent_id'] = Variable<int>(parentId);
    map['trigger_time'] = Variable<DateTime>(triggerTime);
    if (!nullToAbsent || offsetSeconds != null) {
      map['offset_seconds'] = Variable<int>(offsetSeconds);
    }
    map['is_triggered'] = Variable<bool>(isTriggered);
    if (!nullToAbsent || syncId != null) {
      map['sync_id'] = Variable<String>(syncId);
    }
    if (!nullToAbsent || parentSyncId != null) {
      map['parent_sync_id'] = Variable<String>(parentSyncId);
    }
    map['server_rev'] = Variable<int>(serverRev);
    return map;
  }

  RemindersCompanion toCompanion(bool nullToAbsent) {
    return RemindersCompanion(
      id: Value(id),
      parentType: Value(parentType),
      parentId: Value(parentId),
      triggerTime: Value(triggerTime),
      offsetSeconds: offsetSeconds == null && nullToAbsent
          ? const Value.absent()
          : Value(offsetSeconds),
      isTriggered: Value(isTriggered),
      syncId: syncId == null && nullToAbsent
          ? const Value.absent()
          : Value(syncId),
      parentSyncId: parentSyncId == null && nullToAbsent
          ? const Value.absent()
          : Value(parentSyncId),
      serverRev: Value(serverRev),
    );
  }

  factory Reminder.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Reminder(
      id: serializer.fromJson<int>(json['id']),
      parentType: serializer.fromJson<String>(json['parentType']),
      parentId: serializer.fromJson<int>(json['parentId']),
      triggerTime: serializer.fromJson<DateTime>(json['triggerTime']),
      offsetSeconds: serializer.fromJson<int?>(json['offsetSeconds']),
      isTriggered: serializer.fromJson<bool>(json['isTriggered']),
      syncId: serializer.fromJson<String?>(json['syncId']),
      parentSyncId: serializer.fromJson<String?>(json['parentSyncId']),
      serverRev: serializer.fromJson<int>(json['serverRev']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'parentType': serializer.toJson<String>(parentType),
      'parentId': serializer.toJson<int>(parentId),
      'triggerTime': serializer.toJson<DateTime>(triggerTime),
      'offsetSeconds': serializer.toJson<int?>(offsetSeconds),
      'isTriggered': serializer.toJson<bool>(isTriggered),
      'syncId': serializer.toJson<String?>(syncId),
      'parentSyncId': serializer.toJson<String?>(parentSyncId),
      'serverRev': serializer.toJson<int>(serverRev),
    };
  }

  Reminder copyWith({
    int? id,
    String? parentType,
    int? parentId,
    DateTime? triggerTime,
    Value<int?> offsetSeconds = const Value.absent(),
    bool? isTriggered,
    Value<String?> syncId = const Value.absent(),
    Value<String?> parentSyncId = const Value.absent(),
    int? serverRev,
  }) => Reminder(
    id: id ?? this.id,
    parentType: parentType ?? this.parentType,
    parentId: parentId ?? this.parentId,
    triggerTime: triggerTime ?? this.triggerTime,
    offsetSeconds: offsetSeconds.present
        ? offsetSeconds.value
        : this.offsetSeconds,
    isTriggered: isTriggered ?? this.isTriggered,
    syncId: syncId.present ? syncId.value : this.syncId,
    parentSyncId: parentSyncId.present ? parentSyncId.value : this.parentSyncId,
    serverRev: serverRev ?? this.serverRev,
  );
  Reminder copyWithCompanion(RemindersCompanion data) {
    return Reminder(
      id: data.id.present ? data.id.value : this.id,
      parentType: data.parentType.present
          ? data.parentType.value
          : this.parentType,
      parentId: data.parentId.present ? data.parentId.value : this.parentId,
      triggerTime: data.triggerTime.present
          ? data.triggerTime.value
          : this.triggerTime,
      offsetSeconds: data.offsetSeconds.present
          ? data.offsetSeconds.value
          : this.offsetSeconds,
      isTriggered: data.isTriggered.present
          ? data.isTriggered.value
          : this.isTriggered,
      syncId: data.syncId.present ? data.syncId.value : this.syncId,
      parentSyncId: data.parentSyncId.present
          ? data.parentSyncId.value
          : this.parentSyncId,
      serverRev: data.serverRev.present ? data.serverRev.value : this.serverRev,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Reminder(')
          ..write('id: $id, ')
          ..write('parentType: $parentType, ')
          ..write('parentId: $parentId, ')
          ..write('triggerTime: $triggerTime, ')
          ..write('offsetSeconds: $offsetSeconds, ')
          ..write('isTriggered: $isTriggered, ')
          ..write('syncId: $syncId, ')
          ..write('parentSyncId: $parentSyncId, ')
          ..write('serverRev: $serverRev')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    parentType,
    parentId,
    triggerTime,
    offsetSeconds,
    isTriggered,
    syncId,
    parentSyncId,
    serverRev,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Reminder &&
          other.id == this.id &&
          other.parentType == this.parentType &&
          other.parentId == this.parentId &&
          other.triggerTime == this.triggerTime &&
          other.offsetSeconds == this.offsetSeconds &&
          other.isTriggered == this.isTriggered &&
          other.syncId == this.syncId &&
          other.parentSyncId == this.parentSyncId &&
          other.serverRev == this.serverRev);
}

class RemindersCompanion extends UpdateCompanion<Reminder> {
  final Value<int> id;
  final Value<String> parentType;
  final Value<int> parentId;
  final Value<DateTime> triggerTime;
  final Value<int?> offsetSeconds;
  final Value<bool> isTriggered;
  final Value<String?> syncId;
  final Value<String?> parentSyncId;
  final Value<int> serverRev;
  const RemindersCompanion({
    this.id = const Value.absent(),
    this.parentType = const Value.absent(),
    this.parentId = const Value.absent(),
    this.triggerTime = const Value.absent(),
    this.offsetSeconds = const Value.absent(),
    this.isTriggered = const Value.absent(),
    this.syncId = const Value.absent(),
    this.parentSyncId = const Value.absent(),
    this.serverRev = const Value.absent(),
  });
  RemindersCompanion.insert({
    this.id = const Value.absent(),
    required String parentType,
    required int parentId,
    required DateTime triggerTime,
    this.offsetSeconds = const Value.absent(),
    this.isTriggered = const Value.absent(),
    this.syncId = const Value.absent(),
    this.parentSyncId = const Value.absent(),
    this.serverRev = const Value.absent(),
  }) : parentType = Value(parentType),
       parentId = Value(parentId),
       triggerTime = Value(triggerTime);
  static Insertable<Reminder> custom({
    Expression<int>? id,
    Expression<String>? parentType,
    Expression<int>? parentId,
    Expression<DateTime>? triggerTime,
    Expression<int>? offsetSeconds,
    Expression<bool>? isTriggered,
    Expression<String>? syncId,
    Expression<String>? parentSyncId,
    Expression<int>? serverRev,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (parentType != null) 'parent_type': parentType,
      if (parentId != null) 'parent_id': parentId,
      if (triggerTime != null) 'trigger_time': triggerTime,
      if (offsetSeconds != null) 'offset_seconds': offsetSeconds,
      if (isTriggered != null) 'is_triggered': isTriggered,
      if (syncId != null) 'sync_id': syncId,
      if (parentSyncId != null) 'parent_sync_id': parentSyncId,
      if (serverRev != null) 'server_rev': serverRev,
    });
  }

  RemindersCompanion copyWith({
    Value<int>? id,
    Value<String>? parentType,
    Value<int>? parentId,
    Value<DateTime>? triggerTime,
    Value<int?>? offsetSeconds,
    Value<bool>? isTriggered,
    Value<String?>? syncId,
    Value<String?>? parentSyncId,
    Value<int>? serverRev,
  }) {
    return RemindersCompanion(
      id: id ?? this.id,
      parentType: parentType ?? this.parentType,
      parentId: parentId ?? this.parentId,
      triggerTime: triggerTime ?? this.triggerTime,
      offsetSeconds: offsetSeconds ?? this.offsetSeconds,
      isTriggered: isTriggered ?? this.isTriggered,
      syncId: syncId ?? this.syncId,
      parentSyncId: parentSyncId ?? this.parentSyncId,
      serverRev: serverRev ?? this.serverRev,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (parentType.present) {
      map['parent_type'] = Variable<String>(parentType.value);
    }
    if (parentId.present) {
      map['parent_id'] = Variable<int>(parentId.value);
    }
    if (triggerTime.present) {
      map['trigger_time'] = Variable<DateTime>(triggerTime.value);
    }
    if (offsetSeconds.present) {
      map['offset_seconds'] = Variable<int>(offsetSeconds.value);
    }
    if (isTriggered.present) {
      map['is_triggered'] = Variable<bool>(isTriggered.value);
    }
    if (syncId.present) {
      map['sync_id'] = Variable<String>(syncId.value);
    }
    if (parentSyncId.present) {
      map['parent_sync_id'] = Variable<String>(parentSyncId.value);
    }
    if (serverRev.present) {
      map['server_rev'] = Variable<int>(serverRev.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RemindersCompanion(')
          ..write('id: $id, ')
          ..write('parentType: $parentType, ')
          ..write('parentId: $parentId, ')
          ..write('triggerTime: $triggerTime, ')
          ..write('offsetSeconds: $offsetSeconds, ')
          ..write('isTriggered: $isTriggered, ')
          ..write('syncId: $syncId, ')
          ..write('parentSyncId: $parentSyncId, ')
          ..write('serverRev: $serverRev')
          ..write(')'))
        .toString();
  }
}

class $SyncOutboxTable extends SyncOutbox
    with TableInfo<$SyncOutboxTable, SyncOutboxEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncOutboxTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _opIdMeta = const VerificationMeta('opId');
  @override
  late final GeneratedColumn<String> opId = GeneratedColumn<String>(
    'op_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _recordIdMeta = const VerificationMeta(
    'recordId',
  );
  @override
  late final GeneratedColumn<String> recordId = GeneratedColumn<String>(
    'record_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _opMeta = const VerificationMeta('op');
  @override
  late final GeneratedColumn<String> op = GeneratedColumn<String>(
    'op',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadJsonMeta = const VerificationMeta(
    'payloadJson',
  );
  @override
  late final GeneratedColumn<String> payloadJson = GeneratedColumn<String>(
    'payload_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _baseRevMeta = const VerificationMeta(
    'baseRev',
  );
  @override
  late final GeneratedColumn<int> baseRev = GeneratedColumn<int>(
    'base_rev',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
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
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    opId,
    recordId,
    type,
    op,
    payloadJson,
    baseRev,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_outbox';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncOutboxEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('op_id')) {
      context.handle(
        _opIdMeta,
        opId.isAcceptableOrUnknown(data['op_id']!, _opIdMeta),
      );
    } else if (isInserting) {
      context.missing(_opIdMeta);
    }
    if (data.containsKey('record_id')) {
      context.handle(
        _recordIdMeta,
        recordId.isAcceptableOrUnknown(data['record_id']!, _recordIdMeta),
      );
    } else if (isInserting) {
      context.missing(_recordIdMeta);
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('op')) {
      context.handle(_opMeta, op.isAcceptableOrUnknown(data['op']!, _opMeta));
    } else if (isInserting) {
      context.missing(_opMeta);
    }
    if (data.containsKey('payload_json')) {
      context.handle(
        _payloadJsonMeta,
        payloadJson.isAcceptableOrUnknown(
          data['payload_json']!,
          _payloadJsonMeta,
        ),
      );
    }
    if (data.containsKey('base_rev')) {
      context.handle(
        _baseRevMeta,
        baseRev.isAcceptableOrUnknown(data['base_rev']!, _baseRevMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {opId};
  @override
  SyncOutboxEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncOutboxEntry(
      opId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}op_id'],
      )!,
      recordId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}record_id'],
      )!,
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      op: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}op'],
      )!,
      payloadJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload_json'],
      ),
      baseRev: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}base_rev'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $SyncOutboxTable createAlias(String alias) {
    return $SyncOutboxTable(attachedDatabase, alias);
  }
}

class SyncOutboxEntry extends DataClass implements Insertable<SyncOutboxEntry> {
  final String opId;
  final String recordId;
  final String type;
  final String op;
  final String? payloadJson;
  final int? baseRev;
  final DateTime createdAt;
  const SyncOutboxEntry({
    required this.opId,
    required this.recordId,
    required this.type,
    required this.op,
    this.payloadJson,
    this.baseRev,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['op_id'] = Variable<String>(opId);
    map['record_id'] = Variable<String>(recordId);
    map['type'] = Variable<String>(type);
    map['op'] = Variable<String>(op);
    if (!nullToAbsent || payloadJson != null) {
      map['payload_json'] = Variable<String>(payloadJson);
    }
    if (!nullToAbsent || baseRev != null) {
      map['base_rev'] = Variable<int>(baseRev);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  SyncOutboxCompanion toCompanion(bool nullToAbsent) {
    return SyncOutboxCompanion(
      opId: Value(opId),
      recordId: Value(recordId),
      type: Value(type),
      op: Value(op),
      payloadJson: payloadJson == null && nullToAbsent
          ? const Value.absent()
          : Value(payloadJson),
      baseRev: baseRev == null && nullToAbsent
          ? const Value.absent()
          : Value(baseRev),
      createdAt: Value(createdAt),
    );
  }

  factory SyncOutboxEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncOutboxEntry(
      opId: serializer.fromJson<String>(json['opId']),
      recordId: serializer.fromJson<String>(json['recordId']),
      type: serializer.fromJson<String>(json['type']),
      op: serializer.fromJson<String>(json['op']),
      payloadJson: serializer.fromJson<String?>(json['payloadJson']),
      baseRev: serializer.fromJson<int?>(json['baseRev']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'opId': serializer.toJson<String>(opId),
      'recordId': serializer.toJson<String>(recordId),
      'type': serializer.toJson<String>(type),
      'op': serializer.toJson<String>(op),
      'payloadJson': serializer.toJson<String?>(payloadJson),
      'baseRev': serializer.toJson<int?>(baseRev),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  SyncOutboxEntry copyWith({
    String? opId,
    String? recordId,
    String? type,
    String? op,
    Value<String?> payloadJson = const Value.absent(),
    Value<int?> baseRev = const Value.absent(),
    DateTime? createdAt,
  }) => SyncOutboxEntry(
    opId: opId ?? this.opId,
    recordId: recordId ?? this.recordId,
    type: type ?? this.type,
    op: op ?? this.op,
    payloadJson: payloadJson.present ? payloadJson.value : this.payloadJson,
    baseRev: baseRev.present ? baseRev.value : this.baseRev,
    createdAt: createdAt ?? this.createdAt,
  );
  SyncOutboxEntry copyWithCompanion(SyncOutboxCompanion data) {
    return SyncOutboxEntry(
      opId: data.opId.present ? data.opId.value : this.opId,
      recordId: data.recordId.present ? data.recordId.value : this.recordId,
      type: data.type.present ? data.type.value : this.type,
      op: data.op.present ? data.op.value : this.op,
      payloadJson: data.payloadJson.present
          ? data.payloadJson.value
          : this.payloadJson,
      baseRev: data.baseRev.present ? data.baseRev.value : this.baseRev,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncOutboxEntry(')
          ..write('opId: $opId, ')
          ..write('recordId: $recordId, ')
          ..write('type: $type, ')
          ..write('op: $op, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('baseRev: $baseRev, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(opId, recordId, type, op, payloadJson, baseRev, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncOutboxEntry &&
          other.opId == this.opId &&
          other.recordId == this.recordId &&
          other.type == this.type &&
          other.op == this.op &&
          other.payloadJson == this.payloadJson &&
          other.baseRev == this.baseRev &&
          other.createdAt == this.createdAt);
}

class SyncOutboxCompanion extends UpdateCompanion<SyncOutboxEntry> {
  final Value<String> opId;
  final Value<String> recordId;
  final Value<String> type;
  final Value<String> op;
  final Value<String?> payloadJson;
  final Value<int?> baseRev;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const SyncOutboxCompanion({
    this.opId = const Value.absent(),
    this.recordId = const Value.absent(),
    this.type = const Value.absent(),
    this.op = const Value.absent(),
    this.payloadJson = const Value.absent(),
    this.baseRev = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncOutboxCompanion.insert({
    required String opId,
    required String recordId,
    required String type,
    required String op,
    this.payloadJson = const Value.absent(),
    this.baseRev = const Value.absent(),
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  }) : opId = Value(opId),
       recordId = Value(recordId),
       type = Value(type),
       op = Value(op),
       createdAt = Value(createdAt);
  static Insertable<SyncOutboxEntry> custom({
    Expression<String>? opId,
    Expression<String>? recordId,
    Expression<String>? type,
    Expression<String>? op,
    Expression<String>? payloadJson,
    Expression<int>? baseRev,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (opId != null) 'op_id': opId,
      if (recordId != null) 'record_id': recordId,
      if (type != null) 'type': type,
      if (op != null) 'op': op,
      if (payloadJson != null) 'payload_json': payloadJson,
      if (baseRev != null) 'base_rev': baseRev,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncOutboxCompanion copyWith({
    Value<String>? opId,
    Value<String>? recordId,
    Value<String>? type,
    Value<String>? op,
    Value<String?>? payloadJson,
    Value<int?>? baseRev,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return SyncOutboxCompanion(
      opId: opId ?? this.opId,
      recordId: recordId ?? this.recordId,
      type: type ?? this.type,
      op: op ?? this.op,
      payloadJson: payloadJson ?? this.payloadJson,
      baseRev: baseRev ?? this.baseRev,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (opId.present) {
      map['op_id'] = Variable<String>(opId.value);
    }
    if (recordId.present) {
      map['record_id'] = Variable<String>(recordId.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (op.present) {
      map['op'] = Variable<String>(op.value);
    }
    if (payloadJson.present) {
      map['payload_json'] = Variable<String>(payloadJson.value);
    }
    if (baseRev.present) {
      map['base_rev'] = Variable<int>(baseRev.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncOutboxCompanion(')
          ..write('opId: $opId, ')
          ..write('recordId: $recordId, ')
          ..write('type: $type, ')
          ..write('op: $op, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('baseRev: $baseRev, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TaskAllocationsTable extends TaskAllocations
    with TableInfo<$TaskAllocationsTable, TaskAllocation> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TaskAllocationsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _todoIdMeta = const VerificationMeta('todoId');
  @override
  late final GeneratedColumn<int> todoId = GeneratedColumn<int>(
    'todo_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES todos (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _todoSyncIdMeta = const VerificationMeta(
    'todoSyncId',
  );
  @override
  late final GeneratedColumn<String> todoSyncId = GeneratedColumn<String>(
    'todo_sync_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _occurrenceIdMeta = const VerificationMeta(
    'occurrenceId',
  );
  @override
  late final GeneratedColumn<String> occurrenceId = GeneratedColumn<String>(
    'occurrence_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> startAt =
      GeneratedColumn<int>(
        'start_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($TaskAllocationsTable.$converterstartAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> endAt =
      GeneratedColumn<int>(
        'end_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($TaskAllocationsTable.$converterendAt);
  static const VerificationMeta _stateMeta = const VerificationMeta('state');
  @override
  late final GeneratedColumn<String> state = GeneratedColumn<String>(
    'state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('active'),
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
  static const VerificationMeta _syncIdMeta = const VerificationMeta('syncId');
  @override
  late final GeneratedColumn<String> syncId = GeneratedColumn<String>(
    'sync_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _serverRevMeta = const VerificationMeta(
    'serverRev',
  );
  @override
  late final GeneratedColumn<int> serverRev = GeneratedColumn<int>(
    'server_rev',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    todoId,
    todoSyncId,
    occurrenceId,
    startAt,
    endAt,
    state,
    createdAt,
    updatedAt,
    syncId,
    serverRev,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'task_allocations';
  @override
  VerificationContext validateIntegrity(
    Insertable<TaskAllocation> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('todo_id')) {
      context.handle(
        _todoIdMeta,
        todoId.isAcceptableOrUnknown(data['todo_id']!, _todoIdMeta),
      );
    }
    if (data.containsKey('todo_sync_id')) {
      context.handle(
        _todoSyncIdMeta,
        todoSyncId.isAcceptableOrUnknown(
          data['todo_sync_id']!,
          _todoSyncIdMeta,
        ),
      );
    }
    if (data.containsKey('occurrence_id')) {
      context.handle(
        _occurrenceIdMeta,
        occurrenceId.isAcceptableOrUnknown(
          data['occurrence_id']!,
          _occurrenceIdMeta,
        ),
      );
    }
    if (data.containsKey('state')) {
      context.handle(
        _stateMeta,
        state.isAcceptableOrUnknown(data['state']!, _stateMeta),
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
    if (data.containsKey('sync_id')) {
      context.handle(
        _syncIdMeta,
        syncId.isAcceptableOrUnknown(data['sync_id']!, _syncIdMeta),
      );
    }
    if (data.containsKey('server_rev')) {
      context.handle(
        _serverRevMeta,
        serverRev.isAcceptableOrUnknown(data['server_rev']!, _serverRevMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TaskAllocation map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TaskAllocation(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      todoId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}todo_id'],
      ),
      todoSyncId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}todo_sync_id'],
      ),
      occurrenceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}occurrence_id'],
      ),
      startAt: $TaskAllocationsTable.$converterstartAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}start_at'],
        )!,
      ),
      endAt: $TaskAllocationsTable.$converterendAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}end_at'],
        )!,
      ),
      state: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}state'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      syncId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_id'],
      ),
      serverRev: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}server_rev'],
      )!,
    );
  }

  @override
  $TaskAllocationsTable createAlias(String alias) {
    return $TaskAllocationsTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $converterstartAt =
      const TaskAllocationInstantConverter();
  static TypeConverter<DateTime, int> $converterendAt =
      const TaskAllocationInstantConverter();
}

class TaskAllocation extends DataClass implements Insertable<TaskAllocation> {
  final int id;
  final int? todoId;
  final String? todoSyncId;
  final String? occurrenceId;
  final DateTime startAt;
  final DateTime endAt;
  final String state;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? syncId;
  final int serverRev;
  const TaskAllocation({
    required this.id,
    this.todoId,
    this.todoSyncId,
    this.occurrenceId,
    required this.startAt,
    required this.endAt,
    required this.state,
    required this.createdAt,
    required this.updatedAt,
    this.syncId,
    required this.serverRev,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || todoId != null) {
      map['todo_id'] = Variable<int>(todoId);
    }
    if (!nullToAbsent || todoSyncId != null) {
      map['todo_sync_id'] = Variable<String>(todoSyncId);
    }
    if (!nullToAbsent || occurrenceId != null) {
      map['occurrence_id'] = Variable<String>(occurrenceId);
    }
    {
      map['start_at'] = Variable<int>(
        $TaskAllocationsTable.$converterstartAt.toSql(startAt),
      );
    }
    {
      map['end_at'] = Variable<int>(
        $TaskAllocationsTable.$converterendAt.toSql(endAt),
      );
    }
    map['state'] = Variable<String>(state);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || syncId != null) {
      map['sync_id'] = Variable<String>(syncId);
    }
    map['server_rev'] = Variable<int>(serverRev);
    return map;
  }

  TaskAllocationsCompanion toCompanion(bool nullToAbsent) {
    return TaskAllocationsCompanion(
      id: Value(id),
      todoId: todoId == null && nullToAbsent
          ? const Value.absent()
          : Value(todoId),
      todoSyncId: todoSyncId == null && nullToAbsent
          ? const Value.absent()
          : Value(todoSyncId),
      occurrenceId: occurrenceId == null && nullToAbsent
          ? const Value.absent()
          : Value(occurrenceId),
      startAt: Value(startAt),
      endAt: Value(endAt),
      state: Value(state),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      syncId: syncId == null && nullToAbsent
          ? const Value.absent()
          : Value(syncId),
      serverRev: Value(serverRev),
    );
  }

  factory TaskAllocation.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TaskAllocation(
      id: serializer.fromJson<int>(json['id']),
      todoId: serializer.fromJson<int?>(json['todoId']),
      todoSyncId: serializer.fromJson<String?>(json['todoSyncId']),
      occurrenceId: serializer.fromJson<String?>(json['occurrenceId']),
      startAt: serializer.fromJson<DateTime>(json['startAt']),
      endAt: serializer.fromJson<DateTime>(json['endAt']),
      state: serializer.fromJson<String>(json['state']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      syncId: serializer.fromJson<String?>(json['syncId']),
      serverRev: serializer.fromJson<int>(json['serverRev']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'todoId': serializer.toJson<int?>(todoId),
      'todoSyncId': serializer.toJson<String?>(todoSyncId),
      'occurrenceId': serializer.toJson<String?>(occurrenceId),
      'startAt': serializer.toJson<DateTime>(startAt),
      'endAt': serializer.toJson<DateTime>(endAt),
      'state': serializer.toJson<String>(state),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'syncId': serializer.toJson<String?>(syncId),
      'serverRev': serializer.toJson<int>(serverRev),
    };
  }

  TaskAllocation copyWith({
    int? id,
    Value<int?> todoId = const Value.absent(),
    Value<String?> todoSyncId = const Value.absent(),
    Value<String?> occurrenceId = const Value.absent(),
    DateTime? startAt,
    DateTime? endAt,
    String? state,
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<String?> syncId = const Value.absent(),
    int? serverRev,
  }) => TaskAllocation(
    id: id ?? this.id,
    todoId: todoId.present ? todoId.value : this.todoId,
    todoSyncId: todoSyncId.present ? todoSyncId.value : this.todoSyncId,
    occurrenceId: occurrenceId.present ? occurrenceId.value : this.occurrenceId,
    startAt: startAt ?? this.startAt,
    endAt: endAt ?? this.endAt,
    state: state ?? this.state,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    syncId: syncId.present ? syncId.value : this.syncId,
    serverRev: serverRev ?? this.serverRev,
  );
  TaskAllocation copyWithCompanion(TaskAllocationsCompanion data) {
    return TaskAllocation(
      id: data.id.present ? data.id.value : this.id,
      todoId: data.todoId.present ? data.todoId.value : this.todoId,
      todoSyncId: data.todoSyncId.present
          ? data.todoSyncId.value
          : this.todoSyncId,
      occurrenceId: data.occurrenceId.present
          ? data.occurrenceId.value
          : this.occurrenceId,
      startAt: data.startAt.present ? data.startAt.value : this.startAt,
      endAt: data.endAt.present ? data.endAt.value : this.endAt,
      state: data.state.present ? data.state.value : this.state,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      syncId: data.syncId.present ? data.syncId.value : this.syncId,
      serverRev: data.serverRev.present ? data.serverRev.value : this.serverRev,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TaskAllocation(')
          ..write('id: $id, ')
          ..write('todoId: $todoId, ')
          ..write('todoSyncId: $todoSyncId, ')
          ..write('occurrenceId: $occurrenceId, ')
          ..write('startAt: $startAt, ')
          ..write('endAt: $endAt, ')
          ..write('state: $state, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('syncId: $syncId, ')
          ..write('serverRev: $serverRev')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    todoId,
    todoSyncId,
    occurrenceId,
    startAt,
    endAt,
    state,
    createdAt,
    updatedAt,
    syncId,
    serverRev,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TaskAllocation &&
          other.id == this.id &&
          other.todoId == this.todoId &&
          other.todoSyncId == this.todoSyncId &&
          other.occurrenceId == this.occurrenceId &&
          other.startAt == this.startAt &&
          other.endAt == this.endAt &&
          other.state == this.state &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.syncId == this.syncId &&
          other.serverRev == this.serverRev);
}

class TaskAllocationsCompanion extends UpdateCompanion<TaskAllocation> {
  final Value<int> id;
  final Value<int?> todoId;
  final Value<String?> todoSyncId;
  final Value<String?> occurrenceId;
  final Value<DateTime> startAt;
  final Value<DateTime> endAt;
  final Value<String> state;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<String?> syncId;
  final Value<int> serverRev;
  const TaskAllocationsCompanion({
    this.id = const Value.absent(),
    this.todoId = const Value.absent(),
    this.todoSyncId = const Value.absent(),
    this.occurrenceId = const Value.absent(),
    this.startAt = const Value.absent(),
    this.endAt = const Value.absent(),
    this.state = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.syncId = const Value.absent(),
    this.serverRev = const Value.absent(),
  });
  TaskAllocationsCompanion.insert({
    this.id = const Value.absent(),
    this.todoId = const Value.absent(),
    this.todoSyncId = const Value.absent(),
    this.occurrenceId = const Value.absent(),
    required DateTime startAt,
    required DateTime endAt,
    this.state = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.syncId = const Value.absent(),
    this.serverRev = const Value.absent(),
  }) : startAt = Value(startAt),
       endAt = Value(endAt);
  static Insertable<TaskAllocation> custom({
    Expression<int>? id,
    Expression<int>? todoId,
    Expression<String>? todoSyncId,
    Expression<String>? occurrenceId,
    Expression<int>? startAt,
    Expression<int>? endAt,
    Expression<String>? state,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<String>? syncId,
    Expression<int>? serverRev,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (todoId != null) 'todo_id': todoId,
      if (todoSyncId != null) 'todo_sync_id': todoSyncId,
      if (occurrenceId != null) 'occurrence_id': occurrenceId,
      if (startAt != null) 'start_at': startAt,
      if (endAt != null) 'end_at': endAt,
      if (state != null) 'state': state,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (syncId != null) 'sync_id': syncId,
      if (serverRev != null) 'server_rev': serverRev,
    });
  }

  TaskAllocationsCompanion copyWith({
    Value<int>? id,
    Value<int?>? todoId,
    Value<String?>? todoSyncId,
    Value<String?>? occurrenceId,
    Value<DateTime>? startAt,
    Value<DateTime>? endAt,
    Value<String>? state,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<String?>? syncId,
    Value<int>? serverRev,
  }) {
    return TaskAllocationsCompanion(
      id: id ?? this.id,
      todoId: todoId ?? this.todoId,
      todoSyncId: todoSyncId ?? this.todoSyncId,
      occurrenceId: occurrenceId ?? this.occurrenceId,
      startAt: startAt ?? this.startAt,
      endAt: endAt ?? this.endAt,
      state: state ?? this.state,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncId: syncId ?? this.syncId,
      serverRev: serverRev ?? this.serverRev,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (todoId.present) {
      map['todo_id'] = Variable<int>(todoId.value);
    }
    if (todoSyncId.present) {
      map['todo_sync_id'] = Variable<String>(todoSyncId.value);
    }
    if (occurrenceId.present) {
      map['occurrence_id'] = Variable<String>(occurrenceId.value);
    }
    if (startAt.present) {
      map['start_at'] = Variable<int>(
        $TaskAllocationsTable.$converterstartAt.toSql(startAt.value),
      );
    }
    if (endAt.present) {
      map['end_at'] = Variable<int>(
        $TaskAllocationsTable.$converterendAt.toSql(endAt.value),
      );
    }
    if (state.present) {
      map['state'] = Variable<String>(state.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (syncId.present) {
      map['sync_id'] = Variable<String>(syncId.value);
    }
    if (serverRev.present) {
      map['server_rev'] = Variable<int>(serverRev.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TaskAllocationsCompanion(')
          ..write('id: $id, ')
          ..write('todoId: $todoId, ')
          ..write('todoSyncId: $todoSyncId, ')
          ..write('occurrenceId: $occurrenceId, ')
          ..write('startAt: $startAt, ')
          ..write('endAt: $endAt, ')
          ..write('state: $state, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('syncId: $syncId, ')
          ..write('serverRev: $serverRev')
          ..write(')'))
        .toString();
  }
}

class $TaskInstanceStatesTable extends TaskInstanceStates
    with TableInfo<$TaskInstanceStatesTable, TaskInstanceState> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TaskInstanceStatesTable(this.attachedDatabase, [this._alias]);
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
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _todoSyncIdMeta = const VerificationMeta(
    'todoSyncId',
  );
  @override
  late final GeneratedColumn<String> todoSyncId = GeneratedColumn<String>(
    'todo_sync_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _todoIdMeta = const VerificationMeta('todoId');
  @override
  late final GeneratedColumn<int> todoId = GeneratedColumn<int>(
    'todo_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _occurrenceIdMeta = const VerificationMeta(
    'occurrenceId',
  );
  @override
  late final GeneratedColumn<String> occurrenceId = GeneratedColumn<String>(
    'occurrence_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('completed'),
  );
  static const VerificationMeta _completedAtMeta = const VerificationMeta(
    'completedAt',
  );
  @override
  late final GeneratedColumn<DateTime> completedAt = GeneratedColumn<DateTime>(
    'completed_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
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
  static const VerificationMeta _serverRevMeta = const VerificationMeta(
    'serverRev',
  );
  @override
  late final GeneratedColumn<int> serverRev = GeneratedColumn<int>(
    'server_rev',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    syncId,
    todoSyncId,
    todoId,
    occurrenceId,
    status,
    completedAt,
    updatedAt,
    serverRev,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'task_instance_states';
  @override
  VerificationContext validateIntegrity(
    Insertable<TaskInstanceState> instance, {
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
    } else if (isInserting) {
      context.missing(_syncIdMeta);
    }
    if (data.containsKey('todo_sync_id')) {
      context.handle(
        _todoSyncIdMeta,
        todoSyncId.isAcceptableOrUnknown(
          data['todo_sync_id']!,
          _todoSyncIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_todoSyncIdMeta);
    }
    if (data.containsKey('todo_id')) {
      context.handle(
        _todoIdMeta,
        todoId.isAcceptableOrUnknown(data['todo_id']!, _todoIdMeta),
      );
    }
    if (data.containsKey('occurrence_id')) {
      context.handle(
        _occurrenceIdMeta,
        occurrenceId.isAcceptableOrUnknown(
          data['occurrence_id']!,
          _occurrenceIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_occurrenceIdMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('completed_at')) {
      context.handle(
        _completedAtMeta,
        completedAt.isAcceptableOrUnknown(
          data['completed_at']!,
          _completedAtMeta,
        ),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    if (data.containsKey('server_rev')) {
      context.handle(
        _serverRevMeta,
        serverRev.isAcceptableOrUnknown(data['server_rev']!, _serverRevMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {todoSyncId, occurrenceId},
  ];
  @override
  TaskInstanceState map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TaskInstanceState(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      syncId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_id'],
      )!,
      todoSyncId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}todo_sync_id'],
      )!,
      todoId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}todo_id'],
      ),
      occurrenceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}occurrence_id'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      completedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}completed_at'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      serverRev: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}server_rev'],
      )!,
    );
  }

  @override
  $TaskInstanceStatesTable createAlias(String alias) {
    return $TaskInstanceStatesTable(attachedDatabase, alias);
  }
}

class TaskInstanceState extends DataClass
    implements Insertable<TaskInstanceState> {
  final int id;
  final String syncId;
  final String todoSyncId;
  final int? todoId;
  final String occurrenceId;
  final String status;
  final DateTime? completedAt;
  final DateTime updatedAt;
  final int serverRev;
  const TaskInstanceState({
    required this.id,
    required this.syncId,
    required this.todoSyncId,
    this.todoId,
    required this.occurrenceId,
    required this.status,
    this.completedAt,
    required this.updatedAt,
    required this.serverRev,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['sync_id'] = Variable<String>(syncId);
    map['todo_sync_id'] = Variable<String>(todoSyncId);
    if (!nullToAbsent || todoId != null) {
      map['todo_id'] = Variable<int>(todoId);
    }
    map['occurrence_id'] = Variable<String>(occurrenceId);
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || completedAt != null) {
      map['completed_at'] = Variable<DateTime>(completedAt);
    }
    map['updated_at'] = Variable<DateTime>(updatedAt);
    map['server_rev'] = Variable<int>(serverRev);
    return map;
  }

  TaskInstanceStatesCompanion toCompanion(bool nullToAbsent) {
    return TaskInstanceStatesCompanion(
      id: Value(id),
      syncId: Value(syncId),
      todoSyncId: Value(todoSyncId),
      todoId: todoId == null && nullToAbsent
          ? const Value.absent()
          : Value(todoId),
      occurrenceId: Value(occurrenceId),
      status: Value(status),
      completedAt: completedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(completedAt),
      updatedAt: Value(updatedAt),
      serverRev: Value(serverRev),
    );
  }

  factory TaskInstanceState.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TaskInstanceState(
      id: serializer.fromJson<int>(json['id']),
      syncId: serializer.fromJson<String>(json['syncId']),
      todoSyncId: serializer.fromJson<String>(json['todoSyncId']),
      todoId: serializer.fromJson<int?>(json['todoId']),
      occurrenceId: serializer.fromJson<String>(json['occurrenceId']),
      status: serializer.fromJson<String>(json['status']),
      completedAt: serializer.fromJson<DateTime?>(json['completedAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      serverRev: serializer.fromJson<int>(json['serverRev']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'syncId': serializer.toJson<String>(syncId),
      'todoSyncId': serializer.toJson<String>(todoSyncId),
      'todoId': serializer.toJson<int?>(todoId),
      'occurrenceId': serializer.toJson<String>(occurrenceId),
      'status': serializer.toJson<String>(status),
      'completedAt': serializer.toJson<DateTime?>(completedAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'serverRev': serializer.toJson<int>(serverRev),
    };
  }

  TaskInstanceState copyWith({
    int? id,
    String? syncId,
    String? todoSyncId,
    Value<int?> todoId = const Value.absent(),
    String? occurrenceId,
    String? status,
    Value<DateTime?> completedAt = const Value.absent(),
    DateTime? updatedAt,
    int? serverRev,
  }) => TaskInstanceState(
    id: id ?? this.id,
    syncId: syncId ?? this.syncId,
    todoSyncId: todoSyncId ?? this.todoSyncId,
    todoId: todoId.present ? todoId.value : this.todoId,
    occurrenceId: occurrenceId ?? this.occurrenceId,
    status: status ?? this.status,
    completedAt: completedAt.present ? completedAt.value : this.completedAt,
    updatedAt: updatedAt ?? this.updatedAt,
    serverRev: serverRev ?? this.serverRev,
  );
  TaskInstanceState copyWithCompanion(TaskInstanceStatesCompanion data) {
    return TaskInstanceState(
      id: data.id.present ? data.id.value : this.id,
      syncId: data.syncId.present ? data.syncId.value : this.syncId,
      todoSyncId: data.todoSyncId.present
          ? data.todoSyncId.value
          : this.todoSyncId,
      todoId: data.todoId.present ? data.todoId.value : this.todoId,
      occurrenceId: data.occurrenceId.present
          ? data.occurrenceId.value
          : this.occurrenceId,
      status: data.status.present ? data.status.value : this.status,
      completedAt: data.completedAt.present
          ? data.completedAt.value
          : this.completedAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      serverRev: data.serverRev.present ? data.serverRev.value : this.serverRev,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TaskInstanceState(')
          ..write('id: $id, ')
          ..write('syncId: $syncId, ')
          ..write('todoSyncId: $todoSyncId, ')
          ..write('todoId: $todoId, ')
          ..write('occurrenceId: $occurrenceId, ')
          ..write('status: $status, ')
          ..write('completedAt: $completedAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('serverRev: $serverRev')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    syncId,
    todoSyncId,
    todoId,
    occurrenceId,
    status,
    completedAt,
    updatedAt,
    serverRev,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TaskInstanceState &&
          other.id == this.id &&
          other.syncId == this.syncId &&
          other.todoSyncId == this.todoSyncId &&
          other.todoId == this.todoId &&
          other.occurrenceId == this.occurrenceId &&
          other.status == this.status &&
          other.completedAt == this.completedAt &&
          other.updatedAt == this.updatedAt &&
          other.serverRev == this.serverRev);
}

class TaskInstanceStatesCompanion extends UpdateCompanion<TaskInstanceState> {
  final Value<int> id;
  final Value<String> syncId;
  final Value<String> todoSyncId;
  final Value<int?> todoId;
  final Value<String> occurrenceId;
  final Value<String> status;
  final Value<DateTime?> completedAt;
  final Value<DateTime> updatedAt;
  final Value<int> serverRev;
  const TaskInstanceStatesCompanion({
    this.id = const Value.absent(),
    this.syncId = const Value.absent(),
    this.todoSyncId = const Value.absent(),
    this.todoId = const Value.absent(),
    this.occurrenceId = const Value.absent(),
    this.status = const Value.absent(),
    this.completedAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.serverRev = const Value.absent(),
  });
  TaskInstanceStatesCompanion.insert({
    this.id = const Value.absent(),
    required String syncId,
    required String todoSyncId,
    this.todoId = const Value.absent(),
    required String occurrenceId,
    this.status = const Value.absent(),
    this.completedAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.serverRev = const Value.absent(),
  }) : syncId = Value(syncId),
       todoSyncId = Value(todoSyncId),
       occurrenceId = Value(occurrenceId);
  static Insertable<TaskInstanceState> custom({
    Expression<int>? id,
    Expression<String>? syncId,
    Expression<String>? todoSyncId,
    Expression<int>? todoId,
    Expression<String>? occurrenceId,
    Expression<String>? status,
    Expression<DateTime>? completedAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? serverRev,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (syncId != null) 'sync_id': syncId,
      if (todoSyncId != null) 'todo_sync_id': todoSyncId,
      if (todoId != null) 'todo_id': todoId,
      if (occurrenceId != null) 'occurrence_id': occurrenceId,
      if (status != null) 'status': status,
      if (completedAt != null) 'completed_at': completedAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (serverRev != null) 'server_rev': serverRev,
    });
  }

  TaskInstanceStatesCompanion copyWith({
    Value<int>? id,
    Value<String>? syncId,
    Value<String>? todoSyncId,
    Value<int?>? todoId,
    Value<String>? occurrenceId,
    Value<String>? status,
    Value<DateTime?>? completedAt,
    Value<DateTime>? updatedAt,
    Value<int>? serverRev,
  }) {
    return TaskInstanceStatesCompanion(
      id: id ?? this.id,
      syncId: syncId ?? this.syncId,
      todoSyncId: todoSyncId ?? this.todoSyncId,
      todoId: todoId ?? this.todoId,
      occurrenceId: occurrenceId ?? this.occurrenceId,
      status: status ?? this.status,
      completedAt: completedAt ?? this.completedAt,
      updatedAt: updatedAt ?? this.updatedAt,
      serverRev: serverRev ?? this.serverRev,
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
    if (todoSyncId.present) {
      map['todo_sync_id'] = Variable<String>(todoSyncId.value);
    }
    if (todoId.present) {
      map['todo_id'] = Variable<int>(todoId.value);
    }
    if (occurrenceId.present) {
      map['occurrence_id'] = Variable<String>(occurrenceId.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (completedAt.present) {
      map['completed_at'] = Variable<DateTime>(completedAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (serverRev.present) {
      map['server_rev'] = Variable<int>(serverRev.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TaskInstanceStatesCompanion(')
          ..write('id: $id, ')
          ..write('syncId: $syncId, ')
          ..write('todoSyncId: $todoSyncId, ')
          ..write('todoId: $todoId, ')
          ..write('occurrenceId: $occurrenceId, ')
          ..write('status: $status, ')
          ..write('completedAt: $completedAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('serverRev: $serverRev')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $CalendarsTable calendars = $CalendarsTable(this);
  late final $EventsTable events = $EventsTable(this);
  late final $TodosTable todos = $TodosTable(this);
  late final $TagsTable tags = $TagsTable(this);
  late final $EventTagsTable eventTags = $EventTagsTable(this);
  late final $TodoTagsTable todoTags = $TodoTagsTable(this);
  late final $AttachmentsTable attachments = $AttachmentsTable(this);
  late final $RemindersTable reminders = $RemindersTable(this);
  late final $SyncOutboxTable syncOutbox = $SyncOutboxTable(this);
  late final $TaskAllocationsTable taskAllocations = $TaskAllocationsTable(
    this,
  );
  late final $TaskInstanceStatesTable taskInstanceStates =
      $TaskInstanceStatesTable(this);
  late final Index taskAllocationsTodoId = Index(
    'task_allocations_todo_id',
    'CREATE INDEX task_allocations_todo_id ON task_allocations (todo_id)',
  );
  late final Index taskAllocationsTodoSyncId = Index(
    'task_allocations_todo_sync_id',
    'CREATE INDEX task_allocations_todo_sync_id ON task_allocations (todo_sync_id)',
  );
  late final Index taskAllocationsSyncId = Index(
    'task_allocations_sync_id',
    'CREATE INDEX task_allocations_sync_id ON task_allocations (sync_id)',
  );
  late final Index taskAllocationsTimeRange = Index(
    'task_allocations_time_range',
    'CREATE INDEX task_allocations_time_range ON task_allocations (start_at, end_at)',
  );
  late final CalendarsDao calendarsDao = CalendarsDao(this as AppDatabase);
  late final EventsDao eventsDao = EventsDao(this as AppDatabase);
  late final TodosDao todosDao = TodosDao(this as AppDatabase);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    calendars,
    events,
    todos,
    tags,
    eventTags,
    todoTags,
    attachments,
    reminders,
    syncOutbox,
    taskAllocations,
    taskInstanceStates,
    taskAllocationsTodoId,
    taskAllocationsTodoSyncId,
    taskAllocationsSyncId,
    taskAllocationsTimeRange,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'todos',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('task_allocations', kind: UpdateKind.delete)],
    ),
  ]);
}

typedef $$CalendarsTableCreateCompanionBuilder =
    CalendarsCompanion Function({
      Value<int> id,
      required String name,
      Value<String> color,
      Value<String> timezone,
      Value<DateTime?> lastSyncedAt,
      Value<bool> isActive,
      Value<int> sortOrder,
      Value<bool> isDefault,
      Value<String?> syncId,
      Value<int> serverRev,
    });
typedef $$CalendarsTableUpdateCompanionBuilder =
    CalendarsCompanion Function({
      Value<int> id,
      Value<String> name,
      Value<String> color,
      Value<String> timezone,
      Value<DateTime?> lastSyncedAt,
      Value<bool> isActive,
      Value<int> sortOrder,
      Value<bool> isDefault,
      Value<String?> syncId,
      Value<int> serverRev,
    });

final class $$CalendarsTableReferences
    extends BaseReferences<_$AppDatabase, $CalendarsTable, Calendar> {
  $$CalendarsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$EventsTable, List<Event>> _eventsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.events,
    aliasName: $_aliasNameGenerator(db.calendars.id, db.events.calendarId),
  );

  $$EventsTableProcessedTableManager get eventsRefs {
    final manager = $$EventsTableTableManager(
      $_db,
      $_db.events,
    ).filter((f) => f.calendarId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_eventsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$TodosTable, List<Todo>> _todosRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.todos,
    aliasName: $_aliasNameGenerator(db.calendars.id, db.todos.calendarId),
  );

  $$TodosTableProcessedTableManager get todosRefs {
    final manager = $$TodosTableTableManager(
      $_db,
      $_db.todos,
    ).filter((f) => f.calendarId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_todosRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$CalendarsTableFilterComposer
    extends Composer<_$AppDatabase, $CalendarsTable> {
  $$CalendarsTableFilterComposer({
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

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get color => $composableBuilder(
    column: $table.color,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get timezone => $composableBuilder(
    column: $table.timezone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastSyncedAt => $composableBuilder(
    column: $table.lastSyncedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isDefault => $composableBuilder(
    column: $table.isDefault,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncId => $composableBuilder(
    column: $table.syncId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get serverRev => $composableBuilder(
    column: $table.serverRev,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> eventsRefs(
    Expression<bool> Function($$EventsTableFilterComposer f) f,
  ) {
    final $$EventsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.events,
      getReferencedColumn: (t) => t.calendarId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$EventsTableFilterComposer(
            $db: $db,
            $table: $db.events,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> todosRefs(
    Expression<bool> Function($$TodosTableFilterComposer f) f,
  ) {
    final $$TodosTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.todos,
      getReferencedColumn: (t) => t.calendarId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TodosTableFilterComposer(
            $db: $db,
            $table: $db.todos,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CalendarsTableOrderingComposer
    extends Composer<_$AppDatabase, $CalendarsTable> {
  $$CalendarsTableOrderingComposer({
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

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get color => $composableBuilder(
    column: $table.color,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get timezone => $composableBuilder(
    column: $table.timezone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastSyncedAt => $composableBuilder(
    column: $table.lastSyncedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isDefault => $composableBuilder(
    column: $table.isDefault,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncId => $composableBuilder(
    column: $table.syncId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get serverRev => $composableBuilder(
    column: $table.serverRev,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CalendarsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CalendarsTable> {
  $$CalendarsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get color =>
      $composableBuilder(column: $table.color, builder: (column) => column);

  GeneratedColumn<String> get timezone =>
      $composableBuilder(column: $table.timezone, builder: (column) => column);

  GeneratedColumn<DateTime> get lastSyncedAt => $composableBuilder(
    column: $table.lastSyncedAt,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<bool> get isDefault =>
      $composableBuilder(column: $table.isDefault, builder: (column) => column);

  GeneratedColumn<String> get syncId =>
      $composableBuilder(column: $table.syncId, builder: (column) => column);

  GeneratedColumn<int> get serverRev =>
      $composableBuilder(column: $table.serverRev, builder: (column) => column);

  Expression<T> eventsRefs<T extends Object>(
    Expression<T> Function($$EventsTableAnnotationComposer a) f,
  ) {
    final $$EventsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.events,
      getReferencedColumn: (t) => t.calendarId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$EventsTableAnnotationComposer(
            $db: $db,
            $table: $db.events,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> todosRefs<T extends Object>(
    Expression<T> Function($$TodosTableAnnotationComposer a) f,
  ) {
    final $$TodosTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.todos,
      getReferencedColumn: (t) => t.calendarId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TodosTableAnnotationComposer(
            $db: $db,
            $table: $db.todos,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CalendarsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CalendarsTable,
          Calendar,
          $$CalendarsTableFilterComposer,
          $$CalendarsTableOrderingComposer,
          $$CalendarsTableAnnotationComposer,
          $$CalendarsTableCreateCompanionBuilder,
          $$CalendarsTableUpdateCompanionBuilder,
          (Calendar, $$CalendarsTableReferences),
          Calendar,
          PrefetchHooks Function({bool eventsRefs, bool todosRefs})
        > {
  $$CalendarsTableTableManager(_$AppDatabase db, $CalendarsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CalendarsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CalendarsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CalendarsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> color = const Value.absent(),
                Value<String> timezone = const Value.absent(),
                Value<DateTime?> lastSyncedAt = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<bool> isDefault = const Value.absent(),
                Value<String?> syncId = const Value.absent(),
                Value<int> serverRev = const Value.absent(),
              }) => CalendarsCompanion(
                id: id,
                name: name,
                color: color,
                timezone: timezone,
                lastSyncedAt: lastSyncedAt,
                isActive: isActive,
                sortOrder: sortOrder,
                isDefault: isDefault,
                syncId: syncId,
                serverRev: serverRev,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                Value<String> color = const Value.absent(),
                Value<String> timezone = const Value.absent(),
                Value<DateTime?> lastSyncedAt = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<bool> isDefault = const Value.absent(),
                Value<String?> syncId = const Value.absent(),
                Value<int> serverRev = const Value.absent(),
              }) => CalendarsCompanion.insert(
                id: id,
                name: name,
                color: color,
                timezone: timezone,
                lastSyncedAt: lastSyncedAt,
                isActive: isActive,
                sortOrder: sortOrder,
                isDefault: isDefault,
                syncId: syncId,
                serverRev: serverRev,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$CalendarsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({eventsRefs = false, todosRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (eventsRefs) db.events,
                if (todosRefs) db.todos,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (eventsRefs)
                    await $_getPrefetchedData<Calendar, $CalendarsTable, Event>(
                      currentTable: table,
                      referencedTable: $$CalendarsTableReferences
                          ._eventsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$CalendarsTableReferences(db, table, p0).eventsRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where((e) => e.calendarId == item.id),
                      typedResults: items,
                    ),
                  if (todosRefs)
                    await $_getPrefetchedData<Calendar, $CalendarsTable, Todo>(
                      currentTable: table,
                      referencedTable: $$CalendarsTableReferences
                          ._todosRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$CalendarsTableReferences(db, table, p0).todosRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where((e) => e.calendarId == item.id),
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$CalendarsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CalendarsTable,
      Calendar,
      $$CalendarsTableFilterComposer,
      $$CalendarsTableOrderingComposer,
      $$CalendarsTableAnnotationComposer,
      $$CalendarsTableCreateCompanionBuilder,
      $$CalendarsTableUpdateCompanionBuilder,
      (Calendar, $$CalendarsTableReferences),
      Calendar,
      PrefetchHooks Function({bool eventsRefs, bool todosRefs})
    >;
typedef $$EventsTableCreateCompanionBuilder =
    EventsCompanion Function({
      Value<int> id,
      required int calendarId,
      required String summary,
      required DateTime startDt,
      required DateTime endDt,
      Value<bool> isAllDay,
      Value<String?> description,
      Value<String?> location,
      Value<String?> rrule,
      Value<String?> exdates,
      Value<DateTime?> deletedAt,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<String?> syncId,
      Value<String?> icsUid,
      Value<int> serverRev,
    });
typedef $$EventsTableUpdateCompanionBuilder =
    EventsCompanion Function({
      Value<int> id,
      Value<int> calendarId,
      Value<String> summary,
      Value<DateTime> startDt,
      Value<DateTime> endDt,
      Value<bool> isAllDay,
      Value<String?> description,
      Value<String?> location,
      Value<String?> rrule,
      Value<String?> exdates,
      Value<DateTime?> deletedAt,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<String?> syncId,
      Value<String?> icsUid,
      Value<int> serverRev,
    });

final class $$EventsTableReferences
    extends BaseReferences<_$AppDatabase, $EventsTable, Event> {
  $$EventsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $CalendarsTable _calendarIdTable(_$AppDatabase db) => db.calendars
      .createAlias($_aliasNameGenerator(db.events.calendarId, db.calendars.id));

  $$CalendarsTableProcessedTableManager get calendarId {
    final $_column = $_itemColumn<int>('calendar_id')!;

    final manager = $$CalendarsTableTableManager(
      $_db,
      $_db.calendars,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_calendarIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$EventTagsTable, List<EventTag>>
  _eventTagsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.eventTags,
    aliasName: $_aliasNameGenerator(db.events.id, db.eventTags.eventId),
  );

  $$EventTagsTableProcessedTableManager get eventTagsRefs {
    final manager = $$EventTagsTableTableManager(
      $_db,
      $_db.eventTags,
    ).filter((f) => f.eventId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_eventTagsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$EventsTableFilterComposer
    extends Composer<_$AppDatabase, $EventsTable> {
  $$EventsTableFilterComposer({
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

  ColumnFilters<String> get summary => $composableBuilder(
    column: $table.summary,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get startDt => $composableBuilder(
    column: $table.startDt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get endDt => $composableBuilder(
    column: $table.endDt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isAllDay => $composableBuilder(
    column: $table.isAllDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get location => $composableBuilder(
    column: $table.location,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rrule => $composableBuilder(
    column: $table.rrule,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get exdates => $composableBuilder(
    column: $table.exdates,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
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

  ColumnFilters<String> get syncId => $composableBuilder(
    column: $table.syncId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get icsUid => $composableBuilder(
    column: $table.icsUid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get serverRev => $composableBuilder(
    column: $table.serverRev,
    builder: (column) => ColumnFilters(column),
  );

  $$CalendarsTableFilterComposer get calendarId {
    final $$CalendarsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.calendarId,
      referencedTable: $db.calendars,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CalendarsTableFilterComposer(
            $db: $db,
            $table: $db.calendars,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> eventTagsRefs(
    Expression<bool> Function($$EventTagsTableFilterComposer f) f,
  ) {
    final $$EventTagsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.eventTags,
      getReferencedColumn: (t) => t.eventId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$EventTagsTableFilterComposer(
            $db: $db,
            $table: $db.eventTags,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$EventsTableOrderingComposer
    extends Composer<_$AppDatabase, $EventsTable> {
  $$EventsTableOrderingComposer({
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

  ColumnOrderings<String> get summary => $composableBuilder(
    column: $table.summary,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get startDt => $composableBuilder(
    column: $table.startDt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get endDt => $composableBuilder(
    column: $table.endDt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isAllDay => $composableBuilder(
    column: $table.isAllDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get location => $composableBuilder(
    column: $table.location,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rrule => $composableBuilder(
    column: $table.rrule,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get exdates => $composableBuilder(
    column: $table.exdates,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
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

  ColumnOrderings<String> get syncId => $composableBuilder(
    column: $table.syncId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get icsUid => $composableBuilder(
    column: $table.icsUid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get serverRev => $composableBuilder(
    column: $table.serverRev,
    builder: (column) => ColumnOrderings(column),
  );

  $$CalendarsTableOrderingComposer get calendarId {
    final $$CalendarsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.calendarId,
      referencedTable: $db.calendars,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CalendarsTableOrderingComposer(
            $db: $db,
            $table: $db.calendars,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$EventsTableAnnotationComposer
    extends Composer<_$AppDatabase, $EventsTable> {
  $$EventsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get summary =>
      $composableBuilder(column: $table.summary, builder: (column) => column);

  GeneratedColumn<DateTime> get startDt =>
      $composableBuilder(column: $table.startDt, builder: (column) => column);

  GeneratedColumn<DateTime> get endDt =>
      $composableBuilder(column: $table.endDt, builder: (column) => column);

  GeneratedColumn<bool> get isAllDay =>
      $composableBuilder(column: $table.isAllDay, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<String> get location =>
      $composableBuilder(column: $table.location, builder: (column) => column);

  GeneratedColumn<String> get rrule =>
      $composableBuilder(column: $table.rrule, builder: (column) => column);

  GeneratedColumn<String> get exdates =>
      $composableBuilder(column: $table.exdates, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<String> get syncId =>
      $composableBuilder(column: $table.syncId, builder: (column) => column);

  GeneratedColumn<String> get icsUid =>
      $composableBuilder(column: $table.icsUid, builder: (column) => column);

  GeneratedColumn<int> get serverRev =>
      $composableBuilder(column: $table.serverRev, builder: (column) => column);

  $$CalendarsTableAnnotationComposer get calendarId {
    final $$CalendarsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.calendarId,
      referencedTable: $db.calendars,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CalendarsTableAnnotationComposer(
            $db: $db,
            $table: $db.calendars,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> eventTagsRefs<T extends Object>(
    Expression<T> Function($$EventTagsTableAnnotationComposer a) f,
  ) {
    final $$EventTagsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.eventTags,
      getReferencedColumn: (t) => t.eventId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$EventTagsTableAnnotationComposer(
            $db: $db,
            $table: $db.eventTags,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$EventsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $EventsTable,
          Event,
          $$EventsTableFilterComposer,
          $$EventsTableOrderingComposer,
          $$EventsTableAnnotationComposer,
          $$EventsTableCreateCompanionBuilder,
          $$EventsTableUpdateCompanionBuilder,
          (Event, $$EventsTableReferences),
          Event,
          PrefetchHooks Function({bool calendarId, bool eventTagsRefs})
        > {
  $$EventsTableTableManager(_$AppDatabase db, $EventsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$EventsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$EventsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$EventsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> calendarId = const Value.absent(),
                Value<String> summary = const Value.absent(),
                Value<DateTime> startDt = const Value.absent(),
                Value<DateTime> endDt = const Value.absent(),
                Value<bool> isAllDay = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<String?> location = const Value.absent(),
                Value<String?> rrule = const Value.absent(),
                Value<String?> exdates = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<String?> syncId = const Value.absent(),
                Value<String?> icsUid = const Value.absent(),
                Value<int> serverRev = const Value.absent(),
              }) => EventsCompanion(
                id: id,
                calendarId: calendarId,
                summary: summary,
                startDt: startDt,
                endDt: endDt,
                isAllDay: isAllDay,
                description: description,
                location: location,
                rrule: rrule,
                exdates: exdates,
                deletedAt: deletedAt,
                createdAt: createdAt,
                updatedAt: updatedAt,
                syncId: syncId,
                icsUid: icsUid,
                serverRev: serverRev,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int calendarId,
                required String summary,
                required DateTime startDt,
                required DateTime endDt,
                Value<bool> isAllDay = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<String?> location = const Value.absent(),
                Value<String?> rrule = const Value.absent(),
                Value<String?> exdates = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<String?> syncId = const Value.absent(),
                Value<String?> icsUid = const Value.absent(),
                Value<int> serverRev = const Value.absent(),
              }) => EventsCompanion.insert(
                id: id,
                calendarId: calendarId,
                summary: summary,
                startDt: startDt,
                endDt: endDt,
                isAllDay: isAllDay,
                description: description,
                location: location,
                rrule: rrule,
                exdates: exdates,
                deletedAt: deletedAt,
                createdAt: createdAt,
                updatedAt: updatedAt,
                syncId: syncId,
                icsUid: icsUid,
                serverRev: serverRev,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) =>
                    (e.readTable(table), $$EventsTableReferences(db, table, e)),
              )
              .toList(),
          prefetchHooksCallback: ({calendarId = false, eventTagsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (eventTagsRefs) db.eventTags],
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
                    if (calendarId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.calendarId,
                                referencedTable: $$EventsTableReferences
                                    ._calendarIdTable(db),
                                referencedColumn: $$EventsTableReferences
                                    ._calendarIdTable(db)
                                    .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [
                  if (eventTagsRefs)
                    await $_getPrefetchedData<Event, $EventsTable, EventTag>(
                      currentTable: table,
                      referencedTable: $$EventsTableReferences
                          ._eventTagsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$EventsTableReferences(db, table, p0).eventTagsRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where((e) => e.eventId == item.id),
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$EventsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $EventsTable,
      Event,
      $$EventsTableFilterComposer,
      $$EventsTableOrderingComposer,
      $$EventsTableAnnotationComposer,
      $$EventsTableCreateCompanionBuilder,
      $$EventsTableUpdateCompanionBuilder,
      (Event, $$EventsTableReferences),
      Event,
      PrefetchHooks Function({bool calendarId, bool eventTagsRefs})
    >;
typedef $$TodosTableCreateCompanionBuilder =
    TodosCompanion Function({
      Value<int> id,
      required int calendarId,
      required String summary,
      Value<DateTime?> dueDate,
      Value<bool?> dueHasTime,
      Value<DateTime?> completionReversibleUntil,
      Value<DateTime?> startDate,
      Value<int> priority,
      Value<String> status,
      Value<String?> description,
      Value<String?> rrule,
      Value<String?> recurrenceAnchorSource,
      Value<String?> recurrenceValueType,
      Value<String?> recurrenceAnchorValue,
      Value<String?> recurrenceTimeZone,
      Value<String?> recurrenceRule,
      Value<String?> recurrenceLegacyState,
      Value<String?> recurrenceEvidence,
      Value<int> recurrenceRevision,
      Value<DateTime?> completedAt,
      Value<int> percentComplete,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<DateTime?> deletedAt,
      Value<int> sortOrder,
      Value<int?> parentId,
      Value<String?> syncId,
      Value<String?> icsUid,
      Value<int> serverRev,
    });
typedef $$TodosTableUpdateCompanionBuilder =
    TodosCompanion Function({
      Value<int> id,
      Value<int> calendarId,
      Value<String> summary,
      Value<DateTime?> dueDate,
      Value<bool?> dueHasTime,
      Value<DateTime?> completionReversibleUntil,
      Value<DateTime?> startDate,
      Value<int> priority,
      Value<String> status,
      Value<String?> description,
      Value<String?> rrule,
      Value<String?> recurrenceAnchorSource,
      Value<String?> recurrenceValueType,
      Value<String?> recurrenceAnchorValue,
      Value<String?> recurrenceTimeZone,
      Value<String?> recurrenceRule,
      Value<String?> recurrenceLegacyState,
      Value<String?> recurrenceEvidence,
      Value<int> recurrenceRevision,
      Value<DateTime?> completedAt,
      Value<int> percentComplete,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<DateTime?> deletedAt,
      Value<int> sortOrder,
      Value<int?> parentId,
      Value<String?> syncId,
      Value<String?> icsUid,
      Value<int> serverRev,
    });

final class $$TodosTableReferences
    extends BaseReferences<_$AppDatabase, $TodosTable, Todo> {
  $$TodosTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $CalendarsTable _calendarIdTable(_$AppDatabase db) => db.calendars
      .createAlias($_aliasNameGenerator(db.todos.calendarId, db.calendars.id));

  $$CalendarsTableProcessedTableManager get calendarId {
    final $_column = $_itemColumn<int>('calendar_id')!;

    final manager = $$CalendarsTableTableManager(
      $_db,
      $_db.calendars,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_calendarIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$TodoTagsTable, List<TodoTag>> _todoTagsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.todoTags,
    aliasName: $_aliasNameGenerator(db.todos.id, db.todoTags.todoId),
  );

  $$TodoTagsTableProcessedTableManager get todoTagsRefs {
    final manager = $$TodoTagsTableTableManager(
      $_db,
      $_db.todoTags,
    ).filter((f) => f.todoId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_todoTagsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$TaskAllocationsTable, List<TaskAllocation>>
  _taskAllocationsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.taskAllocations,
    aliasName: $_aliasNameGenerator(db.todos.id, db.taskAllocations.todoId),
  );

  $$TaskAllocationsTableProcessedTableManager get taskAllocationsRefs {
    final manager = $$TaskAllocationsTableTableManager(
      $_db,
      $_db.taskAllocations,
    ).filter((f) => f.todoId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _taskAllocationsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$TodosTableFilterComposer extends Composer<_$AppDatabase, $TodosTable> {
  $$TodosTableFilterComposer({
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

  ColumnFilters<String> get summary => $composableBuilder(
    column: $table.summary,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get dueDate => $composableBuilder(
    column: $table.dueDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get dueHasTime => $composableBuilder(
    column: $table.dueHasTime,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get completionReversibleUntil => $composableBuilder(
    column: $table.completionReversibleUntil,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get startDate => $composableBuilder(
    column: $table.startDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get priority => $composableBuilder(
    column: $table.priority,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rrule => $composableBuilder(
    column: $table.rrule,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get recurrenceAnchorSource => $composableBuilder(
    column: $table.recurrenceAnchorSource,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get recurrenceValueType => $composableBuilder(
    column: $table.recurrenceValueType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get recurrenceAnchorValue => $composableBuilder(
    column: $table.recurrenceAnchorValue,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get recurrenceTimeZone => $composableBuilder(
    column: $table.recurrenceTimeZone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get recurrenceRule => $composableBuilder(
    column: $table.recurrenceRule,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get recurrenceLegacyState => $composableBuilder(
    column: $table.recurrenceLegacyState,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get recurrenceEvidence => $composableBuilder(
    column: $table.recurrenceEvidence,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get recurrenceRevision => $composableBuilder(
    column: $table.recurrenceRevision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get percentComplete => $composableBuilder(
    column: $table.percentComplete,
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

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get parentId => $composableBuilder(
    column: $table.parentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncId => $composableBuilder(
    column: $table.syncId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get icsUid => $composableBuilder(
    column: $table.icsUid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get serverRev => $composableBuilder(
    column: $table.serverRev,
    builder: (column) => ColumnFilters(column),
  );

  $$CalendarsTableFilterComposer get calendarId {
    final $$CalendarsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.calendarId,
      referencedTable: $db.calendars,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CalendarsTableFilterComposer(
            $db: $db,
            $table: $db.calendars,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> todoTagsRefs(
    Expression<bool> Function($$TodoTagsTableFilterComposer f) f,
  ) {
    final $$TodoTagsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.todoTags,
      getReferencedColumn: (t) => t.todoId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TodoTagsTableFilterComposer(
            $db: $db,
            $table: $db.todoTags,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> taskAllocationsRefs(
    Expression<bool> Function($$TaskAllocationsTableFilterComposer f) f,
  ) {
    final $$TaskAllocationsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.taskAllocations,
      getReferencedColumn: (t) => t.todoId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TaskAllocationsTableFilterComposer(
            $db: $db,
            $table: $db.taskAllocations,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$TodosTableOrderingComposer
    extends Composer<_$AppDatabase, $TodosTable> {
  $$TodosTableOrderingComposer({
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

  ColumnOrderings<String> get summary => $composableBuilder(
    column: $table.summary,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get dueDate => $composableBuilder(
    column: $table.dueDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get dueHasTime => $composableBuilder(
    column: $table.dueHasTime,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get completionReversibleUntil => $composableBuilder(
    column: $table.completionReversibleUntil,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get startDate => $composableBuilder(
    column: $table.startDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get priority => $composableBuilder(
    column: $table.priority,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rrule => $composableBuilder(
    column: $table.rrule,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get recurrenceAnchorSource => $composableBuilder(
    column: $table.recurrenceAnchorSource,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get recurrenceValueType => $composableBuilder(
    column: $table.recurrenceValueType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get recurrenceAnchorValue => $composableBuilder(
    column: $table.recurrenceAnchorValue,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get recurrenceTimeZone => $composableBuilder(
    column: $table.recurrenceTimeZone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get recurrenceRule => $composableBuilder(
    column: $table.recurrenceRule,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get recurrenceLegacyState => $composableBuilder(
    column: $table.recurrenceLegacyState,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get recurrenceEvidence => $composableBuilder(
    column: $table.recurrenceEvidence,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get recurrenceRevision => $composableBuilder(
    column: $table.recurrenceRevision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get percentComplete => $composableBuilder(
    column: $table.percentComplete,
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

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get parentId => $composableBuilder(
    column: $table.parentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncId => $composableBuilder(
    column: $table.syncId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get icsUid => $composableBuilder(
    column: $table.icsUid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get serverRev => $composableBuilder(
    column: $table.serverRev,
    builder: (column) => ColumnOrderings(column),
  );

  $$CalendarsTableOrderingComposer get calendarId {
    final $$CalendarsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.calendarId,
      referencedTable: $db.calendars,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CalendarsTableOrderingComposer(
            $db: $db,
            $table: $db.calendars,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TodosTableAnnotationComposer
    extends Composer<_$AppDatabase, $TodosTable> {
  $$TodosTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get summary =>
      $composableBuilder(column: $table.summary, builder: (column) => column);

  GeneratedColumn<DateTime> get dueDate =>
      $composableBuilder(column: $table.dueDate, builder: (column) => column);

  GeneratedColumn<bool> get dueHasTime => $composableBuilder(
    column: $table.dueHasTime,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get completionReversibleUntil => $composableBuilder(
    column: $table.completionReversibleUntil,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get startDate =>
      $composableBuilder(column: $table.startDate, builder: (column) => column);

  GeneratedColumn<int> get priority =>
      $composableBuilder(column: $table.priority, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<String> get rrule =>
      $composableBuilder(column: $table.rrule, builder: (column) => column);

  GeneratedColumn<String> get recurrenceAnchorSource => $composableBuilder(
    column: $table.recurrenceAnchorSource,
    builder: (column) => column,
  );

  GeneratedColumn<String> get recurrenceValueType => $composableBuilder(
    column: $table.recurrenceValueType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get recurrenceAnchorValue => $composableBuilder(
    column: $table.recurrenceAnchorValue,
    builder: (column) => column,
  );

  GeneratedColumn<String> get recurrenceTimeZone => $composableBuilder(
    column: $table.recurrenceTimeZone,
    builder: (column) => column,
  );

  GeneratedColumn<String> get recurrenceRule => $composableBuilder(
    column: $table.recurrenceRule,
    builder: (column) => column,
  );

  GeneratedColumn<String> get recurrenceLegacyState => $composableBuilder(
    column: $table.recurrenceLegacyState,
    builder: (column) => column,
  );

  GeneratedColumn<String> get recurrenceEvidence => $composableBuilder(
    column: $table.recurrenceEvidence,
    builder: (column) => column,
  );

  GeneratedColumn<int> get recurrenceRevision => $composableBuilder(
    column: $table.recurrenceRevision,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get percentComplete => $composableBuilder(
    column: $table.percentComplete,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<int> get parentId =>
      $composableBuilder(column: $table.parentId, builder: (column) => column);

  GeneratedColumn<String> get syncId =>
      $composableBuilder(column: $table.syncId, builder: (column) => column);

  GeneratedColumn<String> get icsUid =>
      $composableBuilder(column: $table.icsUid, builder: (column) => column);

  GeneratedColumn<int> get serverRev =>
      $composableBuilder(column: $table.serverRev, builder: (column) => column);

  $$CalendarsTableAnnotationComposer get calendarId {
    final $$CalendarsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.calendarId,
      referencedTable: $db.calendars,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CalendarsTableAnnotationComposer(
            $db: $db,
            $table: $db.calendars,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> todoTagsRefs<T extends Object>(
    Expression<T> Function($$TodoTagsTableAnnotationComposer a) f,
  ) {
    final $$TodoTagsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.todoTags,
      getReferencedColumn: (t) => t.todoId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TodoTagsTableAnnotationComposer(
            $db: $db,
            $table: $db.todoTags,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> taskAllocationsRefs<T extends Object>(
    Expression<T> Function($$TaskAllocationsTableAnnotationComposer a) f,
  ) {
    final $$TaskAllocationsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.taskAllocations,
      getReferencedColumn: (t) => t.todoId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TaskAllocationsTableAnnotationComposer(
            $db: $db,
            $table: $db.taskAllocations,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$TodosTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TodosTable,
          Todo,
          $$TodosTableFilterComposer,
          $$TodosTableOrderingComposer,
          $$TodosTableAnnotationComposer,
          $$TodosTableCreateCompanionBuilder,
          $$TodosTableUpdateCompanionBuilder,
          (Todo, $$TodosTableReferences),
          Todo,
          PrefetchHooks Function({
            bool calendarId,
            bool todoTagsRefs,
            bool taskAllocationsRefs,
          })
        > {
  $$TodosTableTableManager(_$AppDatabase db, $TodosTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TodosTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TodosTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TodosTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> calendarId = const Value.absent(),
                Value<String> summary = const Value.absent(),
                Value<DateTime?> dueDate = const Value.absent(),
                Value<bool?> dueHasTime = const Value.absent(),
                Value<DateTime?> completionReversibleUntil =
                    const Value.absent(),
                Value<DateTime?> startDate = const Value.absent(),
                Value<int> priority = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<String?> rrule = const Value.absent(),
                Value<String?> recurrenceAnchorSource = const Value.absent(),
                Value<String?> recurrenceValueType = const Value.absent(),
                Value<String?> recurrenceAnchorValue = const Value.absent(),
                Value<String?> recurrenceTimeZone = const Value.absent(),
                Value<String?> recurrenceRule = const Value.absent(),
                Value<String?> recurrenceLegacyState = const Value.absent(),
                Value<String?> recurrenceEvidence = const Value.absent(),
                Value<int> recurrenceRevision = const Value.absent(),
                Value<DateTime?> completedAt = const Value.absent(),
                Value<int> percentComplete = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<int?> parentId = const Value.absent(),
                Value<String?> syncId = const Value.absent(),
                Value<String?> icsUid = const Value.absent(),
                Value<int> serverRev = const Value.absent(),
              }) => TodosCompanion(
                id: id,
                calendarId: calendarId,
                summary: summary,
                dueDate: dueDate,
                dueHasTime: dueHasTime,
                completionReversibleUntil: completionReversibleUntil,
                startDate: startDate,
                priority: priority,
                status: status,
                description: description,
                rrule: rrule,
                recurrenceAnchorSource: recurrenceAnchorSource,
                recurrenceValueType: recurrenceValueType,
                recurrenceAnchorValue: recurrenceAnchorValue,
                recurrenceTimeZone: recurrenceTimeZone,
                recurrenceRule: recurrenceRule,
                recurrenceLegacyState: recurrenceLegacyState,
                recurrenceEvidence: recurrenceEvidence,
                recurrenceRevision: recurrenceRevision,
                completedAt: completedAt,
                percentComplete: percentComplete,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                sortOrder: sortOrder,
                parentId: parentId,
                syncId: syncId,
                icsUid: icsUid,
                serverRev: serverRev,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int calendarId,
                required String summary,
                Value<DateTime?> dueDate = const Value.absent(),
                Value<bool?> dueHasTime = const Value.absent(),
                Value<DateTime?> completionReversibleUntil =
                    const Value.absent(),
                Value<DateTime?> startDate = const Value.absent(),
                Value<int> priority = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<String?> rrule = const Value.absent(),
                Value<String?> recurrenceAnchorSource = const Value.absent(),
                Value<String?> recurrenceValueType = const Value.absent(),
                Value<String?> recurrenceAnchorValue = const Value.absent(),
                Value<String?> recurrenceTimeZone = const Value.absent(),
                Value<String?> recurrenceRule = const Value.absent(),
                Value<String?> recurrenceLegacyState = const Value.absent(),
                Value<String?> recurrenceEvidence = const Value.absent(),
                Value<int> recurrenceRevision = const Value.absent(),
                Value<DateTime?> completedAt = const Value.absent(),
                Value<int> percentComplete = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<int?> parentId = const Value.absent(),
                Value<String?> syncId = const Value.absent(),
                Value<String?> icsUid = const Value.absent(),
                Value<int> serverRev = const Value.absent(),
              }) => TodosCompanion.insert(
                id: id,
                calendarId: calendarId,
                summary: summary,
                dueDate: dueDate,
                dueHasTime: dueHasTime,
                completionReversibleUntil: completionReversibleUntil,
                startDate: startDate,
                priority: priority,
                status: status,
                description: description,
                rrule: rrule,
                recurrenceAnchorSource: recurrenceAnchorSource,
                recurrenceValueType: recurrenceValueType,
                recurrenceAnchorValue: recurrenceAnchorValue,
                recurrenceTimeZone: recurrenceTimeZone,
                recurrenceRule: recurrenceRule,
                recurrenceLegacyState: recurrenceLegacyState,
                recurrenceEvidence: recurrenceEvidence,
                recurrenceRevision: recurrenceRevision,
                completedAt: completedAt,
                percentComplete: percentComplete,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                sortOrder: sortOrder,
                parentId: parentId,
                syncId: syncId,
                icsUid: icsUid,
                serverRev: serverRev,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) =>
                    (e.readTable(table), $$TodosTableReferences(db, table, e)),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                calendarId = false,
                todoTagsRefs = false,
                taskAllocationsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (todoTagsRefs) db.todoTags,
                    if (taskAllocationsRefs) db.taskAllocations,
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
                        if (calendarId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.calendarId,
                                    referencedTable: $$TodosTableReferences
                                        ._calendarIdTable(db),
                                    referencedColumn: $$TodosTableReferences
                                        ._calendarIdTable(db)
                                        .id,
                                  )
                                  as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (todoTagsRefs)
                        await $_getPrefetchedData<Todo, $TodosTable, TodoTag>(
                          currentTable: table,
                          referencedTable: $$TodosTableReferences
                              ._todoTagsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$TodosTableReferences(
                                db,
                                table,
                                p0,
                              ).todoTagsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.todoId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (taskAllocationsRefs)
                        await $_getPrefetchedData<
                          Todo,
                          $TodosTable,
                          TaskAllocation
                        >(
                          currentTable: table,
                          referencedTable: $$TodosTableReferences
                              ._taskAllocationsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$TodosTableReferences(
                                db,
                                table,
                                p0,
                              ).taskAllocationsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.todoId == item.id,
                              ),
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$TodosTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TodosTable,
      Todo,
      $$TodosTableFilterComposer,
      $$TodosTableOrderingComposer,
      $$TodosTableAnnotationComposer,
      $$TodosTableCreateCompanionBuilder,
      $$TodosTableUpdateCompanionBuilder,
      (Todo, $$TodosTableReferences),
      Todo,
      PrefetchHooks Function({
        bool calendarId,
        bool todoTagsRefs,
        bool taskAllocationsRefs,
      })
    >;
typedef $$TagsTableCreateCompanionBuilder =
    TagsCompanion Function({
      Value<int> id,
      required String name,
      Value<String> color,
      Value<String?> syncId,
      Value<int> serverRev,
    });
typedef $$TagsTableUpdateCompanionBuilder =
    TagsCompanion Function({
      Value<int> id,
      Value<String> name,
      Value<String> color,
      Value<String?> syncId,
      Value<int> serverRev,
    });

final class $$TagsTableReferences
    extends BaseReferences<_$AppDatabase, $TagsTable, Tag> {
  $$TagsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$EventTagsTable, List<EventTag>>
  _eventTagsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.eventTags,
    aliasName: $_aliasNameGenerator(db.tags.id, db.eventTags.tagId),
  );

  $$EventTagsTableProcessedTableManager get eventTagsRefs {
    final manager = $$EventTagsTableTableManager(
      $_db,
      $_db.eventTags,
    ).filter((f) => f.tagId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_eventTagsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$TodoTagsTable, List<TodoTag>> _todoTagsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.todoTags,
    aliasName: $_aliasNameGenerator(db.tags.id, db.todoTags.tagId),
  );

  $$TodoTagsTableProcessedTableManager get todoTagsRefs {
    final manager = $$TodoTagsTableTableManager(
      $_db,
      $_db.todoTags,
    ).filter((f) => f.tagId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_todoTagsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$TagsTableFilterComposer extends Composer<_$AppDatabase, $TagsTable> {
  $$TagsTableFilterComposer({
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

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get color => $composableBuilder(
    column: $table.color,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncId => $composableBuilder(
    column: $table.syncId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get serverRev => $composableBuilder(
    column: $table.serverRev,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> eventTagsRefs(
    Expression<bool> Function($$EventTagsTableFilterComposer f) f,
  ) {
    final $$EventTagsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.eventTags,
      getReferencedColumn: (t) => t.tagId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$EventTagsTableFilterComposer(
            $db: $db,
            $table: $db.eventTags,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> todoTagsRefs(
    Expression<bool> Function($$TodoTagsTableFilterComposer f) f,
  ) {
    final $$TodoTagsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.todoTags,
      getReferencedColumn: (t) => t.tagId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TodoTagsTableFilterComposer(
            $db: $db,
            $table: $db.todoTags,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$TagsTableOrderingComposer extends Composer<_$AppDatabase, $TagsTable> {
  $$TagsTableOrderingComposer({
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

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get color => $composableBuilder(
    column: $table.color,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncId => $composableBuilder(
    column: $table.syncId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get serverRev => $composableBuilder(
    column: $table.serverRev,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$TagsTableAnnotationComposer
    extends Composer<_$AppDatabase, $TagsTable> {
  $$TagsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get color =>
      $composableBuilder(column: $table.color, builder: (column) => column);

  GeneratedColumn<String> get syncId =>
      $composableBuilder(column: $table.syncId, builder: (column) => column);

  GeneratedColumn<int> get serverRev =>
      $composableBuilder(column: $table.serverRev, builder: (column) => column);

  Expression<T> eventTagsRefs<T extends Object>(
    Expression<T> Function($$EventTagsTableAnnotationComposer a) f,
  ) {
    final $$EventTagsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.eventTags,
      getReferencedColumn: (t) => t.tagId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$EventTagsTableAnnotationComposer(
            $db: $db,
            $table: $db.eventTags,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> todoTagsRefs<T extends Object>(
    Expression<T> Function($$TodoTagsTableAnnotationComposer a) f,
  ) {
    final $$TodoTagsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.todoTags,
      getReferencedColumn: (t) => t.tagId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TodoTagsTableAnnotationComposer(
            $db: $db,
            $table: $db.todoTags,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$TagsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TagsTable,
          Tag,
          $$TagsTableFilterComposer,
          $$TagsTableOrderingComposer,
          $$TagsTableAnnotationComposer,
          $$TagsTableCreateCompanionBuilder,
          $$TagsTableUpdateCompanionBuilder,
          (Tag, $$TagsTableReferences),
          Tag,
          PrefetchHooks Function({bool eventTagsRefs, bool todoTagsRefs})
        > {
  $$TagsTableTableManager(_$AppDatabase db, $TagsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TagsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TagsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TagsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> color = const Value.absent(),
                Value<String?> syncId = const Value.absent(),
                Value<int> serverRev = const Value.absent(),
              }) => TagsCompanion(
                id: id,
                name: name,
                color: color,
                syncId: syncId,
                serverRev: serverRev,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                Value<String> color = const Value.absent(),
                Value<String?> syncId = const Value.absent(),
                Value<int> serverRev = const Value.absent(),
              }) => TagsCompanion.insert(
                id: id,
                name: name,
                color: color,
                syncId: syncId,
                serverRev: serverRev,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) =>
                    (e.readTable(table), $$TagsTableReferences(db, table, e)),
              )
              .toList(),
          prefetchHooksCallback:
              ({eventTagsRefs = false, todoTagsRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (eventTagsRefs) db.eventTags,
                    if (todoTagsRefs) db.todoTags,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (eventTagsRefs)
                        await $_getPrefetchedData<Tag, $TagsTable, EventTag>(
                          currentTable: table,
                          referencedTable: $$TagsTableReferences
                              ._eventTagsRefsTable(db),
                          managerFromTypedResult: (p0) => $$TagsTableReferences(
                            db,
                            table,
                            p0,
                          ).eventTagsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.tagId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (todoTagsRefs)
                        await $_getPrefetchedData<Tag, $TagsTable, TodoTag>(
                          currentTable: table,
                          referencedTable: $$TagsTableReferences
                              ._todoTagsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$TagsTableReferences(db, table, p0).todoTagsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.tagId == item.id,
                              ),
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$TagsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TagsTable,
      Tag,
      $$TagsTableFilterComposer,
      $$TagsTableOrderingComposer,
      $$TagsTableAnnotationComposer,
      $$TagsTableCreateCompanionBuilder,
      $$TagsTableUpdateCompanionBuilder,
      (Tag, $$TagsTableReferences),
      Tag,
      PrefetchHooks Function({bool eventTagsRefs, bool todoTagsRefs})
    >;
typedef $$EventTagsTableCreateCompanionBuilder =
    EventTagsCompanion Function({
      required int eventId,
      required int tagId,
      Value<String?> syncId,
      Value<int> serverRev,
      Value<int> rowid,
    });
typedef $$EventTagsTableUpdateCompanionBuilder =
    EventTagsCompanion Function({
      Value<int> eventId,
      Value<int> tagId,
      Value<String?> syncId,
      Value<int> serverRev,
      Value<int> rowid,
    });

final class $$EventTagsTableReferences
    extends BaseReferences<_$AppDatabase, $EventTagsTable, EventTag> {
  $$EventTagsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $EventsTable _eventIdTable(_$AppDatabase db) => db.events.createAlias(
    $_aliasNameGenerator(db.eventTags.eventId, db.events.id),
  );

  $$EventsTableProcessedTableManager get eventId {
    final $_column = $_itemColumn<int>('event_id')!;

    final manager = $$EventsTableTableManager(
      $_db,
      $_db.events,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_eventIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $TagsTable _tagIdTable(_$AppDatabase db) =>
      db.tags.createAlias($_aliasNameGenerator(db.eventTags.tagId, db.tags.id));

  $$TagsTableProcessedTableManager get tagId {
    final $_column = $_itemColumn<int>('tag_id')!;

    final manager = $$TagsTableTableManager(
      $_db,
      $_db.tags,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_tagIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$EventTagsTableFilterComposer
    extends Composer<_$AppDatabase, $EventTagsTable> {
  $$EventTagsTableFilterComposer({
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

  ColumnFilters<int> get serverRev => $composableBuilder(
    column: $table.serverRev,
    builder: (column) => ColumnFilters(column),
  );

  $$EventsTableFilterComposer get eventId {
    final $$EventsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.eventId,
      referencedTable: $db.events,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$EventsTableFilterComposer(
            $db: $db,
            $table: $db.events,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$TagsTableFilterComposer get tagId {
    final $$TagsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.tagId,
      referencedTable: $db.tags,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TagsTableFilterComposer(
            $db: $db,
            $table: $db.tags,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$EventTagsTableOrderingComposer
    extends Composer<_$AppDatabase, $EventTagsTable> {
  $$EventTagsTableOrderingComposer({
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

  ColumnOrderings<int> get serverRev => $composableBuilder(
    column: $table.serverRev,
    builder: (column) => ColumnOrderings(column),
  );

  $$EventsTableOrderingComposer get eventId {
    final $$EventsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.eventId,
      referencedTable: $db.events,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$EventsTableOrderingComposer(
            $db: $db,
            $table: $db.events,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$TagsTableOrderingComposer get tagId {
    final $$TagsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.tagId,
      referencedTable: $db.tags,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TagsTableOrderingComposer(
            $db: $db,
            $table: $db.tags,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$EventTagsTableAnnotationComposer
    extends Composer<_$AppDatabase, $EventTagsTable> {
  $$EventTagsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get syncId =>
      $composableBuilder(column: $table.syncId, builder: (column) => column);

  GeneratedColumn<int> get serverRev =>
      $composableBuilder(column: $table.serverRev, builder: (column) => column);

  $$EventsTableAnnotationComposer get eventId {
    final $$EventsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.eventId,
      referencedTable: $db.events,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$EventsTableAnnotationComposer(
            $db: $db,
            $table: $db.events,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$TagsTableAnnotationComposer get tagId {
    final $$TagsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.tagId,
      referencedTable: $db.tags,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TagsTableAnnotationComposer(
            $db: $db,
            $table: $db.tags,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$EventTagsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $EventTagsTable,
          EventTag,
          $$EventTagsTableFilterComposer,
          $$EventTagsTableOrderingComposer,
          $$EventTagsTableAnnotationComposer,
          $$EventTagsTableCreateCompanionBuilder,
          $$EventTagsTableUpdateCompanionBuilder,
          (EventTag, $$EventTagsTableReferences),
          EventTag,
          PrefetchHooks Function({bool eventId, bool tagId})
        > {
  $$EventTagsTableTableManager(_$AppDatabase db, $EventTagsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$EventTagsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$EventTagsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$EventTagsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> eventId = const Value.absent(),
                Value<int> tagId = const Value.absent(),
                Value<String?> syncId = const Value.absent(),
                Value<int> serverRev = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => EventTagsCompanion(
                eventId: eventId,
                tagId: tagId,
                syncId: syncId,
                serverRev: serverRev,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required int eventId,
                required int tagId,
                Value<String?> syncId = const Value.absent(),
                Value<int> serverRev = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => EventTagsCompanion.insert(
                eventId: eventId,
                tagId: tagId,
                syncId: syncId,
                serverRev: serverRev,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$EventTagsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({eventId = false, tagId = false}) {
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
                    if (eventId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.eventId,
                                referencedTable: $$EventTagsTableReferences
                                    ._eventIdTable(db),
                                referencedColumn: $$EventTagsTableReferences
                                    ._eventIdTable(db)
                                    .id,
                              )
                              as T;
                    }
                    if (tagId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.tagId,
                                referencedTable: $$EventTagsTableReferences
                                    ._tagIdTable(db),
                                referencedColumn: $$EventTagsTableReferences
                                    ._tagIdTable(db)
                                    .id,
                              )
                              as T;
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

typedef $$EventTagsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $EventTagsTable,
      EventTag,
      $$EventTagsTableFilterComposer,
      $$EventTagsTableOrderingComposer,
      $$EventTagsTableAnnotationComposer,
      $$EventTagsTableCreateCompanionBuilder,
      $$EventTagsTableUpdateCompanionBuilder,
      (EventTag, $$EventTagsTableReferences),
      EventTag,
      PrefetchHooks Function({bool eventId, bool tagId})
    >;
typedef $$TodoTagsTableCreateCompanionBuilder =
    TodoTagsCompanion Function({
      required int todoId,
      required int tagId,
      Value<String?> syncId,
      Value<int> serverRev,
      Value<int> rowid,
    });
typedef $$TodoTagsTableUpdateCompanionBuilder =
    TodoTagsCompanion Function({
      Value<int> todoId,
      Value<int> tagId,
      Value<String?> syncId,
      Value<int> serverRev,
      Value<int> rowid,
    });

final class $$TodoTagsTableReferences
    extends BaseReferences<_$AppDatabase, $TodoTagsTable, TodoTag> {
  $$TodoTagsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $TodosTable _todoIdTable(_$AppDatabase db) => db.todos.createAlias(
    $_aliasNameGenerator(db.todoTags.todoId, db.todos.id),
  );

  $$TodosTableProcessedTableManager get todoId {
    final $_column = $_itemColumn<int>('todo_id')!;

    final manager = $$TodosTableTableManager(
      $_db,
      $_db.todos,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_todoIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $TagsTable _tagIdTable(_$AppDatabase db) =>
      db.tags.createAlias($_aliasNameGenerator(db.todoTags.tagId, db.tags.id));

  $$TagsTableProcessedTableManager get tagId {
    final $_column = $_itemColumn<int>('tag_id')!;

    final manager = $$TagsTableTableManager(
      $_db,
      $_db.tags,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_tagIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$TodoTagsTableFilterComposer
    extends Composer<_$AppDatabase, $TodoTagsTable> {
  $$TodoTagsTableFilterComposer({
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

  ColumnFilters<int> get serverRev => $composableBuilder(
    column: $table.serverRev,
    builder: (column) => ColumnFilters(column),
  );

  $$TodosTableFilterComposer get todoId {
    final $$TodosTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.todoId,
      referencedTable: $db.todos,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TodosTableFilterComposer(
            $db: $db,
            $table: $db.todos,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$TagsTableFilterComposer get tagId {
    final $$TagsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.tagId,
      referencedTable: $db.tags,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TagsTableFilterComposer(
            $db: $db,
            $table: $db.tags,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TodoTagsTableOrderingComposer
    extends Composer<_$AppDatabase, $TodoTagsTable> {
  $$TodoTagsTableOrderingComposer({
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

  ColumnOrderings<int> get serverRev => $composableBuilder(
    column: $table.serverRev,
    builder: (column) => ColumnOrderings(column),
  );

  $$TodosTableOrderingComposer get todoId {
    final $$TodosTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.todoId,
      referencedTable: $db.todos,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TodosTableOrderingComposer(
            $db: $db,
            $table: $db.todos,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$TagsTableOrderingComposer get tagId {
    final $$TagsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.tagId,
      referencedTable: $db.tags,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TagsTableOrderingComposer(
            $db: $db,
            $table: $db.tags,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TodoTagsTableAnnotationComposer
    extends Composer<_$AppDatabase, $TodoTagsTable> {
  $$TodoTagsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get syncId =>
      $composableBuilder(column: $table.syncId, builder: (column) => column);

  GeneratedColumn<int> get serverRev =>
      $composableBuilder(column: $table.serverRev, builder: (column) => column);

  $$TodosTableAnnotationComposer get todoId {
    final $$TodosTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.todoId,
      referencedTable: $db.todos,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TodosTableAnnotationComposer(
            $db: $db,
            $table: $db.todos,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$TagsTableAnnotationComposer get tagId {
    final $$TagsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.tagId,
      referencedTable: $db.tags,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TagsTableAnnotationComposer(
            $db: $db,
            $table: $db.tags,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TodoTagsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TodoTagsTable,
          TodoTag,
          $$TodoTagsTableFilterComposer,
          $$TodoTagsTableOrderingComposer,
          $$TodoTagsTableAnnotationComposer,
          $$TodoTagsTableCreateCompanionBuilder,
          $$TodoTagsTableUpdateCompanionBuilder,
          (TodoTag, $$TodoTagsTableReferences),
          TodoTag,
          PrefetchHooks Function({bool todoId, bool tagId})
        > {
  $$TodoTagsTableTableManager(_$AppDatabase db, $TodoTagsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TodoTagsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TodoTagsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TodoTagsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> todoId = const Value.absent(),
                Value<int> tagId = const Value.absent(),
                Value<String?> syncId = const Value.absent(),
                Value<int> serverRev = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TodoTagsCompanion(
                todoId: todoId,
                tagId: tagId,
                syncId: syncId,
                serverRev: serverRev,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required int todoId,
                required int tagId,
                Value<String?> syncId = const Value.absent(),
                Value<int> serverRev = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TodoTagsCompanion.insert(
                todoId: todoId,
                tagId: tagId,
                syncId: syncId,
                serverRev: serverRev,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$TodoTagsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({todoId = false, tagId = false}) {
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
                    if (todoId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.todoId,
                                referencedTable: $$TodoTagsTableReferences
                                    ._todoIdTable(db),
                                referencedColumn: $$TodoTagsTableReferences
                                    ._todoIdTable(db)
                                    .id,
                              )
                              as T;
                    }
                    if (tagId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.tagId,
                                referencedTable: $$TodoTagsTableReferences
                                    ._tagIdTable(db),
                                referencedColumn: $$TodoTagsTableReferences
                                    ._tagIdTable(db)
                                    .id,
                              )
                              as T;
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

typedef $$TodoTagsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TodoTagsTable,
      TodoTag,
      $$TodoTagsTableFilterComposer,
      $$TodoTagsTableOrderingComposer,
      $$TodoTagsTableAnnotationComposer,
      $$TodoTagsTableCreateCompanionBuilder,
      $$TodoTagsTableUpdateCompanionBuilder,
      (TodoTag, $$TodoTagsTableReferences),
      TodoTag,
      PrefetchHooks Function({bool todoId, bool tagId})
    >;
typedef $$AttachmentsTableCreateCompanionBuilder =
    AttachmentsCompanion Function({
      Value<int> id,
      required String parentType,
      required int parentId,
      required String filePath,
      required String fileName,
      Value<int> fileSize,
      Value<String?> mimeType,
      Value<DateTime> createdAt,
      Value<String?> syncId,
      Value<String?> parentSyncId,
      Value<String?> serverFileRef,
      Value<int> serverRev,
    });
typedef $$AttachmentsTableUpdateCompanionBuilder =
    AttachmentsCompanion Function({
      Value<int> id,
      Value<String> parentType,
      Value<int> parentId,
      Value<String> filePath,
      Value<String> fileName,
      Value<int> fileSize,
      Value<String?> mimeType,
      Value<DateTime> createdAt,
      Value<String?> syncId,
      Value<String?> parentSyncId,
      Value<String?> serverFileRef,
      Value<int> serverRev,
    });

class $$AttachmentsTableFilterComposer
    extends Composer<_$AppDatabase, $AttachmentsTable> {
  $$AttachmentsTableFilterComposer({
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

  ColumnFilters<String> get parentType => $composableBuilder(
    column: $table.parentType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get parentId => $composableBuilder(
    column: $table.parentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get filePath => $composableBuilder(
    column: $table.filePath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fileName => $composableBuilder(
    column: $table.fileName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get fileSize => $composableBuilder(
    column: $table.fileSize,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mimeType => $composableBuilder(
    column: $table.mimeType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncId => $composableBuilder(
    column: $table.syncId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get parentSyncId => $composableBuilder(
    column: $table.parentSyncId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get serverFileRef => $composableBuilder(
    column: $table.serverFileRef,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get serverRev => $composableBuilder(
    column: $table.serverRev,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AttachmentsTableOrderingComposer
    extends Composer<_$AppDatabase, $AttachmentsTable> {
  $$AttachmentsTableOrderingComposer({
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

  ColumnOrderings<String> get parentType => $composableBuilder(
    column: $table.parentType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get parentId => $composableBuilder(
    column: $table.parentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get filePath => $composableBuilder(
    column: $table.filePath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fileName => $composableBuilder(
    column: $table.fileName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get fileSize => $composableBuilder(
    column: $table.fileSize,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mimeType => $composableBuilder(
    column: $table.mimeType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncId => $composableBuilder(
    column: $table.syncId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get parentSyncId => $composableBuilder(
    column: $table.parentSyncId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get serverFileRef => $composableBuilder(
    column: $table.serverFileRef,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get serverRev => $composableBuilder(
    column: $table.serverRev,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AttachmentsTableAnnotationComposer
    extends Composer<_$AppDatabase, $AttachmentsTable> {
  $$AttachmentsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get parentType => $composableBuilder(
    column: $table.parentType,
    builder: (column) => column,
  );

  GeneratedColumn<int> get parentId =>
      $composableBuilder(column: $table.parentId, builder: (column) => column);

  GeneratedColumn<String> get filePath =>
      $composableBuilder(column: $table.filePath, builder: (column) => column);

  GeneratedColumn<String> get fileName =>
      $composableBuilder(column: $table.fileName, builder: (column) => column);

  GeneratedColumn<int> get fileSize =>
      $composableBuilder(column: $table.fileSize, builder: (column) => column);

  GeneratedColumn<String> get mimeType =>
      $composableBuilder(column: $table.mimeType, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get syncId =>
      $composableBuilder(column: $table.syncId, builder: (column) => column);

  GeneratedColumn<String> get parentSyncId => $composableBuilder(
    column: $table.parentSyncId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get serverFileRef => $composableBuilder(
    column: $table.serverFileRef,
    builder: (column) => column,
  );

  GeneratedColumn<int> get serverRev =>
      $composableBuilder(column: $table.serverRev, builder: (column) => column);
}

class $$AttachmentsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AttachmentsTable,
          Attachment,
          $$AttachmentsTableFilterComposer,
          $$AttachmentsTableOrderingComposer,
          $$AttachmentsTableAnnotationComposer,
          $$AttachmentsTableCreateCompanionBuilder,
          $$AttachmentsTableUpdateCompanionBuilder,
          (
            Attachment,
            BaseReferences<_$AppDatabase, $AttachmentsTable, Attachment>,
          ),
          Attachment,
          PrefetchHooks Function()
        > {
  $$AttachmentsTableTableManager(_$AppDatabase db, $AttachmentsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AttachmentsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AttachmentsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AttachmentsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> parentType = const Value.absent(),
                Value<int> parentId = const Value.absent(),
                Value<String> filePath = const Value.absent(),
                Value<String> fileName = const Value.absent(),
                Value<int> fileSize = const Value.absent(),
                Value<String?> mimeType = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<String?> syncId = const Value.absent(),
                Value<String?> parentSyncId = const Value.absent(),
                Value<String?> serverFileRef = const Value.absent(),
                Value<int> serverRev = const Value.absent(),
              }) => AttachmentsCompanion(
                id: id,
                parentType: parentType,
                parentId: parentId,
                filePath: filePath,
                fileName: fileName,
                fileSize: fileSize,
                mimeType: mimeType,
                createdAt: createdAt,
                syncId: syncId,
                parentSyncId: parentSyncId,
                serverFileRef: serverFileRef,
                serverRev: serverRev,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String parentType,
                required int parentId,
                required String filePath,
                required String fileName,
                Value<int> fileSize = const Value.absent(),
                Value<String?> mimeType = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<String?> syncId = const Value.absent(),
                Value<String?> parentSyncId = const Value.absent(),
                Value<String?> serverFileRef = const Value.absent(),
                Value<int> serverRev = const Value.absent(),
              }) => AttachmentsCompanion.insert(
                id: id,
                parentType: parentType,
                parentId: parentId,
                filePath: filePath,
                fileName: fileName,
                fileSize: fileSize,
                mimeType: mimeType,
                createdAt: createdAt,
                syncId: syncId,
                parentSyncId: parentSyncId,
                serverFileRef: serverFileRef,
                serverRev: serverRev,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AttachmentsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AttachmentsTable,
      Attachment,
      $$AttachmentsTableFilterComposer,
      $$AttachmentsTableOrderingComposer,
      $$AttachmentsTableAnnotationComposer,
      $$AttachmentsTableCreateCompanionBuilder,
      $$AttachmentsTableUpdateCompanionBuilder,
      (
        Attachment,
        BaseReferences<_$AppDatabase, $AttachmentsTable, Attachment>,
      ),
      Attachment,
      PrefetchHooks Function()
    >;
typedef $$RemindersTableCreateCompanionBuilder =
    RemindersCompanion Function({
      Value<int> id,
      required String parentType,
      required int parentId,
      required DateTime triggerTime,
      Value<int?> offsetSeconds,
      Value<bool> isTriggered,
      Value<String?> syncId,
      Value<String?> parentSyncId,
      Value<int> serverRev,
    });
typedef $$RemindersTableUpdateCompanionBuilder =
    RemindersCompanion Function({
      Value<int> id,
      Value<String> parentType,
      Value<int> parentId,
      Value<DateTime> triggerTime,
      Value<int?> offsetSeconds,
      Value<bool> isTriggered,
      Value<String?> syncId,
      Value<String?> parentSyncId,
      Value<int> serverRev,
    });

class $$RemindersTableFilterComposer
    extends Composer<_$AppDatabase, $RemindersTable> {
  $$RemindersTableFilterComposer({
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

  ColumnFilters<String> get parentType => $composableBuilder(
    column: $table.parentType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get parentId => $composableBuilder(
    column: $table.parentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get triggerTime => $composableBuilder(
    column: $table.triggerTime,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get offsetSeconds => $composableBuilder(
    column: $table.offsetSeconds,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isTriggered => $composableBuilder(
    column: $table.isTriggered,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncId => $composableBuilder(
    column: $table.syncId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get parentSyncId => $composableBuilder(
    column: $table.parentSyncId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get serverRev => $composableBuilder(
    column: $table.serverRev,
    builder: (column) => ColumnFilters(column),
  );
}

class $$RemindersTableOrderingComposer
    extends Composer<_$AppDatabase, $RemindersTable> {
  $$RemindersTableOrderingComposer({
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

  ColumnOrderings<String> get parentType => $composableBuilder(
    column: $table.parentType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get parentId => $composableBuilder(
    column: $table.parentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get triggerTime => $composableBuilder(
    column: $table.triggerTime,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get offsetSeconds => $composableBuilder(
    column: $table.offsetSeconds,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isTriggered => $composableBuilder(
    column: $table.isTriggered,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncId => $composableBuilder(
    column: $table.syncId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get parentSyncId => $composableBuilder(
    column: $table.parentSyncId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get serverRev => $composableBuilder(
    column: $table.serverRev,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$RemindersTableAnnotationComposer
    extends Composer<_$AppDatabase, $RemindersTable> {
  $$RemindersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get parentType => $composableBuilder(
    column: $table.parentType,
    builder: (column) => column,
  );

  GeneratedColumn<int> get parentId =>
      $composableBuilder(column: $table.parentId, builder: (column) => column);

  GeneratedColumn<DateTime> get triggerTime => $composableBuilder(
    column: $table.triggerTime,
    builder: (column) => column,
  );

  GeneratedColumn<int> get offsetSeconds => $composableBuilder(
    column: $table.offsetSeconds,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isTriggered => $composableBuilder(
    column: $table.isTriggered,
    builder: (column) => column,
  );

  GeneratedColumn<String> get syncId =>
      $composableBuilder(column: $table.syncId, builder: (column) => column);

  GeneratedColumn<String> get parentSyncId => $composableBuilder(
    column: $table.parentSyncId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get serverRev =>
      $composableBuilder(column: $table.serverRev, builder: (column) => column);
}

class $$RemindersTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $RemindersTable,
          Reminder,
          $$RemindersTableFilterComposer,
          $$RemindersTableOrderingComposer,
          $$RemindersTableAnnotationComposer,
          $$RemindersTableCreateCompanionBuilder,
          $$RemindersTableUpdateCompanionBuilder,
          (Reminder, BaseReferences<_$AppDatabase, $RemindersTable, Reminder>),
          Reminder,
          PrefetchHooks Function()
        > {
  $$RemindersTableTableManager(_$AppDatabase db, $RemindersTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RemindersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RemindersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RemindersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> parentType = const Value.absent(),
                Value<int> parentId = const Value.absent(),
                Value<DateTime> triggerTime = const Value.absent(),
                Value<int?> offsetSeconds = const Value.absent(),
                Value<bool> isTriggered = const Value.absent(),
                Value<String?> syncId = const Value.absent(),
                Value<String?> parentSyncId = const Value.absent(),
                Value<int> serverRev = const Value.absent(),
              }) => RemindersCompanion(
                id: id,
                parentType: parentType,
                parentId: parentId,
                triggerTime: triggerTime,
                offsetSeconds: offsetSeconds,
                isTriggered: isTriggered,
                syncId: syncId,
                parentSyncId: parentSyncId,
                serverRev: serverRev,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String parentType,
                required int parentId,
                required DateTime triggerTime,
                Value<int?> offsetSeconds = const Value.absent(),
                Value<bool> isTriggered = const Value.absent(),
                Value<String?> syncId = const Value.absent(),
                Value<String?> parentSyncId = const Value.absent(),
                Value<int> serverRev = const Value.absent(),
              }) => RemindersCompanion.insert(
                id: id,
                parentType: parentType,
                parentId: parentId,
                triggerTime: triggerTime,
                offsetSeconds: offsetSeconds,
                isTriggered: isTriggered,
                syncId: syncId,
                parentSyncId: parentSyncId,
                serverRev: serverRev,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$RemindersTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $RemindersTable,
      Reminder,
      $$RemindersTableFilterComposer,
      $$RemindersTableOrderingComposer,
      $$RemindersTableAnnotationComposer,
      $$RemindersTableCreateCompanionBuilder,
      $$RemindersTableUpdateCompanionBuilder,
      (Reminder, BaseReferences<_$AppDatabase, $RemindersTable, Reminder>),
      Reminder,
      PrefetchHooks Function()
    >;
typedef $$SyncOutboxTableCreateCompanionBuilder =
    SyncOutboxCompanion Function({
      required String opId,
      required String recordId,
      required String type,
      required String op,
      Value<String?> payloadJson,
      Value<int?> baseRev,
      required DateTime createdAt,
      Value<int> rowid,
    });
typedef $$SyncOutboxTableUpdateCompanionBuilder =
    SyncOutboxCompanion Function({
      Value<String> opId,
      Value<String> recordId,
      Value<String> type,
      Value<String> op,
      Value<String?> payloadJson,
      Value<int?> baseRev,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

class $$SyncOutboxTableFilterComposer
    extends Composer<_$AppDatabase, $SyncOutboxTable> {
  $$SyncOutboxTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get opId => $composableBuilder(
    column: $table.opId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get recordId => $composableBuilder(
    column: $table.recordId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get op => $composableBuilder(
    column: $table.op,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get baseRev => $composableBuilder(
    column: $table.baseRev,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SyncOutboxTableOrderingComposer
    extends Composer<_$AppDatabase, $SyncOutboxTable> {
  $$SyncOutboxTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get opId => $composableBuilder(
    column: $table.opId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get recordId => $composableBuilder(
    column: $table.recordId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get op => $composableBuilder(
    column: $table.op,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get baseRev => $composableBuilder(
    column: $table.baseRev,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SyncOutboxTableAnnotationComposer
    extends Composer<_$AppDatabase, $SyncOutboxTable> {
  $$SyncOutboxTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get opId =>
      $composableBuilder(column: $table.opId, builder: (column) => column);

  GeneratedColumn<String> get recordId =>
      $composableBuilder(column: $table.recordId, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get op =>
      $composableBuilder(column: $table.op, builder: (column) => column);

  GeneratedColumn<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => column,
  );

  GeneratedColumn<int> get baseRev =>
      $composableBuilder(column: $table.baseRev, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$SyncOutboxTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SyncOutboxTable,
          SyncOutboxEntry,
          $$SyncOutboxTableFilterComposer,
          $$SyncOutboxTableOrderingComposer,
          $$SyncOutboxTableAnnotationComposer,
          $$SyncOutboxTableCreateCompanionBuilder,
          $$SyncOutboxTableUpdateCompanionBuilder,
          (
            SyncOutboxEntry,
            BaseReferences<_$AppDatabase, $SyncOutboxTable, SyncOutboxEntry>,
          ),
          SyncOutboxEntry,
          PrefetchHooks Function()
        > {
  $$SyncOutboxTableTableManager(_$AppDatabase db, $SyncOutboxTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncOutboxTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncOutboxTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncOutboxTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> opId = const Value.absent(),
                Value<String> recordId = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<String> op = const Value.absent(),
                Value<String?> payloadJson = const Value.absent(),
                Value<int?> baseRev = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncOutboxCompanion(
                opId: opId,
                recordId: recordId,
                type: type,
                op: op,
                payloadJson: payloadJson,
                baseRev: baseRev,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String opId,
                required String recordId,
                required String type,
                required String op,
                Value<String?> payloadJson = const Value.absent(),
                Value<int?> baseRev = const Value.absent(),
                required DateTime createdAt,
                Value<int> rowid = const Value.absent(),
              }) => SyncOutboxCompanion.insert(
                opId: opId,
                recordId: recordId,
                type: type,
                op: op,
                payloadJson: payloadJson,
                baseRev: baseRev,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SyncOutboxTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SyncOutboxTable,
      SyncOutboxEntry,
      $$SyncOutboxTableFilterComposer,
      $$SyncOutboxTableOrderingComposer,
      $$SyncOutboxTableAnnotationComposer,
      $$SyncOutboxTableCreateCompanionBuilder,
      $$SyncOutboxTableUpdateCompanionBuilder,
      (
        SyncOutboxEntry,
        BaseReferences<_$AppDatabase, $SyncOutboxTable, SyncOutboxEntry>,
      ),
      SyncOutboxEntry,
      PrefetchHooks Function()
    >;
typedef $$TaskAllocationsTableCreateCompanionBuilder =
    TaskAllocationsCompanion Function({
      Value<int> id,
      Value<int?> todoId,
      Value<String?> todoSyncId,
      Value<String?> occurrenceId,
      required DateTime startAt,
      required DateTime endAt,
      Value<String> state,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<String?> syncId,
      Value<int> serverRev,
    });
typedef $$TaskAllocationsTableUpdateCompanionBuilder =
    TaskAllocationsCompanion Function({
      Value<int> id,
      Value<int?> todoId,
      Value<String?> todoSyncId,
      Value<String?> occurrenceId,
      Value<DateTime> startAt,
      Value<DateTime> endAt,
      Value<String> state,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<String?> syncId,
      Value<int> serverRev,
    });

final class $$TaskAllocationsTableReferences
    extends
        BaseReferences<_$AppDatabase, $TaskAllocationsTable, TaskAllocation> {
  $$TaskAllocationsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $TodosTable _todoIdTable(_$AppDatabase db) => db.todos.createAlias(
    $_aliasNameGenerator(db.taskAllocations.todoId, db.todos.id),
  );

  $$TodosTableProcessedTableManager? get todoId {
    final $_column = $_itemColumn<int>('todo_id');
    if ($_column == null) return null;
    final manager = $$TodosTableTableManager(
      $_db,
      $_db.todos,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_todoIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$TaskAllocationsTableFilterComposer
    extends Composer<_$AppDatabase, $TaskAllocationsTable> {
  $$TaskAllocationsTableFilterComposer({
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

  ColumnFilters<String> get todoSyncId => $composableBuilder(
    column: $table.todoSyncId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get occurrenceId => $composableBuilder(
    column: $table.occurrenceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get startAt =>
      $composableBuilder(
        column: $table.startAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get endAt =>
      $composableBuilder(
        column: $table.endAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get state => $composableBuilder(
    column: $table.state,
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

  ColumnFilters<String> get syncId => $composableBuilder(
    column: $table.syncId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get serverRev => $composableBuilder(
    column: $table.serverRev,
    builder: (column) => ColumnFilters(column),
  );

  $$TodosTableFilterComposer get todoId {
    final $$TodosTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.todoId,
      referencedTable: $db.todos,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TodosTableFilterComposer(
            $db: $db,
            $table: $db.todos,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TaskAllocationsTableOrderingComposer
    extends Composer<_$AppDatabase, $TaskAllocationsTable> {
  $$TaskAllocationsTableOrderingComposer({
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

  ColumnOrderings<String> get todoSyncId => $composableBuilder(
    column: $table.todoSyncId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get occurrenceId => $composableBuilder(
    column: $table.occurrenceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get startAt => $composableBuilder(
    column: $table.startAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get endAt => $composableBuilder(
    column: $table.endAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get state => $composableBuilder(
    column: $table.state,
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

  ColumnOrderings<String> get syncId => $composableBuilder(
    column: $table.syncId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get serverRev => $composableBuilder(
    column: $table.serverRev,
    builder: (column) => ColumnOrderings(column),
  );

  $$TodosTableOrderingComposer get todoId {
    final $$TodosTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.todoId,
      referencedTable: $db.todos,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TodosTableOrderingComposer(
            $db: $db,
            $table: $db.todos,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TaskAllocationsTableAnnotationComposer
    extends Composer<_$AppDatabase, $TaskAllocationsTable> {
  $$TaskAllocationsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get todoSyncId => $composableBuilder(
    column: $table.todoSyncId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get occurrenceId => $composableBuilder(
    column: $table.occurrenceId,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<DateTime, int> get startAt =>
      $composableBuilder(column: $table.startAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get endAt =>
      $composableBuilder(column: $table.endAt, builder: (column) => column);

  GeneratedColumn<String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<String> get syncId =>
      $composableBuilder(column: $table.syncId, builder: (column) => column);

  GeneratedColumn<int> get serverRev =>
      $composableBuilder(column: $table.serverRev, builder: (column) => column);

  $$TodosTableAnnotationComposer get todoId {
    final $$TodosTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.todoId,
      referencedTable: $db.todos,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TodosTableAnnotationComposer(
            $db: $db,
            $table: $db.todos,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TaskAllocationsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TaskAllocationsTable,
          TaskAllocation,
          $$TaskAllocationsTableFilterComposer,
          $$TaskAllocationsTableOrderingComposer,
          $$TaskAllocationsTableAnnotationComposer,
          $$TaskAllocationsTableCreateCompanionBuilder,
          $$TaskAllocationsTableUpdateCompanionBuilder,
          (TaskAllocation, $$TaskAllocationsTableReferences),
          TaskAllocation,
          PrefetchHooks Function({bool todoId})
        > {
  $$TaskAllocationsTableTableManager(
    _$AppDatabase db,
    $TaskAllocationsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TaskAllocationsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TaskAllocationsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TaskAllocationsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> todoId = const Value.absent(),
                Value<String?> todoSyncId = const Value.absent(),
                Value<String?> occurrenceId = const Value.absent(),
                Value<DateTime> startAt = const Value.absent(),
                Value<DateTime> endAt = const Value.absent(),
                Value<String> state = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<String?> syncId = const Value.absent(),
                Value<int> serverRev = const Value.absent(),
              }) => TaskAllocationsCompanion(
                id: id,
                todoId: todoId,
                todoSyncId: todoSyncId,
                occurrenceId: occurrenceId,
                startAt: startAt,
                endAt: endAt,
                state: state,
                createdAt: createdAt,
                updatedAt: updatedAt,
                syncId: syncId,
                serverRev: serverRev,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> todoId = const Value.absent(),
                Value<String?> todoSyncId = const Value.absent(),
                Value<String?> occurrenceId = const Value.absent(),
                required DateTime startAt,
                required DateTime endAt,
                Value<String> state = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<String?> syncId = const Value.absent(),
                Value<int> serverRev = const Value.absent(),
              }) => TaskAllocationsCompanion.insert(
                id: id,
                todoId: todoId,
                todoSyncId: todoSyncId,
                occurrenceId: occurrenceId,
                startAt: startAt,
                endAt: endAt,
                state: state,
                createdAt: createdAt,
                updatedAt: updatedAt,
                syncId: syncId,
                serverRev: serverRev,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$TaskAllocationsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({todoId = false}) {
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
                    if (todoId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.todoId,
                                referencedTable:
                                    $$TaskAllocationsTableReferences
                                        ._todoIdTable(db),
                                referencedColumn:
                                    $$TaskAllocationsTableReferences
                                        ._todoIdTable(db)
                                        .id,
                              )
                              as T;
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

typedef $$TaskAllocationsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TaskAllocationsTable,
      TaskAllocation,
      $$TaskAllocationsTableFilterComposer,
      $$TaskAllocationsTableOrderingComposer,
      $$TaskAllocationsTableAnnotationComposer,
      $$TaskAllocationsTableCreateCompanionBuilder,
      $$TaskAllocationsTableUpdateCompanionBuilder,
      (TaskAllocation, $$TaskAllocationsTableReferences),
      TaskAllocation,
      PrefetchHooks Function({bool todoId})
    >;
typedef $$TaskInstanceStatesTableCreateCompanionBuilder =
    TaskInstanceStatesCompanion Function({
      Value<int> id,
      required String syncId,
      required String todoSyncId,
      Value<int?> todoId,
      required String occurrenceId,
      Value<String> status,
      Value<DateTime?> completedAt,
      Value<DateTime> updatedAt,
      Value<int> serverRev,
    });
typedef $$TaskInstanceStatesTableUpdateCompanionBuilder =
    TaskInstanceStatesCompanion Function({
      Value<int> id,
      Value<String> syncId,
      Value<String> todoSyncId,
      Value<int?> todoId,
      Value<String> occurrenceId,
      Value<String> status,
      Value<DateTime?> completedAt,
      Value<DateTime> updatedAt,
      Value<int> serverRev,
    });

class $$TaskInstanceStatesTableFilterComposer
    extends Composer<_$AppDatabase, $TaskInstanceStatesTable> {
  $$TaskInstanceStatesTableFilterComposer({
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

  ColumnFilters<String> get todoSyncId => $composableBuilder(
    column: $table.todoSyncId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get todoId => $composableBuilder(
    column: $table.todoId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get occurrenceId => $composableBuilder(
    column: $table.occurrenceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get serverRev => $composableBuilder(
    column: $table.serverRev,
    builder: (column) => ColumnFilters(column),
  );
}

class $$TaskInstanceStatesTableOrderingComposer
    extends Composer<_$AppDatabase, $TaskInstanceStatesTable> {
  $$TaskInstanceStatesTableOrderingComposer({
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

  ColumnOrderings<String> get todoSyncId => $composableBuilder(
    column: $table.todoSyncId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get todoId => $composableBuilder(
    column: $table.todoId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get occurrenceId => $composableBuilder(
    column: $table.occurrenceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get serverRev => $composableBuilder(
    column: $table.serverRev,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$TaskInstanceStatesTableAnnotationComposer
    extends Composer<_$AppDatabase, $TaskInstanceStatesTable> {
  $$TaskInstanceStatesTableAnnotationComposer({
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

  GeneratedColumn<String> get todoSyncId => $composableBuilder(
    column: $table.todoSyncId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get todoId =>
      $composableBuilder(column: $table.todoId, builder: (column) => column);

  GeneratedColumn<String> get occurrenceId => $composableBuilder(
    column: $table.occurrenceId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get serverRev =>
      $composableBuilder(column: $table.serverRev, builder: (column) => column);
}

class $$TaskInstanceStatesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TaskInstanceStatesTable,
          TaskInstanceState,
          $$TaskInstanceStatesTableFilterComposer,
          $$TaskInstanceStatesTableOrderingComposer,
          $$TaskInstanceStatesTableAnnotationComposer,
          $$TaskInstanceStatesTableCreateCompanionBuilder,
          $$TaskInstanceStatesTableUpdateCompanionBuilder,
          (
            TaskInstanceState,
            BaseReferences<
              _$AppDatabase,
              $TaskInstanceStatesTable,
              TaskInstanceState
            >,
          ),
          TaskInstanceState,
          PrefetchHooks Function()
        > {
  $$TaskInstanceStatesTableTableManager(
    _$AppDatabase db,
    $TaskInstanceStatesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TaskInstanceStatesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TaskInstanceStatesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TaskInstanceStatesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> syncId = const Value.absent(),
                Value<String> todoSyncId = const Value.absent(),
                Value<int?> todoId = const Value.absent(),
                Value<String> occurrenceId = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<DateTime?> completedAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> serverRev = const Value.absent(),
              }) => TaskInstanceStatesCompanion(
                id: id,
                syncId: syncId,
                todoSyncId: todoSyncId,
                todoId: todoId,
                occurrenceId: occurrenceId,
                status: status,
                completedAt: completedAt,
                updatedAt: updatedAt,
                serverRev: serverRev,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String syncId,
                required String todoSyncId,
                Value<int?> todoId = const Value.absent(),
                required String occurrenceId,
                Value<String> status = const Value.absent(),
                Value<DateTime?> completedAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> serverRev = const Value.absent(),
              }) => TaskInstanceStatesCompanion.insert(
                id: id,
                syncId: syncId,
                todoSyncId: todoSyncId,
                todoId: todoId,
                occurrenceId: occurrenceId,
                status: status,
                completedAt: completedAt,
                updatedAt: updatedAt,
                serverRev: serverRev,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$TaskInstanceStatesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TaskInstanceStatesTable,
      TaskInstanceState,
      $$TaskInstanceStatesTableFilterComposer,
      $$TaskInstanceStatesTableOrderingComposer,
      $$TaskInstanceStatesTableAnnotationComposer,
      $$TaskInstanceStatesTableCreateCompanionBuilder,
      $$TaskInstanceStatesTableUpdateCompanionBuilder,
      (
        TaskInstanceState,
        BaseReferences<
          _$AppDatabase,
          $TaskInstanceStatesTable,
          TaskInstanceState
        >,
      ),
      TaskInstanceState,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$CalendarsTableTableManager get calendars =>
      $$CalendarsTableTableManager(_db, _db.calendars);
  $$EventsTableTableManager get events =>
      $$EventsTableTableManager(_db, _db.events);
  $$TodosTableTableManager get todos =>
      $$TodosTableTableManager(_db, _db.todos);
  $$TagsTableTableManager get tags => $$TagsTableTableManager(_db, _db.tags);
  $$EventTagsTableTableManager get eventTags =>
      $$EventTagsTableTableManager(_db, _db.eventTags);
  $$TodoTagsTableTableManager get todoTags =>
      $$TodoTagsTableTableManager(_db, _db.todoTags);
  $$AttachmentsTableTableManager get attachments =>
      $$AttachmentsTableTableManager(_db, _db.attachments);
  $$RemindersTableTableManager get reminders =>
      $$RemindersTableTableManager(_db, _db.reminders);
  $$SyncOutboxTableTableManager get syncOutbox =>
      $$SyncOutboxTableTableManager(_db, _db.syncOutbox);
  $$TaskAllocationsTableTableManager get taskAllocations =>
      $$TaskAllocationsTableTableManager(_db, _db.taskAllocations);
  $$TaskInstanceStatesTableTableManager get taskInstanceStates =>
      $$TaskInstanceStatesTableTableManager(_db, _db.taskInstanceStates);
}
