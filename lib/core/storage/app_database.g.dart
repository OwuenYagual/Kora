// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class StorageProbe extends Table
    with TableInfo<StorageProbe, StorageProbeData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  StorageProbe(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'PRIMARY KEY CHECK (id = 1)',
  );
  static const VerificationMeta _probeBitMeta = const VerificationMeta(
    'probeBit',
  );
  late final GeneratedColumn<int> probeBit = GeneratedColumn<int>(
    'probe_bit',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (probe_bit IN (0, 1))',
  );
  @override
  List<GeneratedColumn> get $columns => [id, probeBit];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'storage_probe';
  @override
  VerificationContext validateIntegrity(
    Insertable<StorageProbeData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('probe_bit')) {
      context.handle(
        _probeBitMeta,
        probeBit.isAcceptableOrUnknown(data['probe_bit']!, _probeBitMeta),
      );
    } else if (isInserting) {
      context.missing(_probeBitMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  StorageProbeData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StorageProbeData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      probeBit: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}probe_bit'],
      )!,
    );
  }

  @override
  StorageProbe createAlias(String alias) {
    return StorageProbe(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class StorageProbeData extends DataClass
    implements Insertable<StorageProbeData> {
  final int id;
  final int probeBit;
  const StorageProbeData({required this.id, required this.probeBit});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['probe_bit'] = Variable<int>(probeBit);
    return map;
  }

  StorageProbeCompanion toCompanion(bool nullToAbsent) {
    return StorageProbeCompanion(id: Value(id), probeBit: Value(probeBit));
  }

  factory StorageProbeData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StorageProbeData(
      id: serializer.fromJson<int>(json['id']),
      probeBit: serializer.fromJson<int>(json['probe_bit']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'probe_bit': serializer.toJson<int>(probeBit),
    };
  }

  StorageProbeData copyWith({int? id, int? probeBit}) =>
      StorageProbeData(id: id ?? this.id, probeBit: probeBit ?? this.probeBit);
  StorageProbeData copyWithCompanion(StorageProbeCompanion data) {
    return StorageProbeData(
      id: data.id.present ? data.id.value : this.id,
      probeBit: data.probeBit.present ? data.probeBit.value : this.probeBit,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StorageProbeData(')
          ..write('id: $id, ')
          ..write('probeBit: $probeBit')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, probeBit);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StorageProbeData &&
          other.id == this.id &&
          other.probeBit == this.probeBit);
}

class StorageProbeCompanion extends UpdateCompanion<StorageProbeData> {
  final Value<int> id;
  final Value<int> probeBit;
  const StorageProbeCompanion({
    this.id = const Value.absent(),
    this.probeBit = const Value.absent(),
  });
  StorageProbeCompanion.insert({
    this.id = const Value.absent(),
    required int probeBit,
  }) : probeBit = Value(probeBit);
  static Insertable<StorageProbeData> custom({
    Expression<int>? id,
    Expression<int>? probeBit,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (probeBit != null) 'probe_bit': probeBit,
    });
  }

  StorageProbeCompanion copyWith({Value<int>? id, Value<int>? probeBit}) {
    return StorageProbeCompanion(
      id: id ?? this.id,
      probeBit: probeBit ?? this.probeBit,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (probeBit.present) {
      map['probe_bit'] = Variable<int>(probeBit.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StorageProbeCompanion(')
          ..write('id: $id, ')
          ..write('probeBit: $probeBit')
          ..write(')'))
        .toString();
  }
}

class AppearancePreference extends Table
    with TableInfo<AppearancePreference, AppearancePreferenceData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  AppearancePreference(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'PRIMARY KEY CHECK (id = 1)',
  );
  static const VerificationMeta _modeMeta = const VerificationMeta('mode');
  late final GeneratedColumn<String> mode = GeneratedColumn<String>(
    'mode',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _updatedAtUtcMsMeta = const VerificationMeta(
    'updatedAtUtcMs',
  );
  late final GeneratedColumn<int> updatedAtUtcMs = GeneratedColumn<int>(
    'updated_at_utc_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [id, mode, updatedAtUtcMs];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'appearance_preference';
  @override
  VerificationContext validateIntegrity(
    Insertable<AppearancePreferenceData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('mode')) {
      context.handle(
        _modeMeta,
        mode.isAcceptableOrUnknown(data['mode']!, _modeMeta),
      );
    } else if (isInserting) {
      context.missing(_modeMeta);
    }
    if (data.containsKey('updated_at_utc_ms')) {
      context.handle(
        _updatedAtUtcMsMeta,
        updatedAtUtcMs.isAcceptableOrUnknown(
          data['updated_at_utc_ms']!,
          _updatedAtUtcMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_updatedAtUtcMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AppearancePreferenceData map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AppearancePreferenceData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      mode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mode'],
      )!,
      updatedAtUtcMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at_utc_ms'],
      )!,
    );
  }

  @override
  AppearancePreference createAlias(String alias) {
    return AppearancePreference(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class AppearancePreferenceData extends DataClass
    implements Insertable<AppearancePreferenceData> {
  final int id;
  final String mode;
  final int updatedAtUtcMs;
  const AppearancePreferenceData({
    required this.id,
    required this.mode,
    required this.updatedAtUtcMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['mode'] = Variable<String>(mode);
    map['updated_at_utc_ms'] = Variable<int>(updatedAtUtcMs);
    return map;
  }

  AppearancePreferenceCompanion toCompanion(bool nullToAbsent) {
    return AppearancePreferenceCompanion(
      id: Value(id),
      mode: Value(mode),
      updatedAtUtcMs: Value(updatedAtUtcMs),
    );
  }

  factory AppearancePreferenceData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AppearancePreferenceData(
      id: serializer.fromJson<int>(json['id']),
      mode: serializer.fromJson<String>(json['mode']),
      updatedAtUtcMs: serializer.fromJson<int>(json['updated_at_utc_ms']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'mode': serializer.toJson<String>(mode),
      'updated_at_utc_ms': serializer.toJson<int>(updatedAtUtcMs),
    };
  }

  AppearancePreferenceData copyWith({
    int? id,
    String? mode,
    int? updatedAtUtcMs,
  }) => AppearancePreferenceData(
    id: id ?? this.id,
    mode: mode ?? this.mode,
    updatedAtUtcMs: updatedAtUtcMs ?? this.updatedAtUtcMs,
  );
  AppearancePreferenceData copyWithCompanion(
    AppearancePreferenceCompanion data,
  ) {
    return AppearancePreferenceData(
      id: data.id.present ? data.id.value : this.id,
      mode: data.mode.present ? data.mode.value : this.mode,
      updatedAtUtcMs: data.updatedAtUtcMs.present
          ? data.updatedAtUtcMs.value
          : this.updatedAtUtcMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AppearancePreferenceData(')
          ..write('id: $id, ')
          ..write('mode: $mode, ')
          ..write('updatedAtUtcMs: $updatedAtUtcMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, mode, updatedAtUtcMs);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AppearancePreferenceData &&
          other.id == this.id &&
          other.mode == this.mode &&
          other.updatedAtUtcMs == this.updatedAtUtcMs);
}

class AppearancePreferenceCompanion
    extends UpdateCompanion<AppearancePreferenceData> {
  final Value<int> id;
  final Value<String> mode;
  final Value<int> updatedAtUtcMs;
  const AppearancePreferenceCompanion({
    this.id = const Value.absent(),
    this.mode = const Value.absent(),
    this.updatedAtUtcMs = const Value.absent(),
  });
  AppearancePreferenceCompanion.insert({
    this.id = const Value.absent(),
    required String mode,
    required int updatedAtUtcMs,
  }) : mode = Value(mode),
       updatedAtUtcMs = Value(updatedAtUtcMs);
  static Insertable<AppearancePreferenceData> custom({
    Expression<int>? id,
    Expression<String>? mode,
    Expression<int>? updatedAtUtcMs,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (mode != null) 'mode': mode,
      if (updatedAtUtcMs != null) 'updated_at_utc_ms': updatedAtUtcMs,
    });
  }

  AppearancePreferenceCompanion copyWith({
    Value<int>? id,
    Value<String>? mode,
    Value<int>? updatedAtUtcMs,
  }) {
    return AppearancePreferenceCompanion(
      id: id ?? this.id,
      mode: mode ?? this.mode,
      updatedAtUtcMs: updatedAtUtcMs ?? this.updatedAtUtcMs,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (mode.present) {
      map['mode'] = Variable<String>(mode.value);
    }
    if (updatedAtUtcMs.present) {
      map['updated_at_utc_ms'] = Variable<int>(updatedAtUtcMs.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AppearancePreferenceCompanion(')
          ..write('id: $id, ')
          ..write('mode: $mode, ')
          ..write('updatedAtUtcMs: $updatedAtUtcMs')
          ..write(')'))
        .toString();
  }
}

class InitialRegistryState extends Table
    with TableInfo<InitialRegistryState, InitialRegistryStateData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  InitialRegistryState(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'PRIMARY KEY CHECK (id = 1)',
  );
  static const VerificationMeta _stateMeta = const VerificationMeta('state');
  late final GeneratedColumn<String> state = GeneratedColumn<String>(
    'state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (state = \'empty\')',
  );
  @override
  List<GeneratedColumn> get $columns => [id, state];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'initial_registry_state';
  @override
  VerificationContext validateIntegrity(
    Insertable<InitialRegistryStateData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('state')) {
      context.handle(
        _stateMeta,
        state.isAcceptableOrUnknown(data['state']!, _stateMeta),
      );
    } else if (isInserting) {
      context.missing(_stateMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  InitialRegistryStateData map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return InitialRegistryStateData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      state: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}state'],
      )!,
    );
  }

  @override
  InitialRegistryState createAlias(String alias) {
    return InitialRegistryState(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class InitialRegistryStateData extends DataClass
    implements Insertable<InitialRegistryStateData> {
  final int id;
  final String state;
  const InitialRegistryStateData({required this.id, required this.state});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['state'] = Variable<String>(state);
    return map;
  }

  InitialRegistryStateCompanion toCompanion(bool nullToAbsent) {
    return InitialRegistryStateCompanion(id: Value(id), state: Value(state));
  }

  factory InitialRegistryStateData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return InitialRegistryStateData(
      id: serializer.fromJson<int>(json['id']),
      state: serializer.fromJson<String>(json['state']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'state': serializer.toJson<String>(state),
    };
  }

  InitialRegistryStateData copyWith({int? id, String? state}) =>
      InitialRegistryStateData(id: id ?? this.id, state: state ?? this.state);
  InitialRegistryStateData copyWithCompanion(
    InitialRegistryStateCompanion data,
  ) {
    return InitialRegistryStateData(
      id: data.id.present ? data.id.value : this.id,
      state: data.state.present ? data.state.value : this.state,
    );
  }

  @override
  String toString() {
    return (StringBuffer('InitialRegistryStateData(')
          ..write('id: $id, ')
          ..write('state: $state')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, state);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is InitialRegistryStateData &&
          other.id == this.id &&
          other.state == this.state);
}

class InitialRegistryStateCompanion
    extends UpdateCompanion<InitialRegistryStateData> {
  final Value<int> id;
  final Value<String> state;
  const InitialRegistryStateCompanion({
    this.id = const Value.absent(),
    this.state = const Value.absent(),
  });
  InitialRegistryStateCompanion.insert({
    this.id = const Value.absent(),
    required String state,
  }) : state = Value(state);
  static Insertable<InitialRegistryStateData> custom({
    Expression<int>? id,
    Expression<String>? state,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (state != null) 'state': state,
    });
  }

  InitialRegistryStateCompanion copyWith({
    Value<int>? id,
    Value<String>? state,
  }) {
    return InitialRegistryStateCompanion(
      id: id ?? this.id,
      state: state ?? this.state,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (state.present) {
      map['state'] = Variable<String>(state.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('InitialRegistryStateCompanion(')
          ..write('id: $id, ')
          ..write('state: $state')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final StorageProbe storageProbe = StorageProbe(this);
  late final AppearancePreference appearancePreference = AppearancePreference(
    this,
  );
  late final InitialRegistryState initialRegistryState = InitialRegistryState(
    this,
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    storageProbe,
    appearancePreference,
    initialRegistryState,
    OnCreateQuery('INSERT INTO storage_probe (id, probe_bit) VALUES (1, 0)'),
    OnCreateQuery(
      'INSERT INTO initial_registry_state (id, state) VALUES (1, \'empty\')',
    ),
  ];
}

typedef $StorageProbeCreateCompanionBuilder = StorageProbeCompanion Function({
  Value<int> id,
  required int probeBit,
});
typedef $StorageProbeUpdateCompanionBuilder = StorageProbeCompanion Function({
  Value<int> id,
  Value<int> probeBit,
});

class $StorageProbeFilterComposer
    extends Composer<_$AppDatabase, StorageProbe> {
  $StorageProbeFilterComposer({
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

  ColumnFilters<int> get probeBit => $composableBuilder(
    column: $table.probeBit,
    builder: (column) => ColumnFilters(column),
  );
}

class $StorageProbeOrderingComposer
    extends Composer<_$AppDatabase, StorageProbe> {
  $StorageProbeOrderingComposer({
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

  ColumnOrderings<int> get probeBit => $composableBuilder(
    column: $table.probeBit,
    builder: (column) => ColumnOrderings(column),
  );
}

class $StorageProbeAnnotationComposer
    extends Composer<_$AppDatabase, StorageProbe> {
  $StorageProbeAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get probeBit =>
      $composableBuilder(column: $table.probeBit, builder: (column) => column);
}

class $StorageProbeTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          StorageProbe,
          StorageProbeData,
          $StorageProbeFilterComposer,
          $StorageProbeOrderingComposer,
          $StorageProbeAnnotationComposer,
          $StorageProbeCreateCompanionBuilder,
          $StorageProbeUpdateCompanionBuilder,
          (
            StorageProbeData,
            BaseReferences<_$AppDatabase, StorageProbe, StorageProbeData>,
          ),
          StorageProbeData,
          PrefetchHooks Function()
        > {
  $StorageProbeTableManager(_$AppDatabase db, StorageProbe table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $StorageProbeFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $StorageProbeOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $StorageProbeAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<int> probeBit = const Value.absent(),
          }) => StorageProbeCompanion(id: id, probeBit: probeBit),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required int probeBit,
          }) => StorageProbeCompanion.insert(id: id, probeBit: probeBit),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<StorageProbe, StorageProbeData>(table),
                  BaseReferences<_$AppDatabase, StorageProbe, StorageProbeData>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $StorageProbeProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      StorageProbe,
      StorageProbeData,
      $StorageProbeFilterComposer,
      $StorageProbeOrderingComposer,
      $StorageProbeAnnotationComposer,
      $StorageProbeCreateCompanionBuilder,
      $StorageProbeUpdateCompanionBuilder,
      (
        StorageProbeData,
        BaseReferences<_$AppDatabase, StorageProbe, StorageProbeData>,
      ),
      StorageProbeData,
      PrefetchHooks Function()
    >;
typedef $AppearancePreferenceCreateCompanionBuilder =
    AppearancePreferenceCompanion Function({
      Value<int> id,
      required String mode,
      required int updatedAtUtcMs,
    });
typedef $AppearancePreferenceUpdateCompanionBuilder =
    AppearancePreferenceCompanion Function({
      Value<int> id,
      Value<String> mode,
      Value<int> updatedAtUtcMs,
    });

class $AppearancePreferenceFilterComposer
    extends Composer<_$AppDatabase, AppearancePreference> {
  $AppearancePreferenceFilterComposer({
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

  ColumnFilters<String> get mode => $composableBuilder(
    column: $table.mode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAtUtcMs => $composableBuilder(
    column: $table.updatedAtUtcMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $AppearancePreferenceOrderingComposer
    extends Composer<_$AppDatabase, AppearancePreference> {
  $AppearancePreferenceOrderingComposer({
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

  ColumnOrderings<String> get mode => $composableBuilder(
    column: $table.mode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAtUtcMs => $composableBuilder(
    column: $table.updatedAtUtcMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $AppearancePreferenceAnnotationComposer
    extends Composer<_$AppDatabase, AppearancePreference> {
  $AppearancePreferenceAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get mode =>
      $composableBuilder(column: $table.mode, builder: (column) => column);

  GeneratedColumn<int> get updatedAtUtcMs => $composableBuilder(
    column: $table.updatedAtUtcMs,
    builder: (column) => column,
  );
}

class $AppearancePreferenceTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          AppearancePreference,
          AppearancePreferenceData,
          $AppearancePreferenceFilterComposer,
          $AppearancePreferenceOrderingComposer,
          $AppearancePreferenceAnnotationComposer,
          $AppearancePreferenceCreateCompanionBuilder,
          $AppearancePreferenceUpdateCompanionBuilder,
          (
            AppearancePreferenceData,
            BaseReferences<
              _$AppDatabase,
              AppearancePreference,
              AppearancePreferenceData
            >,
          ),
          AppearancePreferenceData,
          PrefetchHooks Function()
        > {
  $AppearancePreferenceTableManager(
    _$AppDatabase db,
    AppearancePreference table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $AppearancePreferenceFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $AppearancePreferenceOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $AppearancePreferenceAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> mode = const Value.absent(),
                Value<int> updatedAtUtcMs = const Value.absent(),
              }) => AppearancePreferenceCompanion(
                id: id,
                mode: mode,
                updatedAtUtcMs: updatedAtUtcMs,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String mode,
                required int updatedAtUtcMs,
              }) => AppearancePreferenceCompanion.insert(
                id: id,
                mode: mode,
                updatedAtUtcMs: updatedAtUtcMs,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<AppearancePreference, AppearancePreferenceData>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    AppearancePreference,
                    AppearancePreferenceData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $AppearancePreferenceProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      AppearancePreference,
      AppearancePreferenceData,
      $AppearancePreferenceFilterComposer,
      $AppearancePreferenceOrderingComposer,
      $AppearancePreferenceAnnotationComposer,
      $AppearancePreferenceCreateCompanionBuilder,
      $AppearancePreferenceUpdateCompanionBuilder,
      (
        AppearancePreferenceData,
        BaseReferences<
          _$AppDatabase,
          AppearancePreference,
          AppearancePreferenceData
        >,
      ),
      AppearancePreferenceData,
      PrefetchHooks Function()
    >;
typedef $InitialRegistryStateCreateCompanionBuilder =
    InitialRegistryStateCompanion Function({
      Value<int> id,
      required String state,
    });
typedef $InitialRegistryStateUpdateCompanionBuilder =
    InitialRegistryStateCompanion Function({
      Value<int> id,
      Value<String> state,
    });

class $InitialRegistryStateFilterComposer
    extends Composer<_$AppDatabase, InitialRegistryState> {
  $InitialRegistryStateFilterComposer({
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

  ColumnFilters<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnFilters(column),
  );
}

class $InitialRegistryStateOrderingComposer
    extends Composer<_$AppDatabase, InitialRegistryState> {
  $InitialRegistryStateOrderingComposer({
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

  ColumnOrderings<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnOrderings(column),
  );
}

class $InitialRegistryStateAnnotationComposer
    extends Composer<_$AppDatabase, InitialRegistryState> {
  $InitialRegistryStateAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => column);
}

class $InitialRegistryStateTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          InitialRegistryState,
          InitialRegistryStateData,
          $InitialRegistryStateFilterComposer,
          $InitialRegistryStateOrderingComposer,
          $InitialRegistryStateAnnotationComposer,
          $InitialRegistryStateCreateCompanionBuilder,
          $InitialRegistryStateUpdateCompanionBuilder,
          (
            InitialRegistryStateData,
            BaseReferences<
              _$AppDatabase,
              InitialRegistryState,
              InitialRegistryStateData
            >,
          ),
          InitialRegistryStateData,
          PrefetchHooks Function()
        > {
  $InitialRegistryStateTableManager(
    _$AppDatabase db,
    InitialRegistryState table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $InitialRegistryStateFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $InitialRegistryStateOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $InitialRegistryStateAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> state = const Value.absent(),
          }) => InitialRegistryStateCompanion(id: id, state: state),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String state,
          }) => InitialRegistryStateCompanion.insert(id: id, state: state),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<InitialRegistryState, InitialRegistryStateData>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    InitialRegistryState,
                    InitialRegistryStateData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $InitialRegistryStateProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      InitialRegistryState,
      InitialRegistryStateData,
      $InitialRegistryStateFilterComposer,
      $InitialRegistryStateOrderingComposer,
      $InitialRegistryStateAnnotationComposer,
      $InitialRegistryStateCreateCompanionBuilder,
      $InitialRegistryStateUpdateCompanionBuilder,
      (
        InitialRegistryStateData,
        BaseReferences<
          _$AppDatabase,
          InitialRegistryState,
          InitialRegistryStateData
        >,
      ),
      InitialRegistryStateData,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $StorageProbeTableManager get storageProbe =>
      $StorageProbeTableManager(_db, _db.storageProbe);
  $AppearancePreferenceTableManager get appearancePreference =>
      $AppearancePreferenceTableManager(_db, _db.appearancePreference);
  $InitialRegistryStateTableManager get initialRegistryState =>
      $InitialRegistryStateTableManager(_db, _db.initialRegistryState);
}
