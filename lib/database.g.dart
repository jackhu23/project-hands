// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $PatientsTable extends Patients
    with TableInfo<$PatientsTable, PatientRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PatientsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
  static const VerificationMeta _plusOnePlayedOnMeta = const VerificationMeta(
    'plusOnePlayedOn',
  );
  @override
  late final GeneratedColumn<String> plusOnePlayedOn = GeneratedColumn<String>(
    'plus_one_played_on',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [id, createdAt, plusOnePlayedOn];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'patients';
  @override
  VerificationContext validateIntegrity(
    Insertable<PatientRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('plus_one_played_on')) {
      context.handle(
        _plusOnePlayedOnMeta,
        plusOnePlayedOn.isAcceptableOrUnknown(
          data['plus_one_played_on']!,
          _plusOnePlayedOnMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PatientRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PatientRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      plusOnePlayedOn: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}plus_one_played_on'],
      ),
    );
  }

  @override
  $PatientsTable createAlias(String alias) {
    return $PatientsTable(attachedDatabase, alias);
  }
}

class PatientRow extends DataClass implements Insertable<PatientRow> {
  final String id;
  final DateTime createdAt;

  /// The local day (yyyy-MM-dd) the Home "+1" last played, so it plays once
  /// per day even across restarts.
  final String? plusOnePlayedOn;
  const PatientRow({
    required this.id,
    required this.createdAt,
    this.plusOnePlayedOn,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['created_at'] = Variable<DateTime>(createdAt);
    if (!nullToAbsent || plusOnePlayedOn != null) {
      map['plus_one_played_on'] = Variable<String>(plusOnePlayedOn);
    }
    return map;
  }

  PatientsCompanion toCompanion(bool nullToAbsent) {
    return PatientsCompanion(
      id: Value(id),
      createdAt: Value(createdAt),
      plusOnePlayedOn: plusOnePlayedOn == null && nullToAbsent
          ? const Value.absent()
          : Value(plusOnePlayedOn),
    );
  }

  factory PatientRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PatientRow(
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      plusOnePlayedOn: serializer.fromJson<String?>(json['plusOnePlayedOn']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'plusOnePlayedOn': serializer.toJson<String?>(plusOnePlayedOn),
    };
  }

  PatientRow copyWith({
    String? id,
    DateTime? createdAt,
    Value<String?> plusOnePlayedOn = const Value.absent(),
  }) => PatientRow(
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    plusOnePlayedOn: plusOnePlayedOn.present
        ? plusOnePlayedOn.value
        : this.plusOnePlayedOn,
  );
  PatientRow copyWithCompanion(PatientsCompanion data) {
    return PatientRow(
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      plusOnePlayedOn: data.plusOnePlayedOn.present
          ? data.plusOnePlayedOn.value
          : this.plusOnePlayedOn,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PatientRow(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('plusOnePlayedOn: $plusOnePlayedOn')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, createdAt, plusOnePlayedOn);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PatientRow &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.plusOnePlayedOn == this.plusOnePlayedOn);
}

class PatientsCompanion extends UpdateCompanion<PatientRow> {
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<String?> plusOnePlayedOn;
  final Value<int> rowid;
  const PatientsCompanion({
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.plusOnePlayedOn = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PatientsCompanion.insert({
    required String id,
    required DateTime createdAt,
    this.plusOnePlayedOn = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       createdAt = Value(createdAt);
  static Insertable<PatientRow> custom({
    Expression<String>? id,
    Expression<DateTime>? createdAt,
    Expression<String>? plusOnePlayedOn,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (createdAt != null) 'created_at': createdAt,
      if (plusOnePlayedOn != null) 'plus_one_played_on': plusOnePlayedOn,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PatientsCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<String?>? plusOnePlayedOn,
    Value<int>? rowid,
  }) {
    return PatientsCompanion(
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      plusOnePlayedOn: plusOnePlayedOn ?? this.plusOnePlayedOn,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (plusOnePlayedOn.present) {
      map['plus_one_played_on'] = Variable<String>(plusOnePlayedOn.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PatientsCompanion(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('plusOnePlayedOn: $plusOnePlayedOn, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SessionsTable extends Sessions
    with TableInfo<$SessionsTable, SessionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SessionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _patientIdMeta = const VerificationMeta(
    'patientId',
  );
  @override
  late final GeneratedColumn<String> patientId = GeneratedColumn<String>(
    'patient_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES patients (id)',
    ),
  );
  static const VerificationMeta _startedAtMeta = const VerificationMeta(
    'startedAt',
  );
  @override
  late final GeneratedColumn<DateTime> startedAt = GeneratedColumn<DateTime>(
    'started_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endedAtMeta = const VerificationMeta(
    'endedAt',
  );
  @override
  late final GeneratedColumn<DateTime> endedAt = GeneratedColumn<DateTime>(
    'ended_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [id, patientId, startedAt, endedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sessions';
  @override
  VerificationContext validateIntegrity(
    Insertable<SessionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('patient_id')) {
      context.handle(
        _patientIdMeta,
        patientId.isAcceptableOrUnknown(data['patient_id']!, _patientIdMeta),
      );
    } else if (isInserting) {
      context.missing(_patientIdMeta);
    }
    if (data.containsKey('started_at')) {
      context.handle(
        _startedAtMeta,
        startedAt.isAcceptableOrUnknown(data['started_at']!, _startedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_startedAtMeta);
    }
    if (data.containsKey('ended_at')) {
      context.handle(
        _endedAtMeta,
        endedAt.isAcceptableOrUnknown(data['ended_at']!, _endedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SessionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SessionRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      patientId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}patient_id'],
      )!,
      startedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}started_at'],
      )!,
      endedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}ended_at'],
      ),
    );
  }

  @override
  $SessionsTable createAlias(String alias) {
    return $SessionsTable(attachedDatabase, alias);
  }
}

class SessionRow extends DataClass implements Insertable<SessionRow> {
  final String id;
  final String patientId;
  final DateTime startedAt;
  final DateTime? endedAt;
  const SessionRow({
    required this.id,
    required this.patientId,
    required this.startedAt,
    this.endedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['patient_id'] = Variable<String>(patientId);
    map['started_at'] = Variable<DateTime>(startedAt);
    if (!nullToAbsent || endedAt != null) {
      map['ended_at'] = Variable<DateTime>(endedAt);
    }
    return map;
  }

  SessionsCompanion toCompanion(bool nullToAbsent) {
    return SessionsCompanion(
      id: Value(id),
      patientId: Value(patientId),
      startedAt: Value(startedAt),
      endedAt: endedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(endedAt),
    );
  }

  factory SessionRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SessionRow(
      id: serializer.fromJson<String>(json['id']),
      patientId: serializer.fromJson<String>(json['patientId']),
      startedAt: serializer.fromJson<DateTime>(json['startedAt']),
      endedAt: serializer.fromJson<DateTime?>(json['endedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'patientId': serializer.toJson<String>(patientId),
      'startedAt': serializer.toJson<DateTime>(startedAt),
      'endedAt': serializer.toJson<DateTime?>(endedAt),
    };
  }

  SessionRow copyWith({
    String? id,
    String? patientId,
    DateTime? startedAt,
    Value<DateTime?> endedAt = const Value.absent(),
  }) => SessionRow(
    id: id ?? this.id,
    patientId: patientId ?? this.patientId,
    startedAt: startedAt ?? this.startedAt,
    endedAt: endedAt.present ? endedAt.value : this.endedAt,
  );
  SessionRow copyWithCompanion(SessionsCompanion data) {
    return SessionRow(
      id: data.id.present ? data.id.value : this.id,
      patientId: data.patientId.present ? data.patientId.value : this.patientId,
      startedAt: data.startedAt.present ? data.startedAt.value : this.startedAt,
      endedAt: data.endedAt.present ? data.endedAt.value : this.endedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SessionRow(')
          ..write('id: $id, ')
          ..write('patientId: $patientId, ')
          ..write('startedAt: $startedAt, ')
          ..write('endedAt: $endedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, patientId, startedAt, endedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SessionRow &&
          other.id == this.id &&
          other.patientId == this.patientId &&
          other.startedAt == this.startedAt &&
          other.endedAt == this.endedAt);
}

class SessionsCompanion extends UpdateCompanion<SessionRow> {
  final Value<String> id;
  final Value<String> patientId;
  final Value<DateTime> startedAt;
  final Value<DateTime?> endedAt;
  final Value<int> rowid;
  const SessionsCompanion({
    this.id = const Value.absent(),
    this.patientId = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.endedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SessionsCompanion.insert({
    required String id,
    required String patientId,
    required DateTime startedAt,
    this.endedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       patientId = Value(patientId),
       startedAt = Value(startedAt);
  static Insertable<SessionRow> custom({
    Expression<String>? id,
    Expression<String>? patientId,
    Expression<DateTime>? startedAt,
    Expression<DateTime>? endedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (patientId != null) 'patient_id': patientId,
      if (startedAt != null) 'started_at': startedAt,
      if (endedAt != null) 'ended_at': endedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SessionsCompanion copyWith({
    Value<String>? id,
    Value<String>? patientId,
    Value<DateTime>? startedAt,
    Value<DateTime?>? endedAt,
    Value<int>? rowid,
  }) {
    return SessionsCompanion(
      id: id ?? this.id,
      patientId: patientId ?? this.patientId,
      startedAt: startedAt ?? this.startedAt,
      endedAt: endedAt ?? this.endedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (patientId.present) {
      map['patient_id'] = Variable<String>(patientId.value);
    }
    if (startedAt.present) {
      map['started_at'] = Variable<DateTime>(startedAt.value);
    }
    if (endedAt.present) {
      map['ended_at'] = Variable<DateTime>(endedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SessionsCompanion(')
          ..write('id: $id, ')
          ..write('patientId: $patientId, ')
          ..write('startedAt: $startedAt, ')
          ..write('endedAt: $endedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ExerciseRunsTable extends ExerciseRuns
    with TableInfo<$ExerciseRunsTable, ExerciseRunRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ExerciseRunsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sessionIdMeta = const VerificationMeta(
    'sessionId',
  );
  @override
  late final GeneratedColumn<String> sessionId = GeneratedColumn<String>(
    'session_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES sessions (id)',
    ),
  );
  static const VerificationMeta _exerciseMeta = const VerificationMeta(
    'exercise',
  );
  @override
  late final GeneratedColumn<String> exercise = GeneratedColumn<String>(
    'exercise',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _difficultyLevelMeta = const VerificationMeta(
    'difficultyLevel',
  );
  @override
  late final GeneratedColumn<int> difficultyLevel = GeneratedColumn<int>(
    'difficulty_level',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _balloonCountMeta = const VerificationMeta(
    'balloonCount',
  );
  @override
  late final GeneratedColumn<int> balloonCount = GeneratedColumn<int>(
    'balloon_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _areaWidthMeta = const VerificationMeta(
    'areaWidth',
  );
  @override
  late final GeneratedColumn<double> areaWidth = GeneratedColumn<double>(
    'area_width',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _areaHeightMeta = const VerificationMeta(
    'areaHeight',
  );
  @override
  late final GeneratedColumn<double> areaHeight = GeneratedColumn<double>(
    'area_height',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _startedAtMeta = const VerificationMeta(
    'startedAt',
  );
  @override
  late final GeneratedColumn<DateTime> startedAt = GeneratedColumn<DateTime>(
    'started_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endedAtMeta = const VerificationMeta(
    'endedAt',
  );
  @override
  late final GeneratedColumn<DateTime> endedAt = GeneratedColumn<DateTime>(
    'ended_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<RunOutcome?, String> outcome =
      GeneratedColumn<String>(
        'outcome',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<RunOutcome?>($ExerciseRunsTable.$converteroutcomen);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    sessionId,
    exercise,
    difficultyLevel,
    balloonCount,
    areaWidth,
    areaHeight,
    startedAt,
    endedAt,
    outcome,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'exercise_runs';
  @override
  VerificationContext validateIntegrity(
    Insertable<ExerciseRunRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('session_id')) {
      context.handle(
        _sessionIdMeta,
        sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sessionIdMeta);
    }
    if (data.containsKey('exercise')) {
      context.handle(
        _exerciseMeta,
        exercise.isAcceptableOrUnknown(data['exercise']!, _exerciseMeta),
      );
    } else if (isInserting) {
      context.missing(_exerciseMeta);
    }
    if (data.containsKey('difficulty_level')) {
      context.handle(
        _difficultyLevelMeta,
        difficultyLevel.isAcceptableOrUnknown(
          data['difficulty_level']!,
          _difficultyLevelMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_difficultyLevelMeta);
    }
    if (data.containsKey('balloon_count')) {
      context.handle(
        _balloonCountMeta,
        balloonCount.isAcceptableOrUnknown(
          data['balloon_count']!,
          _balloonCountMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_balloonCountMeta);
    }
    if (data.containsKey('area_width')) {
      context.handle(
        _areaWidthMeta,
        areaWidth.isAcceptableOrUnknown(data['area_width']!, _areaWidthMeta),
      );
    } else if (isInserting) {
      context.missing(_areaWidthMeta);
    }
    if (data.containsKey('area_height')) {
      context.handle(
        _areaHeightMeta,
        areaHeight.isAcceptableOrUnknown(data['area_height']!, _areaHeightMeta),
      );
    } else if (isInserting) {
      context.missing(_areaHeightMeta);
    }
    if (data.containsKey('started_at')) {
      context.handle(
        _startedAtMeta,
        startedAt.isAcceptableOrUnknown(data['started_at']!, _startedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_startedAtMeta);
    }
    if (data.containsKey('ended_at')) {
      context.handle(
        _endedAtMeta,
        endedAt.isAcceptableOrUnknown(data['ended_at']!, _endedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ExerciseRunRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ExerciseRunRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      sessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_id'],
      )!,
      exercise: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}exercise'],
      )!,
      difficultyLevel: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}difficulty_level'],
      )!,
      balloonCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}balloon_count'],
      )!,
      areaWidth: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}area_width'],
      )!,
      areaHeight: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}area_height'],
      )!,
      startedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}started_at'],
      )!,
      endedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}ended_at'],
      ),
      outcome: $ExerciseRunsTable.$converteroutcomen.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}outcome'],
        ),
      ),
    );
  }

  @override
  $ExerciseRunsTable createAlias(String alias) {
    return $ExerciseRunsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<RunOutcome, String, String> $converteroutcome =
      const EnumNameConverter<RunOutcome>(RunOutcome.values);
  static JsonTypeConverter2<RunOutcome?, String?, String?> $converteroutcomen =
      JsonTypeConverter2.asNullable($converteroutcome);
}

class ExerciseRunRow extends DataClass implements Insertable<ExerciseRunRow> {
  final String id;
  final String sessionId;
  final String exercise;
  final int difficultyLevel;
  final int balloonCount;

  /// The play area in logical pixels; Trial positions are relative to its
  /// top-left.
  final double areaWidth;
  final double areaHeight;
  final DateTime startedAt;
  final DateTime? endedAt;

  /// Null while the run is running or paused.
  final RunOutcome? outcome;
  const ExerciseRunRow({
    required this.id,
    required this.sessionId,
    required this.exercise,
    required this.difficultyLevel,
    required this.balloonCount,
    required this.areaWidth,
    required this.areaHeight,
    required this.startedAt,
    this.endedAt,
    this.outcome,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['session_id'] = Variable<String>(sessionId);
    map['exercise'] = Variable<String>(exercise);
    map['difficulty_level'] = Variable<int>(difficultyLevel);
    map['balloon_count'] = Variable<int>(balloonCount);
    map['area_width'] = Variable<double>(areaWidth);
    map['area_height'] = Variable<double>(areaHeight);
    map['started_at'] = Variable<DateTime>(startedAt);
    if (!nullToAbsent || endedAt != null) {
      map['ended_at'] = Variable<DateTime>(endedAt);
    }
    if (!nullToAbsent || outcome != null) {
      map['outcome'] = Variable<String>(
        $ExerciseRunsTable.$converteroutcomen.toSql(outcome),
      );
    }
    return map;
  }

  ExerciseRunsCompanion toCompanion(bool nullToAbsent) {
    return ExerciseRunsCompanion(
      id: Value(id),
      sessionId: Value(sessionId),
      exercise: Value(exercise),
      difficultyLevel: Value(difficultyLevel),
      balloonCount: Value(balloonCount),
      areaWidth: Value(areaWidth),
      areaHeight: Value(areaHeight),
      startedAt: Value(startedAt),
      endedAt: endedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(endedAt),
      outcome: outcome == null && nullToAbsent
          ? const Value.absent()
          : Value(outcome),
    );
  }

  factory ExerciseRunRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ExerciseRunRow(
      id: serializer.fromJson<String>(json['id']),
      sessionId: serializer.fromJson<String>(json['sessionId']),
      exercise: serializer.fromJson<String>(json['exercise']),
      difficultyLevel: serializer.fromJson<int>(json['difficultyLevel']),
      balloonCount: serializer.fromJson<int>(json['balloonCount']),
      areaWidth: serializer.fromJson<double>(json['areaWidth']),
      areaHeight: serializer.fromJson<double>(json['areaHeight']),
      startedAt: serializer.fromJson<DateTime>(json['startedAt']),
      endedAt: serializer.fromJson<DateTime?>(json['endedAt']),
      outcome: $ExerciseRunsTable.$converteroutcomen.fromJson(
        serializer.fromJson<String?>(json['outcome']),
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'sessionId': serializer.toJson<String>(sessionId),
      'exercise': serializer.toJson<String>(exercise),
      'difficultyLevel': serializer.toJson<int>(difficultyLevel),
      'balloonCount': serializer.toJson<int>(balloonCount),
      'areaWidth': serializer.toJson<double>(areaWidth),
      'areaHeight': serializer.toJson<double>(areaHeight),
      'startedAt': serializer.toJson<DateTime>(startedAt),
      'endedAt': serializer.toJson<DateTime?>(endedAt),
      'outcome': serializer.toJson<String?>(
        $ExerciseRunsTable.$converteroutcomen.toJson(outcome),
      ),
    };
  }

  ExerciseRunRow copyWith({
    String? id,
    String? sessionId,
    String? exercise,
    int? difficultyLevel,
    int? balloonCount,
    double? areaWidth,
    double? areaHeight,
    DateTime? startedAt,
    Value<DateTime?> endedAt = const Value.absent(),
    Value<RunOutcome?> outcome = const Value.absent(),
  }) => ExerciseRunRow(
    id: id ?? this.id,
    sessionId: sessionId ?? this.sessionId,
    exercise: exercise ?? this.exercise,
    difficultyLevel: difficultyLevel ?? this.difficultyLevel,
    balloonCount: balloonCount ?? this.balloonCount,
    areaWidth: areaWidth ?? this.areaWidth,
    areaHeight: areaHeight ?? this.areaHeight,
    startedAt: startedAt ?? this.startedAt,
    endedAt: endedAt.present ? endedAt.value : this.endedAt,
    outcome: outcome.present ? outcome.value : this.outcome,
  );
  ExerciseRunRow copyWithCompanion(ExerciseRunsCompanion data) {
    return ExerciseRunRow(
      id: data.id.present ? data.id.value : this.id,
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      exercise: data.exercise.present ? data.exercise.value : this.exercise,
      difficultyLevel: data.difficultyLevel.present
          ? data.difficultyLevel.value
          : this.difficultyLevel,
      balloonCount: data.balloonCount.present
          ? data.balloonCount.value
          : this.balloonCount,
      areaWidth: data.areaWidth.present ? data.areaWidth.value : this.areaWidth,
      areaHeight: data.areaHeight.present
          ? data.areaHeight.value
          : this.areaHeight,
      startedAt: data.startedAt.present ? data.startedAt.value : this.startedAt,
      endedAt: data.endedAt.present ? data.endedAt.value : this.endedAt,
      outcome: data.outcome.present ? data.outcome.value : this.outcome,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ExerciseRunRow(')
          ..write('id: $id, ')
          ..write('sessionId: $sessionId, ')
          ..write('exercise: $exercise, ')
          ..write('difficultyLevel: $difficultyLevel, ')
          ..write('balloonCount: $balloonCount, ')
          ..write('areaWidth: $areaWidth, ')
          ..write('areaHeight: $areaHeight, ')
          ..write('startedAt: $startedAt, ')
          ..write('endedAt: $endedAt, ')
          ..write('outcome: $outcome')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    sessionId,
    exercise,
    difficultyLevel,
    balloonCount,
    areaWidth,
    areaHeight,
    startedAt,
    endedAt,
    outcome,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ExerciseRunRow &&
          other.id == this.id &&
          other.sessionId == this.sessionId &&
          other.exercise == this.exercise &&
          other.difficultyLevel == this.difficultyLevel &&
          other.balloonCount == this.balloonCount &&
          other.areaWidth == this.areaWidth &&
          other.areaHeight == this.areaHeight &&
          other.startedAt == this.startedAt &&
          other.endedAt == this.endedAt &&
          other.outcome == this.outcome);
}

class ExerciseRunsCompanion extends UpdateCompanion<ExerciseRunRow> {
  final Value<String> id;
  final Value<String> sessionId;
  final Value<String> exercise;
  final Value<int> difficultyLevel;
  final Value<int> balloonCount;
  final Value<double> areaWidth;
  final Value<double> areaHeight;
  final Value<DateTime> startedAt;
  final Value<DateTime?> endedAt;
  final Value<RunOutcome?> outcome;
  final Value<int> rowid;
  const ExerciseRunsCompanion({
    this.id = const Value.absent(),
    this.sessionId = const Value.absent(),
    this.exercise = const Value.absent(),
    this.difficultyLevel = const Value.absent(),
    this.balloonCount = const Value.absent(),
    this.areaWidth = const Value.absent(),
    this.areaHeight = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.endedAt = const Value.absent(),
    this.outcome = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ExerciseRunsCompanion.insert({
    required String id,
    required String sessionId,
    required String exercise,
    required int difficultyLevel,
    required int balloonCount,
    required double areaWidth,
    required double areaHeight,
    required DateTime startedAt,
    this.endedAt = const Value.absent(),
    this.outcome = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       sessionId = Value(sessionId),
       exercise = Value(exercise),
       difficultyLevel = Value(difficultyLevel),
       balloonCount = Value(balloonCount),
       areaWidth = Value(areaWidth),
       areaHeight = Value(areaHeight),
       startedAt = Value(startedAt);
  static Insertable<ExerciseRunRow> custom({
    Expression<String>? id,
    Expression<String>? sessionId,
    Expression<String>? exercise,
    Expression<int>? difficultyLevel,
    Expression<int>? balloonCount,
    Expression<double>? areaWidth,
    Expression<double>? areaHeight,
    Expression<DateTime>? startedAt,
    Expression<DateTime>? endedAt,
    Expression<String>? outcome,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sessionId != null) 'session_id': sessionId,
      if (exercise != null) 'exercise': exercise,
      if (difficultyLevel != null) 'difficulty_level': difficultyLevel,
      if (balloonCount != null) 'balloon_count': balloonCount,
      if (areaWidth != null) 'area_width': areaWidth,
      if (areaHeight != null) 'area_height': areaHeight,
      if (startedAt != null) 'started_at': startedAt,
      if (endedAt != null) 'ended_at': endedAt,
      if (outcome != null) 'outcome': outcome,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ExerciseRunsCompanion copyWith({
    Value<String>? id,
    Value<String>? sessionId,
    Value<String>? exercise,
    Value<int>? difficultyLevel,
    Value<int>? balloonCount,
    Value<double>? areaWidth,
    Value<double>? areaHeight,
    Value<DateTime>? startedAt,
    Value<DateTime?>? endedAt,
    Value<RunOutcome?>? outcome,
    Value<int>? rowid,
  }) {
    return ExerciseRunsCompanion(
      id: id ?? this.id,
      sessionId: sessionId ?? this.sessionId,
      exercise: exercise ?? this.exercise,
      difficultyLevel: difficultyLevel ?? this.difficultyLevel,
      balloonCount: balloonCount ?? this.balloonCount,
      areaWidth: areaWidth ?? this.areaWidth,
      areaHeight: areaHeight ?? this.areaHeight,
      startedAt: startedAt ?? this.startedAt,
      endedAt: endedAt ?? this.endedAt,
      outcome: outcome ?? this.outcome,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (sessionId.present) {
      map['session_id'] = Variable<String>(sessionId.value);
    }
    if (exercise.present) {
      map['exercise'] = Variable<String>(exercise.value);
    }
    if (difficultyLevel.present) {
      map['difficulty_level'] = Variable<int>(difficultyLevel.value);
    }
    if (balloonCount.present) {
      map['balloon_count'] = Variable<int>(balloonCount.value);
    }
    if (areaWidth.present) {
      map['area_width'] = Variable<double>(areaWidth.value);
    }
    if (areaHeight.present) {
      map['area_height'] = Variable<double>(areaHeight.value);
    }
    if (startedAt.present) {
      map['started_at'] = Variable<DateTime>(startedAt.value);
    }
    if (endedAt.present) {
      map['ended_at'] = Variable<DateTime>(endedAt.value);
    }
    if (outcome.present) {
      map['outcome'] = Variable<String>(
        $ExerciseRunsTable.$converteroutcomen.toSql(outcome.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ExerciseRunsCompanion(')
          ..write('id: $id, ')
          ..write('sessionId: $sessionId, ')
          ..write('exercise: $exercise, ')
          ..write('difficultyLevel: $difficultyLevel, ')
          ..write('balloonCount: $balloonCount, ')
          ..write('areaWidth: $areaWidth, ')
          ..write('areaHeight: $areaHeight, ')
          ..write('startedAt: $startedAt, ')
          ..write('endedAt: $endedAt, ')
          ..write('outcome: $outcome, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TrialsTable extends Trials with TableInfo<$TrialsTable, TrialRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TrialsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _exerciseRunIdMeta = const VerificationMeta(
    'exerciseRunId',
  );
  @override
  late final GeneratedColumn<String> exerciseRunId = GeneratedColumn<String>(
    'exercise_run_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES exercise_runs (id)',
    ),
  );
  static const VerificationMeta _numberMeta = const VerificationMeta('number');
  @override
  late final GeneratedColumn<int> number = GeneratedColumn<int>(
    'number',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _centerXMeta = const VerificationMeta(
    'centerX',
  );
  @override
  late final GeneratedColumn<double> centerX = GeneratedColumn<double>(
    'center_x',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _centerYMeta = const VerificationMeta(
    'centerY',
  );
  @override
  late final GeneratedColumn<double> centerY = GeneratedColumn<double>(
    'center_y',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bodyWidthMeta = const VerificationMeta(
    'bodyWidth',
  );
  @override
  late final GeneratedColumn<double> bodyWidth = GeneratedColumn<double>(
    'body_width',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bodyHeightMeta = const VerificationMeta(
    'bodyHeight',
  );
  @override
  late final GeneratedColumn<double> bodyHeight = GeneratedColumn<double>(
    'body_height',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _zoneMeta = const VerificationMeta('zone');
  @override
  late final GeneratedColumn<int> zone = GeneratedColumn<int>(
    'zone',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _presentedAtMeta = const VerificationMeta(
    'presentedAt',
  );
  @override
  late final GeneratedColumn<DateTime> presentedAt = GeneratedColumn<DateTime>(
    'presented_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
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
  @override
  late final GeneratedColumnWithTypeConverter<TrialStatus, String> status =
      GeneratedColumn<String>(
        'status',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<TrialStatus>($TrialsTable.$converterstatus);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    exerciseRunId,
    number,
    centerX,
    centerY,
    bodyWidth,
    bodyHeight,
    zone,
    presentedAt,
    completedAt,
    status,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'trials';
  @override
  VerificationContext validateIntegrity(
    Insertable<TrialRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('exercise_run_id')) {
      context.handle(
        _exerciseRunIdMeta,
        exerciseRunId.isAcceptableOrUnknown(
          data['exercise_run_id']!,
          _exerciseRunIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_exerciseRunIdMeta);
    }
    if (data.containsKey('number')) {
      context.handle(
        _numberMeta,
        number.isAcceptableOrUnknown(data['number']!, _numberMeta),
      );
    } else if (isInserting) {
      context.missing(_numberMeta);
    }
    if (data.containsKey('center_x')) {
      context.handle(
        _centerXMeta,
        centerX.isAcceptableOrUnknown(data['center_x']!, _centerXMeta),
      );
    } else if (isInserting) {
      context.missing(_centerXMeta);
    }
    if (data.containsKey('center_y')) {
      context.handle(
        _centerYMeta,
        centerY.isAcceptableOrUnknown(data['center_y']!, _centerYMeta),
      );
    } else if (isInserting) {
      context.missing(_centerYMeta);
    }
    if (data.containsKey('body_width')) {
      context.handle(
        _bodyWidthMeta,
        bodyWidth.isAcceptableOrUnknown(data['body_width']!, _bodyWidthMeta),
      );
    } else if (isInserting) {
      context.missing(_bodyWidthMeta);
    }
    if (data.containsKey('body_height')) {
      context.handle(
        _bodyHeightMeta,
        bodyHeight.isAcceptableOrUnknown(data['body_height']!, _bodyHeightMeta),
      );
    } else if (isInserting) {
      context.missing(_bodyHeightMeta);
    }
    if (data.containsKey('zone')) {
      context.handle(
        _zoneMeta,
        zone.isAcceptableOrUnknown(data['zone']!, _zoneMeta),
      );
    } else if (isInserting) {
      context.missing(_zoneMeta);
    }
    if (data.containsKey('presented_at')) {
      context.handle(
        _presentedAtMeta,
        presentedAt.isAcceptableOrUnknown(
          data['presented_at']!,
          _presentedAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_presentedAtMeta);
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
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TrialRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TrialRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      exerciseRunId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}exercise_run_id'],
      )!,
      number: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}number'],
      )!,
      centerX: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}center_x'],
      )!,
      centerY: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}center_y'],
      )!,
      bodyWidth: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}body_width'],
      )!,
      bodyHeight: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}body_height'],
      )!,
      zone: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}zone'],
      )!,
      presentedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}presented_at'],
      )!,
      completedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}completed_at'],
      ),
      status: $TrialsTable.$converterstatus.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}status'],
        )!,
      ),
    );
  }

  @override
  $TrialsTable createAlias(String alias) {
    return $TrialsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<TrialStatus, String, String> $converterstatus =
      const EnumNameConverter<TrialStatus>(TrialStatus.values);
}

class TrialRow extends DataClass implements Insertable<TrialRow> {
  final String id;
  final String exerciseRunId;
  final int number;
  final double centerX;
  final double centerY;
  final double bodyWidth;
  final double bodyHeight;
  final int zone;
  final DateTime presentedAt;
  final DateTime? completedAt;
  final TrialStatus status;
  const TrialRow({
    required this.id,
    required this.exerciseRunId,
    required this.number,
    required this.centerX,
    required this.centerY,
    required this.bodyWidth,
    required this.bodyHeight,
    required this.zone,
    required this.presentedAt,
    this.completedAt,
    required this.status,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['exercise_run_id'] = Variable<String>(exerciseRunId);
    map['number'] = Variable<int>(number);
    map['center_x'] = Variable<double>(centerX);
    map['center_y'] = Variable<double>(centerY);
    map['body_width'] = Variable<double>(bodyWidth);
    map['body_height'] = Variable<double>(bodyHeight);
    map['zone'] = Variable<int>(zone);
    map['presented_at'] = Variable<DateTime>(presentedAt);
    if (!nullToAbsent || completedAt != null) {
      map['completed_at'] = Variable<DateTime>(completedAt);
    }
    {
      map['status'] = Variable<String>(
        $TrialsTable.$converterstatus.toSql(status),
      );
    }
    return map;
  }

  TrialsCompanion toCompanion(bool nullToAbsent) {
    return TrialsCompanion(
      id: Value(id),
      exerciseRunId: Value(exerciseRunId),
      number: Value(number),
      centerX: Value(centerX),
      centerY: Value(centerY),
      bodyWidth: Value(bodyWidth),
      bodyHeight: Value(bodyHeight),
      zone: Value(zone),
      presentedAt: Value(presentedAt),
      completedAt: completedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(completedAt),
      status: Value(status),
    );
  }

  factory TrialRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TrialRow(
      id: serializer.fromJson<String>(json['id']),
      exerciseRunId: serializer.fromJson<String>(json['exerciseRunId']),
      number: serializer.fromJson<int>(json['number']),
      centerX: serializer.fromJson<double>(json['centerX']),
      centerY: serializer.fromJson<double>(json['centerY']),
      bodyWidth: serializer.fromJson<double>(json['bodyWidth']),
      bodyHeight: serializer.fromJson<double>(json['bodyHeight']),
      zone: serializer.fromJson<int>(json['zone']),
      presentedAt: serializer.fromJson<DateTime>(json['presentedAt']),
      completedAt: serializer.fromJson<DateTime?>(json['completedAt']),
      status: $TrialsTable.$converterstatus.fromJson(
        serializer.fromJson<String>(json['status']),
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'exerciseRunId': serializer.toJson<String>(exerciseRunId),
      'number': serializer.toJson<int>(number),
      'centerX': serializer.toJson<double>(centerX),
      'centerY': serializer.toJson<double>(centerY),
      'bodyWidth': serializer.toJson<double>(bodyWidth),
      'bodyHeight': serializer.toJson<double>(bodyHeight),
      'zone': serializer.toJson<int>(zone),
      'presentedAt': serializer.toJson<DateTime>(presentedAt),
      'completedAt': serializer.toJson<DateTime?>(completedAt),
      'status': serializer.toJson<String>(
        $TrialsTable.$converterstatus.toJson(status),
      ),
    };
  }

  TrialRow copyWith({
    String? id,
    String? exerciseRunId,
    int? number,
    double? centerX,
    double? centerY,
    double? bodyWidth,
    double? bodyHeight,
    int? zone,
    DateTime? presentedAt,
    Value<DateTime?> completedAt = const Value.absent(),
    TrialStatus? status,
  }) => TrialRow(
    id: id ?? this.id,
    exerciseRunId: exerciseRunId ?? this.exerciseRunId,
    number: number ?? this.number,
    centerX: centerX ?? this.centerX,
    centerY: centerY ?? this.centerY,
    bodyWidth: bodyWidth ?? this.bodyWidth,
    bodyHeight: bodyHeight ?? this.bodyHeight,
    zone: zone ?? this.zone,
    presentedAt: presentedAt ?? this.presentedAt,
    completedAt: completedAt.present ? completedAt.value : this.completedAt,
    status: status ?? this.status,
  );
  TrialRow copyWithCompanion(TrialsCompanion data) {
    return TrialRow(
      id: data.id.present ? data.id.value : this.id,
      exerciseRunId: data.exerciseRunId.present
          ? data.exerciseRunId.value
          : this.exerciseRunId,
      number: data.number.present ? data.number.value : this.number,
      centerX: data.centerX.present ? data.centerX.value : this.centerX,
      centerY: data.centerY.present ? data.centerY.value : this.centerY,
      bodyWidth: data.bodyWidth.present ? data.bodyWidth.value : this.bodyWidth,
      bodyHeight: data.bodyHeight.present
          ? data.bodyHeight.value
          : this.bodyHeight,
      zone: data.zone.present ? data.zone.value : this.zone,
      presentedAt: data.presentedAt.present
          ? data.presentedAt.value
          : this.presentedAt,
      completedAt: data.completedAt.present
          ? data.completedAt.value
          : this.completedAt,
      status: data.status.present ? data.status.value : this.status,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TrialRow(')
          ..write('id: $id, ')
          ..write('exerciseRunId: $exerciseRunId, ')
          ..write('number: $number, ')
          ..write('centerX: $centerX, ')
          ..write('centerY: $centerY, ')
          ..write('bodyWidth: $bodyWidth, ')
          ..write('bodyHeight: $bodyHeight, ')
          ..write('zone: $zone, ')
          ..write('presentedAt: $presentedAt, ')
          ..write('completedAt: $completedAt, ')
          ..write('status: $status')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    exerciseRunId,
    number,
    centerX,
    centerY,
    bodyWidth,
    bodyHeight,
    zone,
    presentedAt,
    completedAt,
    status,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TrialRow &&
          other.id == this.id &&
          other.exerciseRunId == this.exerciseRunId &&
          other.number == this.number &&
          other.centerX == this.centerX &&
          other.centerY == this.centerY &&
          other.bodyWidth == this.bodyWidth &&
          other.bodyHeight == this.bodyHeight &&
          other.zone == this.zone &&
          other.presentedAt == this.presentedAt &&
          other.completedAt == this.completedAt &&
          other.status == this.status);
}

class TrialsCompanion extends UpdateCompanion<TrialRow> {
  final Value<String> id;
  final Value<String> exerciseRunId;
  final Value<int> number;
  final Value<double> centerX;
  final Value<double> centerY;
  final Value<double> bodyWidth;
  final Value<double> bodyHeight;
  final Value<int> zone;
  final Value<DateTime> presentedAt;
  final Value<DateTime?> completedAt;
  final Value<TrialStatus> status;
  final Value<int> rowid;
  const TrialsCompanion({
    this.id = const Value.absent(),
    this.exerciseRunId = const Value.absent(),
    this.number = const Value.absent(),
    this.centerX = const Value.absent(),
    this.centerY = const Value.absent(),
    this.bodyWidth = const Value.absent(),
    this.bodyHeight = const Value.absent(),
    this.zone = const Value.absent(),
    this.presentedAt = const Value.absent(),
    this.completedAt = const Value.absent(),
    this.status = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TrialsCompanion.insert({
    required String id,
    required String exerciseRunId,
    required int number,
    required double centerX,
    required double centerY,
    required double bodyWidth,
    required double bodyHeight,
    required int zone,
    required DateTime presentedAt,
    this.completedAt = const Value.absent(),
    required TrialStatus status,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       exerciseRunId = Value(exerciseRunId),
       number = Value(number),
       centerX = Value(centerX),
       centerY = Value(centerY),
       bodyWidth = Value(bodyWidth),
       bodyHeight = Value(bodyHeight),
       zone = Value(zone),
       presentedAt = Value(presentedAt),
       status = Value(status);
  static Insertable<TrialRow> custom({
    Expression<String>? id,
    Expression<String>? exerciseRunId,
    Expression<int>? number,
    Expression<double>? centerX,
    Expression<double>? centerY,
    Expression<double>? bodyWidth,
    Expression<double>? bodyHeight,
    Expression<int>? zone,
    Expression<DateTime>? presentedAt,
    Expression<DateTime>? completedAt,
    Expression<String>? status,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (exerciseRunId != null) 'exercise_run_id': exerciseRunId,
      if (number != null) 'number': number,
      if (centerX != null) 'center_x': centerX,
      if (centerY != null) 'center_y': centerY,
      if (bodyWidth != null) 'body_width': bodyWidth,
      if (bodyHeight != null) 'body_height': bodyHeight,
      if (zone != null) 'zone': zone,
      if (presentedAt != null) 'presented_at': presentedAt,
      if (completedAt != null) 'completed_at': completedAt,
      if (status != null) 'status': status,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TrialsCompanion copyWith({
    Value<String>? id,
    Value<String>? exerciseRunId,
    Value<int>? number,
    Value<double>? centerX,
    Value<double>? centerY,
    Value<double>? bodyWidth,
    Value<double>? bodyHeight,
    Value<int>? zone,
    Value<DateTime>? presentedAt,
    Value<DateTime?>? completedAt,
    Value<TrialStatus>? status,
    Value<int>? rowid,
  }) {
    return TrialsCompanion(
      id: id ?? this.id,
      exerciseRunId: exerciseRunId ?? this.exerciseRunId,
      number: number ?? this.number,
      centerX: centerX ?? this.centerX,
      centerY: centerY ?? this.centerY,
      bodyWidth: bodyWidth ?? this.bodyWidth,
      bodyHeight: bodyHeight ?? this.bodyHeight,
      zone: zone ?? this.zone,
      presentedAt: presentedAt ?? this.presentedAt,
      completedAt: completedAt ?? this.completedAt,
      status: status ?? this.status,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (exerciseRunId.present) {
      map['exercise_run_id'] = Variable<String>(exerciseRunId.value);
    }
    if (number.present) {
      map['number'] = Variable<int>(number.value);
    }
    if (centerX.present) {
      map['center_x'] = Variable<double>(centerX.value);
    }
    if (centerY.present) {
      map['center_y'] = Variable<double>(centerY.value);
    }
    if (bodyWidth.present) {
      map['body_width'] = Variable<double>(bodyWidth.value);
    }
    if (bodyHeight.present) {
      map['body_height'] = Variable<double>(bodyHeight.value);
    }
    if (zone.present) {
      map['zone'] = Variable<int>(zone.value);
    }
    if (presentedAt.present) {
      map['presented_at'] = Variable<DateTime>(presentedAt.value);
    }
    if (completedAt.present) {
      map['completed_at'] = Variable<DateTime>(completedAt.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(
        $TrialsTable.$converterstatus.toSql(status.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TrialsCompanion(')
          ..write('id: $id, ')
          ..write('exerciseRunId: $exerciseRunId, ')
          ..write('number: $number, ')
          ..write('centerX: $centerX, ')
          ..write('centerY: $centerY, ')
          ..write('bodyWidth: $bodyWidth, ')
          ..write('bodyHeight: $bodyHeight, ')
          ..write('zone: $zone, ')
          ..write('presentedAt: $presentedAt, ')
          ..write('completedAt: $completedAt, ')
          ..write('status: $status, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PausesTable extends Pauses with TableInfo<$PausesTable, PauseRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PausesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _exerciseRunIdMeta = const VerificationMeta(
    'exerciseRunId',
  );
  @override
  late final GeneratedColumn<String> exerciseRunId = GeneratedColumn<String>(
    'exercise_run_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES exercise_runs (id)',
    ),
  );
  static const VerificationMeta _numberMeta = const VerificationMeta('number');
  @override
  late final GeneratedColumn<int> number = GeneratedColumn<int>(
    'number',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pausedAtMeta = const VerificationMeta(
    'pausedAt',
  );
  @override
  late final GeneratedColumn<DateTime> pausedAt = GeneratedColumn<DateTime>(
    'paused_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _resumedAtMeta = const VerificationMeta(
    'resumedAt',
  );
  @override
  late final GeneratedColumn<DateTime> resumedAt = GeneratedColumn<DateTime>(
    'resumed_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    exerciseRunId,
    number,
    pausedAt,
    resumedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'pauses';
  @override
  VerificationContext validateIntegrity(
    Insertable<PauseRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('exercise_run_id')) {
      context.handle(
        _exerciseRunIdMeta,
        exerciseRunId.isAcceptableOrUnknown(
          data['exercise_run_id']!,
          _exerciseRunIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_exerciseRunIdMeta);
    }
    if (data.containsKey('number')) {
      context.handle(
        _numberMeta,
        number.isAcceptableOrUnknown(data['number']!, _numberMeta),
      );
    } else if (isInserting) {
      context.missing(_numberMeta);
    }
    if (data.containsKey('paused_at')) {
      context.handle(
        _pausedAtMeta,
        pausedAt.isAcceptableOrUnknown(data['paused_at']!, _pausedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_pausedAtMeta);
    }
    if (data.containsKey('resumed_at')) {
      context.handle(
        _resumedAtMeta,
        resumedAt.isAcceptableOrUnknown(data['resumed_at']!, _resumedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {exerciseRunId, number};
  @override
  PauseRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PauseRow(
      exerciseRunId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}exercise_run_id'],
      )!,
      number: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}number'],
      )!,
      pausedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}paused_at'],
      )!,
      resumedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}resumed_at'],
      ),
    );
  }

  @override
  $PausesTable createAlias(String alias) {
    return $PausesTable(attachedDatabase, alias);
  }
}

class PauseRow extends DataClass implements Insertable<PauseRow> {
  final String exerciseRunId;
  final int number;
  final DateTime pausedAt;
  final DateTime? resumedAt;
  const PauseRow({
    required this.exerciseRunId,
    required this.number,
    required this.pausedAt,
    this.resumedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['exercise_run_id'] = Variable<String>(exerciseRunId);
    map['number'] = Variable<int>(number);
    map['paused_at'] = Variable<DateTime>(pausedAt);
    if (!nullToAbsent || resumedAt != null) {
      map['resumed_at'] = Variable<DateTime>(resumedAt);
    }
    return map;
  }

  PausesCompanion toCompanion(bool nullToAbsent) {
    return PausesCompanion(
      exerciseRunId: Value(exerciseRunId),
      number: Value(number),
      pausedAt: Value(pausedAt),
      resumedAt: resumedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(resumedAt),
    );
  }

  factory PauseRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PauseRow(
      exerciseRunId: serializer.fromJson<String>(json['exerciseRunId']),
      number: serializer.fromJson<int>(json['number']),
      pausedAt: serializer.fromJson<DateTime>(json['pausedAt']),
      resumedAt: serializer.fromJson<DateTime?>(json['resumedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'exerciseRunId': serializer.toJson<String>(exerciseRunId),
      'number': serializer.toJson<int>(number),
      'pausedAt': serializer.toJson<DateTime>(pausedAt),
      'resumedAt': serializer.toJson<DateTime?>(resumedAt),
    };
  }

  PauseRow copyWith({
    String? exerciseRunId,
    int? number,
    DateTime? pausedAt,
    Value<DateTime?> resumedAt = const Value.absent(),
  }) => PauseRow(
    exerciseRunId: exerciseRunId ?? this.exerciseRunId,
    number: number ?? this.number,
    pausedAt: pausedAt ?? this.pausedAt,
    resumedAt: resumedAt.present ? resumedAt.value : this.resumedAt,
  );
  PauseRow copyWithCompanion(PausesCompanion data) {
    return PauseRow(
      exerciseRunId: data.exerciseRunId.present
          ? data.exerciseRunId.value
          : this.exerciseRunId,
      number: data.number.present ? data.number.value : this.number,
      pausedAt: data.pausedAt.present ? data.pausedAt.value : this.pausedAt,
      resumedAt: data.resumedAt.present ? data.resumedAt.value : this.resumedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PauseRow(')
          ..write('exerciseRunId: $exerciseRunId, ')
          ..write('number: $number, ')
          ..write('pausedAt: $pausedAt, ')
          ..write('resumedAt: $resumedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(exerciseRunId, number, pausedAt, resumedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PauseRow &&
          other.exerciseRunId == this.exerciseRunId &&
          other.number == this.number &&
          other.pausedAt == this.pausedAt &&
          other.resumedAt == this.resumedAt);
}

class PausesCompanion extends UpdateCompanion<PauseRow> {
  final Value<String> exerciseRunId;
  final Value<int> number;
  final Value<DateTime> pausedAt;
  final Value<DateTime?> resumedAt;
  final Value<int> rowid;
  const PausesCompanion({
    this.exerciseRunId = const Value.absent(),
    this.number = const Value.absent(),
    this.pausedAt = const Value.absent(),
    this.resumedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PausesCompanion.insert({
    required String exerciseRunId,
    required int number,
    required DateTime pausedAt,
    this.resumedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : exerciseRunId = Value(exerciseRunId),
       number = Value(number),
       pausedAt = Value(pausedAt);
  static Insertable<PauseRow> custom({
    Expression<String>? exerciseRunId,
    Expression<int>? number,
    Expression<DateTime>? pausedAt,
    Expression<DateTime>? resumedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (exerciseRunId != null) 'exercise_run_id': exerciseRunId,
      if (number != null) 'number': number,
      if (pausedAt != null) 'paused_at': pausedAt,
      if (resumedAt != null) 'resumed_at': resumedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PausesCompanion copyWith({
    Value<String>? exerciseRunId,
    Value<int>? number,
    Value<DateTime>? pausedAt,
    Value<DateTime?>? resumedAt,
    Value<int>? rowid,
  }) {
    return PausesCompanion(
      exerciseRunId: exerciseRunId ?? this.exerciseRunId,
      number: number ?? this.number,
      pausedAt: pausedAt ?? this.pausedAt,
      resumedAt: resumedAt ?? this.resumedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (exerciseRunId.present) {
      map['exercise_run_id'] = Variable<String>(exerciseRunId.value);
    }
    if (number.present) {
      map['number'] = Variable<int>(number.value);
    }
    if (pausedAt.present) {
      map['paused_at'] = Variable<DateTime>(pausedAt.value);
    }
    if (resumedAt.present) {
      map['resumed_at'] = Variable<DateTime>(resumedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PausesCompanion(')
          ..write('exerciseRunId: $exerciseRunId, ')
          ..write('number: $number, ')
          ..write('pausedAt: $pausedAt, ')
          ..write('resumedAt: $resumedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ActionsTable extends Actions with TableInfo<$ActionsTable, ActionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ActionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _trialIdMeta = const VerificationMeta(
    'trialId',
  );
  @override
  late final GeneratedColumn<String> trialId = GeneratedColumn<String>(
    'trial_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES trials (id)',
    ),
  );
  static const VerificationMeta _touchdownAtMeta = const VerificationMeta(
    'touchdownAt',
  );
  @override
  late final GeneratedColumn<DateTime> touchdownAt = GeneratedColumn<DateTime>(
    'touchdown_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _liftOffAtMeta = const VerificationMeta(
    'liftOffAt',
  );
  @override
  late final GeneratedColumn<DateTime> liftOffAt = GeneratedColumn<DateTime>(
    'lift_off_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<ActionOutcome, String> outcome =
      GeneratedColumn<String>(
        'outcome',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<ActionOutcome>($ActionsTable.$converteroutcome);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    trialId,
    touchdownAt,
    liftOffAt,
    outcome,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'actions';
  @override
  VerificationContext validateIntegrity(
    Insertable<ActionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('trial_id')) {
      context.handle(
        _trialIdMeta,
        trialId.isAcceptableOrUnknown(data['trial_id']!, _trialIdMeta),
      );
    } else if (isInserting) {
      context.missing(_trialIdMeta);
    }
    if (data.containsKey('touchdown_at')) {
      context.handle(
        _touchdownAtMeta,
        touchdownAt.isAcceptableOrUnknown(
          data['touchdown_at']!,
          _touchdownAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_touchdownAtMeta);
    }
    if (data.containsKey('lift_off_at')) {
      context.handle(
        _liftOffAtMeta,
        liftOffAt.isAcceptableOrUnknown(data['lift_off_at']!, _liftOffAtMeta),
      );
    } else if (isInserting) {
      context.missing(_liftOffAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ActionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ActionRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      trialId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}trial_id'],
      )!,
      touchdownAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}touchdown_at'],
      )!,
      liftOffAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}lift_off_at'],
      )!,
      outcome: $ActionsTable.$converteroutcome.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}outcome'],
        )!,
      ),
    );
  }

  @override
  $ActionsTable createAlias(String alias) {
    return $ActionsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<ActionOutcome, String, String> $converteroutcome =
      const EnumNameConverter<ActionOutcome>(ActionOutcome.values);
}

class ActionRow extends DataClass implements Insertable<ActionRow> {
  final String id;
  final String trialId;
  final DateTime touchdownAt;
  final DateTime liftOffAt;
  final ActionOutcome outcome;
  const ActionRow({
    required this.id,
    required this.trialId,
    required this.touchdownAt,
    required this.liftOffAt,
    required this.outcome,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['trial_id'] = Variable<String>(trialId);
    map['touchdown_at'] = Variable<DateTime>(touchdownAt);
    map['lift_off_at'] = Variable<DateTime>(liftOffAt);
    {
      map['outcome'] = Variable<String>(
        $ActionsTable.$converteroutcome.toSql(outcome),
      );
    }
    return map;
  }

  ActionsCompanion toCompanion(bool nullToAbsent) {
    return ActionsCompanion(
      id: Value(id),
      trialId: Value(trialId),
      touchdownAt: Value(touchdownAt),
      liftOffAt: Value(liftOffAt),
      outcome: Value(outcome),
    );
  }

  factory ActionRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ActionRow(
      id: serializer.fromJson<String>(json['id']),
      trialId: serializer.fromJson<String>(json['trialId']),
      touchdownAt: serializer.fromJson<DateTime>(json['touchdownAt']),
      liftOffAt: serializer.fromJson<DateTime>(json['liftOffAt']),
      outcome: $ActionsTable.$converteroutcome.fromJson(
        serializer.fromJson<String>(json['outcome']),
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'trialId': serializer.toJson<String>(trialId),
      'touchdownAt': serializer.toJson<DateTime>(touchdownAt),
      'liftOffAt': serializer.toJson<DateTime>(liftOffAt),
      'outcome': serializer.toJson<String>(
        $ActionsTable.$converteroutcome.toJson(outcome),
      ),
    };
  }

  ActionRow copyWith({
    String? id,
    String? trialId,
    DateTime? touchdownAt,
    DateTime? liftOffAt,
    ActionOutcome? outcome,
  }) => ActionRow(
    id: id ?? this.id,
    trialId: trialId ?? this.trialId,
    touchdownAt: touchdownAt ?? this.touchdownAt,
    liftOffAt: liftOffAt ?? this.liftOffAt,
    outcome: outcome ?? this.outcome,
  );
  ActionRow copyWithCompanion(ActionsCompanion data) {
    return ActionRow(
      id: data.id.present ? data.id.value : this.id,
      trialId: data.trialId.present ? data.trialId.value : this.trialId,
      touchdownAt: data.touchdownAt.present
          ? data.touchdownAt.value
          : this.touchdownAt,
      liftOffAt: data.liftOffAt.present ? data.liftOffAt.value : this.liftOffAt,
      outcome: data.outcome.present ? data.outcome.value : this.outcome,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ActionRow(')
          ..write('id: $id, ')
          ..write('trialId: $trialId, ')
          ..write('touchdownAt: $touchdownAt, ')
          ..write('liftOffAt: $liftOffAt, ')
          ..write('outcome: $outcome')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, trialId, touchdownAt, liftOffAt, outcome);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ActionRow &&
          other.id == this.id &&
          other.trialId == this.trialId &&
          other.touchdownAt == this.touchdownAt &&
          other.liftOffAt == this.liftOffAt &&
          other.outcome == this.outcome);
}

class ActionsCompanion extends UpdateCompanion<ActionRow> {
  final Value<String> id;
  final Value<String> trialId;
  final Value<DateTime> touchdownAt;
  final Value<DateTime> liftOffAt;
  final Value<ActionOutcome> outcome;
  final Value<int> rowid;
  const ActionsCompanion({
    this.id = const Value.absent(),
    this.trialId = const Value.absent(),
    this.touchdownAt = const Value.absent(),
    this.liftOffAt = const Value.absent(),
    this.outcome = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ActionsCompanion.insert({
    required String id,
    required String trialId,
    required DateTime touchdownAt,
    required DateTime liftOffAt,
    required ActionOutcome outcome,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       trialId = Value(trialId),
       touchdownAt = Value(touchdownAt),
       liftOffAt = Value(liftOffAt),
       outcome = Value(outcome);
  static Insertable<ActionRow> custom({
    Expression<String>? id,
    Expression<String>? trialId,
    Expression<DateTime>? touchdownAt,
    Expression<DateTime>? liftOffAt,
    Expression<String>? outcome,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (trialId != null) 'trial_id': trialId,
      if (touchdownAt != null) 'touchdown_at': touchdownAt,
      if (liftOffAt != null) 'lift_off_at': liftOffAt,
      if (outcome != null) 'outcome': outcome,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ActionsCompanion copyWith({
    Value<String>? id,
    Value<String>? trialId,
    Value<DateTime>? touchdownAt,
    Value<DateTime>? liftOffAt,
    Value<ActionOutcome>? outcome,
    Value<int>? rowid,
  }) {
    return ActionsCompanion(
      id: id ?? this.id,
      trialId: trialId ?? this.trialId,
      touchdownAt: touchdownAt ?? this.touchdownAt,
      liftOffAt: liftOffAt ?? this.liftOffAt,
      outcome: outcome ?? this.outcome,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (trialId.present) {
      map['trial_id'] = Variable<String>(trialId.value);
    }
    if (touchdownAt.present) {
      map['touchdown_at'] = Variable<DateTime>(touchdownAt.value);
    }
    if (liftOffAt.present) {
      map['lift_off_at'] = Variable<DateTime>(liftOffAt.value);
    }
    if (outcome.present) {
      map['outcome'] = Variable<String>(
        $ActionsTable.$converteroutcome.toSql(outcome.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ActionsCompanion(')
          ..write('id: $id, ')
          ..write('trialId: $trialId, ')
          ..write('touchdownAt: $touchdownAt, ')
          ..write('liftOffAt: $liftOffAt, ')
          ..write('outcome: $outcome, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TouchSamplesTable extends TouchSamples
    with TableInfo<$TouchSamplesTable, TouchSampleRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TouchSamplesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _actionIdMeta = const VerificationMeta(
    'actionId',
  );
  @override
  late final GeneratedColumn<String> actionId = GeneratedColumn<String>(
    'action_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES actions (id)',
    ),
  );
  static const VerificationMeta _sequenceMeta = const VerificationMeta(
    'sequence',
  );
  @override
  late final GeneratedColumn<int> sequence = GeneratedColumn<int>(
    'sequence',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _timeMeta = const VerificationMeta('time');
  @override
  late final GeneratedColumn<DateTime> time = GeneratedColumn<DateTime>(
    'time',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _xMeta = const VerificationMeta('x');
  @override
  late final GeneratedColumn<double> x = GeneratedColumn<double>(
    'x',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _yMeta = const VerificationMeta('y');
  @override
  late final GeneratedColumn<double> y = GeneratedColumn<double>(
    'y',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pressureMeta = const VerificationMeta(
    'pressure',
  );
  @override
  late final GeneratedColumn<double> pressure = GeneratedColumn<double>(
    'pressure',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<TouchKind, String> kind =
      GeneratedColumn<String>(
        'kind',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<TouchKind>($TouchSamplesTable.$converterkind);
  @override
  List<GeneratedColumn> get $columns => [
    actionId,
    sequence,
    time,
    x,
    y,
    pressure,
    kind,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'touch_samples';
  @override
  VerificationContext validateIntegrity(
    Insertable<TouchSampleRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('action_id')) {
      context.handle(
        _actionIdMeta,
        actionId.isAcceptableOrUnknown(data['action_id']!, _actionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_actionIdMeta);
    }
    if (data.containsKey('sequence')) {
      context.handle(
        _sequenceMeta,
        sequence.isAcceptableOrUnknown(data['sequence']!, _sequenceMeta),
      );
    } else if (isInserting) {
      context.missing(_sequenceMeta);
    }
    if (data.containsKey('time')) {
      context.handle(
        _timeMeta,
        time.isAcceptableOrUnknown(data['time']!, _timeMeta),
      );
    } else if (isInserting) {
      context.missing(_timeMeta);
    }
    if (data.containsKey('x')) {
      context.handle(_xMeta, x.isAcceptableOrUnknown(data['x']!, _xMeta));
    } else if (isInserting) {
      context.missing(_xMeta);
    }
    if (data.containsKey('y')) {
      context.handle(_yMeta, y.isAcceptableOrUnknown(data['y']!, _yMeta));
    } else if (isInserting) {
      context.missing(_yMeta);
    }
    if (data.containsKey('pressure')) {
      context.handle(
        _pressureMeta,
        pressure.isAcceptableOrUnknown(data['pressure']!, _pressureMeta),
      );
    } else if (isInserting) {
      context.missing(_pressureMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {actionId, sequence};
  @override
  TouchSampleRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TouchSampleRow(
      actionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}action_id'],
      )!,
      sequence: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sequence'],
      )!,
      time: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}time'],
      )!,
      x: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}x'],
      )!,
      y: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}y'],
      )!,
      pressure: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}pressure'],
      )!,
      kind: $TouchSamplesTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}kind'],
        )!,
      ),
    );
  }

  @override
  $TouchSamplesTable createAlias(String alias) {
    return $TouchSamplesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<TouchKind, String, String> $converterkind =
      const EnumNameConverter<TouchKind>(TouchKind.values);
}

class TouchSampleRow extends DataClass implements Insertable<TouchSampleRow> {
  final String actionId;
  final int sequence;
  final DateTime time;
  final double x;
  final double y;
  final double pressure;
  final TouchKind kind;
  const TouchSampleRow({
    required this.actionId,
    required this.sequence,
    required this.time,
    required this.x,
    required this.y,
    required this.pressure,
    required this.kind,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['action_id'] = Variable<String>(actionId);
    map['sequence'] = Variable<int>(sequence);
    map['time'] = Variable<DateTime>(time);
    map['x'] = Variable<double>(x);
    map['y'] = Variable<double>(y);
    map['pressure'] = Variable<double>(pressure);
    {
      map['kind'] = Variable<String>(
        $TouchSamplesTable.$converterkind.toSql(kind),
      );
    }
    return map;
  }

  TouchSamplesCompanion toCompanion(bool nullToAbsent) {
    return TouchSamplesCompanion(
      actionId: Value(actionId),
      sequence: Value(sequence),
      time: Value(time),
      x: Value(x),
      y: Value(y),
      pressure: Value(pressure),
      kind: Value(kind),
    );
  }

  factory TouchSampleRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TouchSampleRow(
      actionId: serializer.fromJson<String>(json['actionId']),
      sequence: serializer.fromJson<int>(json['sequence']),
      time: serializer.fromJson<DateTime>(json['time']),
      x: serializer.fromJson<double>(json['x']),
      y: serializer.fromJson<double>(json['y']),
      pressure: serializer.fromJson<double>(json['pressure']),
      kind: $TouchSamplesTable.$converterkind.fromJson(
        serializer.fromJson<String>(json['kind']),
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'actionId': serializer.toJson<String>(actionId),
      'sequence': serializer.toJson<int>(sequence),
      'time': serializer.toJson<DateTime>(time),
      'x': serializer.toJson<double>(x),
      'y': serializer.toJson<double>(y),
      'pressure': serializer.toJson<double>(pressure),
      'kind': serializer.toJson<String>(
        $TouchSamplesTable.$converterkind.toJson(kind),
      ),
    };
  }

  TouchSampleRow copyWith({
    String? actionId,
    int? sequence,
    DateTime? time,
    double? x,
    double? y,
    double? pressure,
    TouchKind? kind,
  }) => TouchSampleRow(
    actionId: actionId ?? this.actionId,
    sequence: sequence ?? this.sequence,
    time: time ?? this.time,
    x: x ?? this.x,
    y: y ?? this.y,
    pressure: pressure ?? this.pressure,
    kind: kind ?? this.kind,
  );
  TouchSampleRow copyWithCompanion(TouchSamplesCompanion data) {
    return TouchSampleRow(
      actionId: data.actionId.present ? data.actionId.value : this.actionId,
      sequence: data.sequence.present ? data.sequence.value : this.sequence,
      time: data.time.present ? data.time.value : this.time,
      x: data.x.present ? data.x.value : this.x,
      y: data.y.present ? data.y.value : this.y,
      pressure: data.pressure.present ? data.pressure.value : this.pressure,
      kind: data.kind.present ? data.kind.value : this.kind,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TouchSampleRow(')
          ..write('actionId: $actionId, ')
          ..write('sequence: $sequence, ')
          ..write('time: $time, ')
          ..write('x: $x, ')
          ..write('y: $y, ')
          ..write('pressure: $pressure, ')
          ..write('kind: $kind')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(actionId, sequence, time, x, y, pressure, kind);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TouchSampleRow &&
          other.actionId == this.actionId &&
          other.sequence == this.sequence &&
          other.time == this.time &&
          other.x == this.x &&
          other.y == this.y &&
          other.pressure == this.pressure &&
          other.kind == this.kind);
}

class TouchSamplesCompanion extends UpdateCompanion<TouchSampleRow> {
  final Value<String> actionId;
  final Value<int> sequence;
  final Value<DateTime> time;
  final Value<double> x;
  final Value<double> y;
  final Value<double> pressure;
  final Value<TouchKind> kind;
  final Value<int> rowid;
  const TouchSamplesCompanion({
    this.actionId = const Value.absent(),
    this.sequence = const Value.absent(),
    this.time = const Value.absent(),
    this.x = const Value.absent(),
    this.y = const Value.absent(),
    this.pressure = const Value.absent(),
    this.kind = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TouchSamplesCompanion.insert({
    required String actionId,
    required int sequence,
    required DateTime time,
    required double x,
    required double y,
    required double pressure,
    required TouchKind kind,
    this.rowid = const Value.absent(),
  }) : actionId = Value(actionId),
       sequence = Value(sequence),
       time = Value(time),
       x = Value(x),
       y = Value(y),
       pressure = Value(pressure),
       kind = Value(kind);
  static Insertable<TouchSampleRow> custom({
    Expression<String>? actionId,
    Expression<int>? sequence,
    Expression<DateTime>? time,
    Expression<double>? x,
    Expression<double>? y,
    Expression<double>? pressure,
    Expression<String>? kind,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (actionId != null) 'action_id': actionId,
      if (sequence != null) 'sequence': sequence,
      if (time != null) 'time': time,
      if (x != null) 'x': x,
      if (y != null) 'y': y,
      if (pressure != null) 'pressure': pressure,
      if (kind != null) 'kind': kind,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TouchSamplesCompanion copyWith({
    Value<String>? actionId,
    Value<int>? sequence,
    Value<DateTime>? time,
    Value<double>? x,
    Value<double>? y,
    Value<double>? pressure,
    Value<TouchKind>? kind,
    Value<int>? rowid,
  }) {
    return TouchSamplesCompanion(
      actionId: actionId ?? this.actionId,
      sequence: sequence ?? this.sequence,
      time: time ?? this.time,
      x: x ?? this.x,
      y: y ?? this.y,
      pressure: pressure ?? this.pressure,
      kind: kind ?? this.kind,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (actionId.present) {
      map['action_id'] = Variable<String>(actionId.value);
    }
    if (sequence.present) {
      map['sequence'] = Variable<int>(sequence.value);
    }
    if (time.present) {
      map['time'] = Variable<DateTime>(time.value);
    }
    if (x.present) {
      map['x'] = Variable<double>(x.value);
    }
    if (y.present) {
      map['y'] = Variable<double>(y.value);
    }
    if (pressure.present) {
      map['pressure'] = Variable<double>(pressure.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(
        $TouchSamplesTable.$converterkind.toSql(kind.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TouchSamplesCompanion(')
          ..write('actionId: $actionId, ')
          ..write('sequence: $sequence, ')
          ..write('time: $time, ')
          ..write('x: $x, ')
          ..write('y: $y, ')
          ..write('pressure: $pressure, ')
          ..write('kind: $kind, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PatientProfilesTable extends PatientProfiles
    with TableInfo<$PatientProfilesTable, PatientProfileRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PatientProfilesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _patientIdMeta = const VerificationMeta(
    'patientId',
  );
  @override
  late final GeneratedColumn<String> patientId = GeneratedColumn<String>(
    'patient_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES patients (id)',
    ),
  );
  static const VerificationMeta _fullNameMeta = const VerificationMeta(
    'fullName',
  );
  @override
  late final GeneratedColumn<String> fullName = GeneratedColumn<String>(
    'full_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _birthdayMeta = const VerificationMeta(
    'birthday',
  );
  @override
  late final GeneratedColumn<DateTime> birthday = GeneratedColumn<DateTime>(
    'birthday',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _startDateMeta = const VerificationMeta(
    'startDate',
  );
  @override
  late final GeneratedColumn<DateTime> startDate = GeneratedColumn<DateTime>(
    'start_date',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _photoMeta = const VerificationMeta('photo');
  @override
  late final GeneratedColumn<Uint8List> photo = GeneratedColumn<Uint8List>(
    'photo',
    aliasedName,
    true,
    type: DriftSqlType.blob,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _photoChangedAtMeta = const VerificationMeta(
    'photoChangedAt',
  );
  @override
  late final GeneratedColumn<DateTime> photoChangedAt =
      GeneratedColumn<DateTime>(
        'photo_changed_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  @override
  List<GeneratedColumn> get $columns => [
    patientId,
    fullName,
    birthday,
    startDate,
    photo,
    photoChangedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'patient_profiles';
  @override
  VerificationContext validateIntegrity(
    Insertable<PatientProfileRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('patient_id')) {
      context.handle(
        _patientIdMeta,
        patientId.isAcceptableOrUnknown(data['patient_id']!, _patientIdMeta),
      );
    } else if (isInserting) {
      context.missing(_patientIdMeta);
    }
    if (data.containsKey('full_name')) {
      context.handle(
        _fullNameMeta,
        fullName.isAcceptableOrUnknown(data['full_name']!, _fullNameMeta),
      );
    } else if (isInserting) {
      context.missing(_fullNameMeta);
    }
    if (data.containsKey('birthday')) {
      context.handle(
        _birthdayMeta,
        birthday.isAcceptableOrUnknown(data['birthday']!, _birthdayMeta),
      );
    } else if (isInserting) {
      context.missing(_birthdayMeta);
    }
    if (data.containsKey('start_date')) {
      context.handle(
        _startDateMeta,
        startDate.isAcceptableOrUnknown(data['start_date']!, _startDateMeta),
      );
    } else if (isInserting) {
      context.missing(_startDateMeta);
    }
    if (data.containsKey('photo')) {
      context.handle(
        _photoMeta,
        photo.isAcceptableOrUnknown(data['photo']!, _photoMeta),
      );
    }
    if (data.containsKey('photo_changed_at')) {
      context.handle(
        _photoChangedAtMeta,
        photoChangedAt.isAcceptableOrUnknown(
          data['photo_changed_at']!,
          _photoChangedAtMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {patientId};
  @override
  PatientProfileRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PatientProfileRow(
      patientId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}patient_id'],
      )!,
      fullName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}full_name'],
      )!,
      birthday: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}birthday'],
      )!,
      startDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}start_date'],
      )!,
      photo: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}photo'],
      ),
      photoChangedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}photo_changed_at'],
      ),
    );
  }

  @override
  $PatientProfilesTable createAlias(String alias) {
    return $PatientProfilesTable(attachedDatabase, alias);
  }
}

class PatientProfileRow extends DataClass
    implements Insertable<PatientProfileRow> {
  final String patientId;
  final String fullName;
  final DateTime birthday;
  final DateTime startDate;
  final Uint8List? photo;
  final DateTime? photoChangedAt;
  const PatientProfileRow({
    required this.patientId,
    required this.fullName,
    required this.birthday,
    required this.startDate,
    this.photo,
    this.photoChangedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['patient_id'] = Variable<String>(patientId);
    map['full_name'] = Variable<String>(fullName);
    map['birthday'] = Variable<DateTime>(birthday);
    map['start_date'] = Variable<DateTime>(startDate);
    if (!nullToAbsent || photo != null) {
      map['photo'] = Variable<Uint8List>(photo);
    }
    if (!nullToAbsent || photoChangedAt != null) {
      map['photo_changed_at'] = Variable<DateTime>(photoChangedAt);
    }
    return map;
  }

  PatientProfilesCompanion toCompanion(bool nullToAbsent) {
    return PatientProfilesCompanion(
      patientId: Value(patientId),
      fullName: Value(fullName),
      birthday: Value(birthday),
      startDate: Value(startDate),
      photo: photo == null && nullToAbsent
          ? const Value.absent()
          : Value(photo),
      photoChangedAt: photoChangedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(photoChangedAt),
    );
  }

  factory PatientProfileRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PatientProfileRow(
      patientId: serializer.fromJson<String>(json['patientId']),
      fullName: serializer.fromJson<String>(json['fullName']),
      birthday: serializer.fromJson<DateTime>(json['birthday']),
      startDate: serializer.fromJson<DateTime>(json['startDate']),
      photo: serializer.fromJson<Uint8List?>(json['photo']),
      photoChangedAt: serializer.fromJson<DateTime?>(json['photoChangedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'patientId': serializer.toJson<String>(patientId),
      'fullName': serializer.toJson<String>(fullName),
      'birthday': serializer.toJson<DateTime>(birthday),
      'startDate': serializer.toJson<DateTime>(startDate),
      'photo': serializer.toJson<Uint8List?>(photo),
      'photoChangedAt': serializer.toJson<DateTime?>(photoChangedAt),
    };
  }

  PatientProfileRow copyWith({
    String? patientId,
    String? fullName,
    DateTime? birthday,
    DateTime? startDate,
    Value<Uint8List?> photo = const Value.absent(),
    Value<DateTime?> photoChangedAt = const Value.absent(),
  }) => PatientProfileRow(
    patientId: patientId ?? this.patientId,
    fullName: fullName ?? this.fullName,
    birthday: birthday ?? this.birthday,
    startDate: startDate ?? this.startDate,
    photo: photo.present ? photo.value : this.photo,
    photoChangedAt: photoChangedAt.present
        ? photoChangedAt.value
        : this.photoChangedAt,
  );
  PatientProfileRow copyWithCompanion(PatientProfilesCompanion data) {
    return PatientProfileRow(
      patientId: data.patientId.present ? data.patientId.value : this.patientId,
      fullName: data.fullName.present ? data.fullName.value : this.fullName,
      birthday: data.birthday.present ? data.birthday.value : this.birthday,
      startDate: data.startDate.present ? data.startDate.value : this.startDate,
      photo: data.photo.present ? data.photo.value : this.photo,
      photoChangedAt: data.photoChangedAt.present
          ? data.photoChangedAt.value
          : this.photoChangedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PatientProfileRow(')
          ..write('patientId: $patientId, ')
          ..write('fullName: $fullName, ')
          ..write('birthday: $birthday, ')
          ..write('startDate: $startDate, ')
          ..write('photo: $photo, ')
          ..write('photoChangedAt: $photoChangedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    patientId,
    fullName,
    birthday,
    startDate,
    $driftBlobEquality.hash(photo),
    photoChangedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PatientProfileRow &&
          other.patientId == this.patientId &&
          other.fullName == this.fullName &&
          other.birthday == this.birthday &&
          other.startDate == this.startDate &&
          $driftBlobEquality.equals(other.photo, this.photo) &&
          other.photoChangedAt == this.photoChangedAt);
}

class PatientProfilesCompanion extends UpdateCompanion<PatientProfileRow> {
  final Value<String> patientId;
  final Value<String> fullName;
  final Value<DateTime> birthday;
  final Value<DateTime> startDate;
  final Value<Uint8List?> photo;
  final Value<DateTime?> photoChangedAt;
  final Value<int> rowid;
  const PatientProfilesCompanion({
    this.patientId = const Value.absent(),
    this.fullName = const Value.absent(),
    this.birthday = const Value.absent(),
    this.startDate = const Value.absent(),
    this.photo = const Value.absent(),
    this.photoChangedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PatientProfilesCompanion.insert({
    required String patientId,
    required String fullName,
    required DateTime birthday,
    required DateTime startDate,
    this.photo = const Value.absent(),
    this.photoChangedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : patientId = Value(patientId),
       fullName = Value(fullName),
       birthday = Value(birthday),
       startDate = Value(startDate);
  static Insertable<PatientProfileRow> custom({
    Expression<String>? patientId,
    Expression<String>? fullName,
    Expression<DateTime>? birthday,
    Expression<DateTime>? startDate,
    Expression<Uint8List>? photo,
    Expression<DateTime>? photoChangedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (patientId != null) 'patient_id': patientId,
      if (fullName != null) 'full_name': fullName,
      if (birthday != null) 'birthday': birthday,
      if (startDate != null) 'start_date': startDate,
      if (photo != null) 'photo': photo,
      if (photoChangedAt != null) 'photo_changed_at': photoChangedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PatientProfilesCompanion copyWith({
    Value<String>? patientId,
    Value<String>? fullName,
    Value<DateTime>? birthday,
    Value<DateTime>? startDate,
    Value<Uint8List?>? photo,
    Value<DateTime?>? photoChangedAt,
    Value<int>? rowid,
  }) {
    return PatientProfilesCompanion(
      patientId: patientId ?? this.patientId,
      fullName: fullName ?? this.fullName,
      birthday: birthday ?? this.birthday,
      startDate: startDate ?? this.startDate,
      photo: photo ?? this.photo,
      photoChangedAt: photoChangedAt ?? this.photoChangedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (patientId.present) {
      map['patient_id'] = Variable<String>(patientId.value);
    }
    if (fullName.present) {
      map['full_name'] = Variable<String>(fullName.value);
    }
    if (birthday.present) {
      map['birthday'] = Variable<DateTime>(birthday.value);
    }
    if (startDate.present) {
      map['start_date'] = Variable<DateTime>(startDate.value);
    }
    if (photo.present) {
      map['photo'] = Variable<Uint8List>(photo.value);
    }
    if (photoChangedAt.present) {
      map['photo_changed_at'] = Variable<DateTime>(photoChangedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PatientProfilesCompanion(')
          ..write('patientId: $patientId, ')
          ..write('fullName: $fullName, ')
          ..write('birthday: $birthday, ')
          ..write('startDate: $startDate, ')
          ..write('photo: $photo, ')
          ..write('photoChangedAt: $photoChangedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PlanVersionsTable extends PlanVersions
    with TableInfo<$PlanVersionsTable, PlanVersionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PlanVersionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _patientIdMeta = const VerificationMeta(
    'patientId',
  );
  @override
  late final GeneratedColumn<String> patientId = GeneratedColumn<String>(
    'patient_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _numberMeta = const VerificationMeta('number');
  @override
  late final GeneratedColumn<int> number = GeneratedColumn<int>(
    'number',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _effectiveFromMeta = const VerificationMeta(
    'effectiveFrom',
  );
  @override
  late final GeneratedColumn<DateTime> effectiveFrom =
      GeneratedColumn<DateTime>(
        'effective_from',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _weekdaysMeta = const VerificationMeta(
    'weekdays',
  );
  @override
  late final GeneratedColumn<int> weekdays = GeneratedColumn<int>(
    'weekdays',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    patientId,
    number,
    effectiveFrom,
    weekdays,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'plan_versions';
  @override
  VerificationContext validateIntegrity(
    Insertable<PlanVersionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('patient_id')) {
      context.handle(
        _patientIdMeta,
        patientId.isAcceptableOrUnknown(data['patient_id']!, _patientIdMeta),
      );
    } else if (isInserting) {
      context.missing(_patientIdMeta);
    }
    if (data.containsKey('number')) {
      context.handle(
        _numberMeta,
        number.isAcceptableOrUnknown(data['number']!, _numberMeta),
      );
    } else if (isInserting) {
      context.missing(_numberMeta);
    }
    if (data.containsKey('effective_from')) {
      context.handle(
        _effectiveFromMeta,
        effectiveFrom.isAcceptableOrUnknown(
          data['effective_from']!,
          _effectiveFromMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_effectiveFromMeta);
    }
    if (data.containsKey('weekdays')) {
      context.handle(
        _weekdaysMeta,
        weekdays.isAcceptableOrUnknown(data['weekdays']!, _weekdaysMeta),
      );
    } else if (isInserting) {
      context.missing(_weekdaysMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {patientId, number};
  @override
  PlanVersionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PlanVersionRow(
      patientId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}patient_id'],
      )!,
      number: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}number'],
      )!,
      effectiveFrom: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}effective_from'],
      )!,
      weekdays: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}weekdays'],
      )!,
    );
  }

  @override
  $PlanVersionsTable createAlias(String alias) {
    return $PlanVersionsTable(attachedDatabase, alias);
  }
}

class PlanVersionRow extends DataClass implements Insertable<PlanVersionRow> {
  final String patientId;

  /// 1 for the oldest version.
  final int number;
  final DateTime effectiveFrom;

  /// Bit `1 << d` is set for each weekday d, `DateTime.monday` to
  /// `DateTime.sunday`.
  final int weekdays;
  const PlanVersionRow({
    required this.patientId,
    required this.number,
    required this.effectiveFrom,
    required this.weekdays,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['patient_id'] = Variable<String>(patientId);
    map['number'] = Variable<int>(number);
    map['effective_from'] = Variable<DateTime>(effectiveFrom);
    map['weekdays'] = Variable<int>(weekdays);
    return map;
  }

  PlanVersionsCompanion toCompanion(bool nullToAbsent) {
    return PlanVersionsCompanion(
      patientId: Value(patientId),
      number: Value(number),
      effectiveFrom: Value(effectiveFrom),
      weekdays: Value(weekdays),
    );
  }

  factory PlanVersionRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PlanVersionRow(
      patientId: serializer.fromJson<String>(json['patientId']),
      number: serializer.fromJson<int>(json['number']),
      effectiveFrom: serializer.fromJson<DateTime>(json['effectiveFrom']),
      weekdays: serializer.fromJson<int>(json['weekdays']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'patientId': serializer.toJson<String>(patientId),
      'number': serializer.toJson<int>(number),
      'effectiveFrom': serializer.toJson<DateTime>(effectiveFrom),
      'weekdays': serializer.toJson<int>(weekdays),
    };
  }

  PlanVersionRow copyWith({
    String? patientId,
    int? number,
    DateTime? effectiveFrom,
    int? weekdays,
  }) => PlanVersionRow(
    patientId: patientId ?? this.patientId,
    number: number ?? this.number,
    effectiveFrom: effectiveFrom ?? this.effectiveFrom,
    weekdays: weekdays ?? this.weekdays,
  );
  PlanVersionRow copyWithCompanion(PlanVersionsCompanion data) {
    return PlanVersionRow(
      patientId: data.patientId.present ? data.patientId.value : this.patientId,
      number: data.number.present ? data.number.value : this.number,
      effectiveFrom: data.effectiveFrom.present
          ? data.effectiveFrom.value
          : this.effectiveFrom,
      weekdays: data.weekdays.present ? data.weekdays.value : this.weekdays,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PlanVersionRow(')
          ..write('patientId: $patientId, ')
          ..write('number: $number, ')
          ..write('effectiveFrom: $effectiveFrom, ')
          ..write('weekdays: $weekdays')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(patientId, number, effectiveFrom, weekdays);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PlanVersionRow &&
          other.patientId == this.patientId &&
          other.number == this.number &&
          other.effectiveFrom == this.effectiveFrom &&
          other.weekdays == this.weekdays);
}

class PlanVersionsCompanion extends UpdateCompanion<PlanVersionRow> {
  final Value<String> patientId;
  final Value<int> number;
  final Value<DateTime> effectiveFrom;
  final Value<int> weekdays;
  final Value<int> rowid;
  const PlanVersionsCompanion({
    this.patientId = const Value.absent(),
    this.number = const Value.absent(),
    this.effectiveFrom = const Value.absent(),
    this.weekdays = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PlanVersionsCompanion.insert({
    required String patientId,
    required int number,
    required DateTime effectiveFrom,
    required int weekdays,
    this.rowid = const Value.absent(),
  }) : patientId = Value(patientId),
       number = Value(number),
       effectiveFrom = Value(effectiveFrom),
       weekdays = Value(weekdays);
  static Insertable<PlanVersionRow> custom({
    Expression<String>? patientId,
    Expression<int>? number,
    Expression<DateTime>? effectiveFrom,
    Expression<int>? weekdays,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (patientId != null) 'patient_id': patientId,
      if (number != null) 'number': number,
      if (effectiveFrom != null) 'effective_from': effectiveFrom,
      if (weekdays != null) 'weekdays': weekdays,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PlanVersionsCompanion copyWith({
    Value<String>? patientId,
    Value<int>? number,
    Value<DateTime>? effectiveFrom,
    Value<int>? weekdays,
    Value<int>? rowid,
  }) {
    return PlanVersionsCompanion(
      patientId: patientId ?? this.patientId,
      number: number ?? this.number,
      effectiveFrom: effectiveFrom ?? this.effectiveFrom,
      weekdays: weekdays ?? this.weekdays,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (patientId.present) {
      map['patient_id'] = Variable<String>(patientId.value);
    }
    if (number.present) {
      map['number'] = Variable<int>(number.value);
    }
    if (effectiveFrom.present) {
      map['effective_from'] = Variable<DateTime>(effectiveFrom.value);
    }
    if (weekdays.present) {
      map['weekdays'] = Variable<int>(weekdays.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PlanVersionsCompanion(')
          ..write('patientId: $patientId, ')
          ..write('number: $number, ')
          ..write('effectiveFrom: $effectiveFrom, ')
          ..write('weekdays: $weekdays, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PlanItemsTable extends PlanItems
    with TableInfo<$PlanItemsTable, PlanItemRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PlanItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _patientIdMeta = const VerificationMeta(
    'patientId',
  );
  @override
  late final GeneratedColumn<String> patientId = GeneratedColumn<String>(
    'patient_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _planVersionMeta = const VerificationMeta(
    'planVersion',
  );
  @override
  late final GeneratedColumn<int> planVersion = GeneratedColumn<int>(
    'plan_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _exerciseMeta = const VerificationMeta(
    'exercise',
  );
  @override
  late final GeneratedColumn<String> exercise = GeneratedColumn<String>(
    'exercise',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _difficultyLevelMeta = const VerificationMeta(
    'difficultyLevel',
  );
  @override
  late final GeneratedColumn<int> difficultyLevel = GeneratedColumn<int>(
    'difficulty_level',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _trialsMeta = const VerificationMeta('trials');
  @override
  late final GeneratedColumn<int> trials = GeneratedColumn<int>(
    'trials',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _runsMeta = const VerificationMeta('runs');
  @override
  late final GeneratedColumn<int> runs = GeneratedColumn<int>(
    'runs',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    patientId,
    planVersion,
    position,
    exercise,
    difficultyLevel,
    trials,
    runs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'plan_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<PlanItemRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('patient_id')) {
      context.handle(
        _patientIdMeta,
        patientId.isAcceptableOrUnknown(data['patient_id']!, _patientIdMeta),
      );
    } else if (isInserting) {
      context.missing(_patientIdMeta);
    }
    if (data.containsKey('plan_version')) {
      context.handle(
        _planVersionMeta,
        planVersion.isAcceptableOrUnknown(
          data['plan_version']!,
          _planVersionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_planVersionMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('exercise')) {
      context.handle(
        _exerciseMeta,
        exercise.isAcceptableOrUnknown(data['exercise']!, _exerciseMeta),
      );
    } else if (isInserting) {
      context.missing(_exerciseMeta);
    }
    if (data.containsKey('difficulty_level')) {
      context.handle(
        _difficultyLevelMeta,
        difficultyLevel.isAcceptableOrUnknown(
          data['difficulty_level']!,
          _difficultyLevelMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_difficultyLevelMeta);
    }
    if (data.containsKey('trials')) {
      context.handle(
        _trialsMeta,
        trials.isAcceptableOrUnknown(data['trials']!, _trialsMeta),
      );
    } else if (isInserting) {
      context.missing(_trialsMeta);
    }
    if (data.containsKey('runs')) {
      context.handle(
        _runsMeta,
        runs.isAcceptableOrUnknown(data['runs']!, _runsMeta),
      );
    } else if (isInserting) {
      context.missing(_runsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {patientId, planVersion, position};
  @override
  PlanItemRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PlanItemRow(
      patientId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}patient_id'],
      )!,
      planVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}plan_version'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      exercise: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}exercise'],
      )!,
      difficultyLevel: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}difficulty_level'],
      )!,
      trials: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}trials'],
      )!,
      runs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}runs'],
      )!,
    );
  }

  @override
  $PlanItemsTable createAlias(String alias) {
    return $PlanItemsTable(attachedDatabase, alias);
  }
}

class PlanItemRow extends DataClass implements Insertable<PlanItemRow> {
  final String patientId;
  final int planVersion;
  final int position;
  final String exercise;
  final int difficultyLevel;
  final int trials;
  final int runs;
  const PlanItemRow({
    required this.patientId,
    required this.planVersion,
    required this.position,
    required this.exercise,
    required this.difficultyLevel,
    required this.trials,
    required this.runs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['patient_id'] = Variable<String>(patientId);
    map['plan_version'] = Variable<int>(planVersion);
    map['position'] = Variable<int>(position);
    map['exercise'] = Variable<String>(exercise);
    map['difficulty_level'] = Variable<int>(difficultyLevel);
    map['trials'] = Variable<int>(trials);
    map['runs'] = Variable<int>(runs);
    return map;
  }

  PlanItemsCompanion toCompanion(bool nullToAbsent) {
    return PlanItemsCompanion(
      patientId: Value(patientId),
      planVersion: Value(planVersion),
      position: Value(position),
      exercise: Value(exercise),
      difficultyLevel: Value(difficultyLevel),
      trials: Value(trials),
      runs: Value(runs),
    );
  }

  factory PlanItemRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PlanItemRow(
      patientId: serializer.fromJson<String>(json['patientId']),
      planVersion: serializer.fromJson<int>(json['planVersion']),
      position: serializer.fromJson<int>(json['position']),
      exercise: serializer.fromJson<String>(json['exercise']),
      difficultyLevel: serializer.fromJson<int>(json['difficultyLevel']),
      trials: serializer.fromJson<int>(json['trials']),
      runs: serializer.fromJson<int>(json['runs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'patientId': serializer.toJson<String>(patientId),
      'planVersion': serializer.toJson<int>(planVersion),
      'position': serializer.toJson<int>(position),
      'exercise': serializer.toJson<String>(exercise),
      'difficultyLevel': serializer.toJson<int>(difficultyLevel),
      'trials': serializer.toJson<int>(trials),
      'runs': serializer.toJson<int>(runs),
    };
  }

  PlanItemRow copyWith({
    String? patientId,
    int? planVersion,
    int? position,
    String? exercise,
    int? difficultyLevel,
    int? trials,
    int? runs,
  }) => PlanItemRow(
    patientId: patientId ?? this.patientId,
    planVersion: planVersion ?? this.planVersion,
    position: position ?? this.position,
    exercise: exercise ?? this.exercise,
    difficultyLevel: difficultyLevel ?? this.difficultyLevel,
    trials: trials ?? this.trials,
    runs: runs ?? this.runs,
  );
  PlanItemRow copyWithCompanion(PlanItemsCompanion data) {
    return PlanItemRow(
      patientId: data.patientId.present ? data.patientId.value : this.patientId,
      planVersion: data.planVersion.present
          ? data.planVersion.value
          : this.planVersion,
      position: data.position.present ? data.position.value : this.position,
      exercise: data.exercise.present ? data.exercise.value : this.exercise,
      difficultyLevel: data.difficultyLevel.present
          ? data.difficultyLevel.value
          : this.difficultyLevel,
      trials: data.trials.present ? data.trials.value : this.trials,
      runs: data.runs.present ? data.runs.value : this.runs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PlanItemRow(')
          ..write('patientId: $patientId, ')
          ..write('planVersion: $planVersion, ')
          ..write('position: $position, ')
          ..write('exercise: $exercise, ')
          ..write('difficultyLevel: $difficultyLevel, ')
          ..write('trials: $trials, ')
          ..write('runs: $runs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    patientId,
    planVersion,
    position,
    exercise,
    difficultyLevel,
    trials,
    runs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PlanItemRow &&
          other.patientId == this.patientId &&
          other.planVersion == this.planVersion &&
          other.position == this.position &&
          other.exercise == this.exercise &&
          other.difficultyLevel == this.difficultyLevel &&
          other.trials == this.trials &&
          other.runs == this.runs);
}

class PlanItemsCompanion extends UpdateCompanion<PlanItemRow> {
  final Value<String> patientId;
  final Value<int> planVersion;
  final Value<int> position;
  final Value<String> exercise;
  final Value<int> difficultyLevel;
  final Value<int> trials;
  final Value<int> runs;
  final Value<int> rowid;
  const PlanItemsCompanion({
    this.patientId = const Value.absent(),
    this.planVersion = const Value.absent(),
    this.position = const Value.absent(),
    this.exercise = const Value.absent(),
    this.difficultyLevel = const Value.absent(),
    this.trials = const Value.absent(),
    this.runs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PlanItemsCompanion.insert({
    required String patientId,
    required int planVersion,
    required int position,
    required String exercise,
    required int difficultyLevel,
    required int trials,
    required int runs,
    this.rowid = const Value.absent(),
  }) : patientId = Value(patientId),
       planVersion = Value(planVersion),
       position = Value(position),
       exercise = Value(exercise),
       difficultyLevel = Value(difficultyLevel),
       trials = Value(trials),
       runs = Value(runs);
  static Insertable<PlanItemRow> custom({
    Expression<String>? patientId,
    Expression<int>? planVersion,
    Expression<int>? position,
    Expression<String>? exercise,
    Expression<int>? difficultyLevel,
    Expression<int>? trials,
    Expression<int>? runs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (patientId != null) 'patient_id': patientId,
      if (planVersion != null) 'plan_version': planVersion,
      if (position != null) 'position': position,
      if (exercise != null) 'exercise': exercise,
      if (difficultyLevel != null) 'difficulty_level': difficultyLevel,
      if (trials != null) 'trials': trials,
      if (runs != null) 'runs': runs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PlanItemsCompanion copyWith({
    Value<String>? patientId,
    Value<int>? planVersion,
    Value<int>? position,
    Value<String>? exercise,
    Value<int>? difficultyLevel,
    Value<int>? trials,
    Value<int>? runs,
    Value<int>? rowid,
  }) {
    return PlanItemsCompanion(
      patientId: patientId ?? this.patientId,
      planVersion: planVersion ?? this.planVersion,
      position: position ?? this.position,
      exercise: exercise ?? this.exercise,
      difficultyLevel: difficultyLevel ?? this.difficultyLevel,
      trials: trials ?? this.trials,
      runs: runs ?? this.runs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (patientId.present) {
      map['patient_id'] = Variable<String>(patientId.value);
    }
    if (planVersion.present) {
      map['plan_version'] = Variable<int>(planVersion.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (exercise.present) {
      map['exercise'] = Variable<String>(exercise.value);
    }
    if (difficultyLevel.present) {
      map['difficulty_level'] = Variable<int>(difficultyLevel.value);
    }
    if (trials.present) {
      map['trials'] = Variable<int>(trials.value);
    }
    if (runs.present) {
      map['runs'] = Variable<int>(runs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PlanItemsCompanion(')
          ..write('patientId: $patientId, ')
          ..write('planVersion: $planVersion, ')
          ..write('position: $position, ')
          ..write('exercise: $exercise, ')
          ..write('difficultyLevel: $difficultyLevel, ')
          ..write('trials: $trials, ')
          ..write('runs: $runs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $OtNotesTable extends OtNotes with TableInfo<$OtNotesTable, OtNoteRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OtNotesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _patientIdMeta = const VerificationMeta(
    'patientId',
  );
  @override
  late final GeneratedColumn<String> patientId = GeneratedColumn<String>(
    'patient_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _contentMeta = const VerificationMeta(
    'content',
  );
  @override
  late final GeneratedColumn<String> content = GeneratedColumn<String>(
    'content',
    aliasedName,
    false,
    type: DriftSqlType.string,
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
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [patientId, content, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'ot_notes';
  @override
  VerificationContext validateIntegrity(
    Insertable<OtNoteRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('patient_id')) {
      context.handle(
        _patientIdMeta,
        patientId.isAcceptableOrUnknown(data['patient_id']!, _patientIdMeta),
      );
    } else if (isInserting) {
      context.missing(_patientIdMeta);
    }
    if (data.containsKey('content')) {
      context.handle(
        _contentMeta,
        content.isAcceptableOrUnknown(data['content']!, _contentMeta),
      );
    } else if (isInserting) {
      context.missing(_contentMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {patientId};
  @override
  OtNoteRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OtNoteRow(
      patientId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}patient_id'],
      )!,
      content: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}content'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $OtNotesTable createAlias(String alias) {
    return $OtNotesTable(attachedDatabase, alias);
  }
}

class OtNoteRow extends DataClass implements Insertable<OtNoteRow> {
  final String patientId;
  final String content;
  final DateTime updatedAt;
  const OtNoteRow({
    required this.patientId,
    required this.content,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['patient_id'] = Variable<String>(patientId);
    map['content'] = Variable<String>(content);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  OtNotesCompanion toCompanion(bool nullToAbsent) {
    return OtNotesCompanion(
      patientId: Value(patientId),
      content: Value(content),
      updatedAt: Value(updatedAt),
    );
  }

  factory OtNoteRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OtNoteRow(
      patientId: serializer.fromJson<String>(json['patientId']),
      content: serializer.fromJson<String>(json['content']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'patientId': serializer.toJson<String>(patientId),
      'content': serializer.toJson<String>(content),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  OtNoteRow copyWith({
    String? patientId,
    String? content,
    DateTime? updatedAt,
  }) => OtNoteRow(
    patientId: patientId ?? this.patientId,
    content: content ?? this.content,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  OtNoteRow copyWithCompanion(OtNotesCompanion data) {
    return OtNoteRow(
      patientId: data.patientId.present ? data.patientId.value : this.patientId,
      content: data.content.present ? data.content.value : this.content,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OtNoteRow(')
          ..write('patientId: $patientId, ')
          ..write('content: $content, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(patientId, content, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OtNoteRow &&
          other.patientId == this.patientId &&
          other.content == this.content &&
          other.updatedAt == this.updatedAt);
}

class OtNotesCompanion extends UpdateCompanion<OtNoteRow> {
  final Value<String> patientId;
  final Value<String> content;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const OtNotesCompanion({
    this.patientId = const Value.absent(),
    this.content = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  OtNotesCompanion.insert({
    required String patientId,
    required String content,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : patientId = Value(patientId),
       content = Value(content),
       updatedAt = Value(updatedAt);
  static Insertable<OtNoteRow> custom({
    Expression<String>? patientId,
    Expression<String>? content,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (patientId != null) 'patient_id': patientId,
      if (content != null) 'content': content,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  OtNotesCompanion copyWith({
    Value<String>? patientId,
    Value<String>? content,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return OtNotesCompanion(
      patientId: patientId ?? this.patientId,
      content: content ?? this.content,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (patientId.present) {
      map['patient_id'] = Variable<String>(patientId.value);
    }
    if (content.present) {
      map['content'] = Variable<String>(content.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OtNotesCompanion(')
          ..write('patientId: $patientId, ')
          ..write('content: $content, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AppointmentsTable extends Appointments
    with TableInfo<$AppointmentsTable, AppointmentRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AppointmentsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _patientIdMeta = const VerificationMeta(
    'patientId',
  );
  @override
  late final GeneratedColumn<String> patientId = GeneratedColumn<String>(
    'patient_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _startsAtMeta = const VerificationMeta(
    'startsAt',
  );
  @override
  late final GeneratedColumn<DateTime> startsAt = GeneratedColumn<DateTime>(
    'starts_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [patientId, startsAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'appointments';
  @override
  VerificationContext validateIntegrity(
    Insertable<AppointmentRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('patient_id')) {
      context.handle(
        _patientIdMeta,
        patientId.isAcceptableOrUnknown(data['patient_id']!, _patientIdMeta),
      );
    } else if (isInserting) {
      context.missing(_patientIdMeta);
    }
    if (data.containsKey('starts_at')) {
      context.handle(
        _startsAtMeta,
        startsAt.isAcceptableOrUnknown(data['starts_at']!, _startsAtMeta),
      );
    } else if (isInserting) {
      context.missing(_startsAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {patientId};
  @override
  AppointmentRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AppointmentRow(
      patientId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}patient_id'],
      )!,
      startsAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}starts_at'],
      )!,
    );
  }

  @override
  $AppointmentsTable createAlias(String alias) {
    return $AppointmentsTable(attachedDatabase, alias);
  }
}

class AppointmentRow extends DataClass implements Insertable<AppointmentRow> {
  final String patientId;
  final DateTime startsAt;
  const AppointmentRow({required this.patientId, required this.startsAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['patient_id'] = Variable<String>(patientId);
    map['starts_at'] = Variable<DateTime>(startsAt);
    return map;
  }

  AppointmentsCompanion toCompanion(bool nullToAbsent) {
    return AppointmentsCompanion(
      patientId: Value(patientId),
      startsAt: Value(startsAt),
    );
  }

  factory AppointmentRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AppointmentRow(
      patientId: serializer.fromJson<String>(json['patientId']),
      startsAt: serializer.fromJson<DateTime>(json['startsAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'patientId': serializer.toJson<String>(patientId),
      'startsAt': serializer.toJson<DateTime>(startsAt),
    };
  }

  AppointmentRow copyWith({String? patientId, DateTime? startsAt}) =>
      AppointmentRow(
        patientId: patientId ?? this.patientId,
        startsAt: startsAt ?? this.startsAt,
      );
  AppointmentRow copyWithCompanion(AppointmentsCompanion data) {
    return AppointmentRow(
      patientId: data.patientId.present ? data.patientId.value : this.patientId,
      startsAt: data.startsAt.present ? data.startsAt.value : this.startsAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AppointmentRow(')
          ..write('patientId: $patientId, ')
          ..write('startsAt: $startsAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(patientId, startsAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AppointmentRow &&
          other.patientId == this.patientId &&
          other.startsAt == this.startsAt);
}

class AppointmentsCompanion extends UpdateCompanion<AppointmentRow> {
  final Value<String> patientId;
  final Value<DateTime> startsAt;
  final Value<int> rowid;
  const AppointmentsCompanion({
    this.patientId = const Value.absent(),
    this.startsAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AppointmentsCompanion.insert({
    required String patientId,
    required DateTime startsAt,
    this.rowid = const Value.absent(),
  }) : patientId = Value(patientId),
       startsAt = Value(startsAt);
  static Insertable<AppointmentRow> custom({
    Expression<String>? patientId,
    Expression<DateTime>? startsAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (patientId != null) 'patient_id': patientId,
      if (startsAt != null) 'starts_at': startsAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AppointmentsCompanion copyWith({
    Value<String>? patientId,
    Value<DateTime>? startsAt,
    Value<int>? rowid,
  }) {
    return AppointmentsCompanion(
      patientId: patientId ?? this.patientId,
      startsAt: startsAt ?? this.startsAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (patientId.present) {
      map['patient_id'] = Variable<String>(patientId.value);
    }
    if (startsAt.present) {
      map['starts_at'] = Variable<DateTime>(startsAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AppointmentsCompanion(')
          ..write('patientId: $patientId, ')
          ..write('startsAt: $startsAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $OtsTable extends Ots with TableInfo<$OtsTable, OtRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OtsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _patientIdMeta = const VerificationMeta(
    'patientId',
  );
  @override
  late final GeneratedColumn<String> patientId = GeneratedColumn<String>(
    'patient_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fullNameMeta = const VerificationMeta(
    'fullName',
  );
  @override
  late final GeneratedColumn<String> fullName = GeneratedColumn<String>(
    'full_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _credentialsMeta = const VerificationMeta(
    'credentials',
  );
  @override
  late final GeneratedColumn<String> credentials = GeneratedColumn<String>(
    'credentials',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _phoneMeta = const VerificationMeta('phone');
  @override
  late final GeneratedColumn<String> phone = GeneratedColumn<String>(
    'phone',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _emailMeta = const VerificationMeta('email');
  @override
  late final GeneratedColumn<String> email = GeneratedColumn<String>(
    'email',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _photoMeta = const VerificationMeta('photo');
  @override
  late final GeneratedColumn<Uint8List> photo = GeneratedColumn<Uint8List>(
    'photo',
    aliasedName,
    true,
    type: DriftSqlType.blob,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _clinicMeta = const VerificationMeta('clinic');
  @override
  late final GeneratedColumn<String> clinic = GeneratedColumn<String>(
    'clinic',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    patientId,
    fullName,
    credentials,
    phone,
    email,
    photo,
    clinic,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'ots';
  @override
  VerificationContext validateIntegrity(
    Insertable<OtRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('patient_id')) {
      context.handle(
        _patientIdMeta,
        patientId.isAcceptableOrUnknown(data['patient_id']!, _patientIdMeta),
      );
    } else if (isInserting) {
      context.missing(_patientIdMeta);
    }
    if (data.containsKey('full_name')) {
      context.handle(
        _fullNameMeta,
        fullName.isAcceptableOrUnknown(data['full_name']!, _fullNameMeta),
      );
    } else if (isInserting) {
      context.missing(_fullNameMeta);
    }
    if (data.containsKey('credentials')) {
      context.handle(
        _credentialsMeta,
        credentials.isAcceptableOrUnknown(
          data['credentials']!,
          _credentialsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_credentialsMeta);
    }
    if (data.containsKey('phone')) {
      context.handle(
        _phoneMeta,
        phone.isAcceptableOrUnknown(data['phone']!, _phoneMeta),
      );
    } else if (isInserting) {
      context.missing(_phoneMeta);
    }
    if (data.containsKey('email')) {
      context.handle(
        _emailMeta,
        email.isAcceptableOrUnknown(data['email']!, _emailMeta),
      );
    } else if (isInserting) {
      context.missing(_emailMeta);
    }
    if (data.containsKey('photo')) {
      context.handle(
        _photoMeta,
        photo.isAcceptableOrUnknown(data['photo']!, _photoMeta),
      );
    }
    if (data.containsKey('clinic')) {
      context.handle(
        _clinicMeta,
        clinic.isAcceptableOrUnknown(data['clinic']!, _clinicMeta),
      );
    } else if (isInserting) {
      context.missing(_clinicMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {patientId};
  @override
  OtRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OtRow(
      patientId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}patient_id'],
      )!,
      fullName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}full_name'],
      )!,
      credentials: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}credentials'],
      )!,
      phone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}phone'],
      )!,
      email: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}email'],
      )!,
      photo: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}photo'],
      ),
      clinic: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}clinic'],
      )!,
    );
  }

  @override
  $OtsTable createAlias(String alias) {
    return $OtsTable(attachedDatabase, alias);
  }
}

class OtRow extends DataClass implements Insertable<OtRow> {
  final String patientId;
  final String fullName;
  final String credentials;
  final String phone;
  final String email;
  final Uint8List? photo;
  final String clinic;
  const OtRow({
    required this.patientId,
    required this.fullName,
    required this.credentials,
    required this.phone,
    required this.email,
    this.photo,
    required this.clinic,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['patient_id'] = Variable<String>(patientId);
    map['full_name'] = Variable<String>(fullName);
    map['credentials'] = Variable<String>(credentials);
    map['phone'] = Variable<String>(phone);
    map['email'] = Variable<String>(email);
    if (!nullToAbsent || photo != null) {
      map['photo'] = Variable<Uint8List>(photo);
    }
    map['clinic'] = Variable<String>(clinic);
    return map;
  }

  OtsCompanion toCompanion(bool nullToAbsent) {
    return OtsCompanion(
      patientId: Value(patientId),
      fullName: Value(fullName),
      credentials: Value(credentials),
      phone: Value(phone),
      email: Value(email),
      photo: photo == null && nullToAbsent
          ? const Value.absent()
          : Value(photo),
      clinic: Value(clinic),
    );
  }

  factory OtRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OtRow(
      patientId: serializer.fromJson<String>(json['patientId']),
      fullName: serializer.fromJson<String>(json['fullName']),
      credentials: serializer.fromJson<String>(json['credentials']),
      phone: serializer.fromJson<String>(json['phone']),
      email: serializer.fromJson<String>(json['email']),
      photo: serializer.fromJson<Uint8List?>(json['photo']),
      clinic: serializer.fromJson<String>(json['clinic']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'patientId': serializer.toJson<String>(patientId),
      'fullName': serializer.toJson<String>(fullName),
      'credentials': serializer.toJson<String>(credentials),
      'phone': serializer.toJson<String>(phone),
      'email': serializer.toJson<String>(email),
      'photo': serializer.toJson<Uint8List?>(photo),
      'clinic': serializer.toJson<String>(clinic),
    };
  }

  OtRow copyWith({
    String? patientId,
    String? fullName,
    String? credentials,
    String? phone,
    String? email,
    Value<Uint8List?> photo = const Value.absent(),
    String? clinic,
  }) => OtRow(
    patientId: patientId ?? this.patientId,
    fullName: fullName ?? this.fullName,
    credentials: credentials ?? this.credentials,
    phone: phone ?? this.phone,
    email: email ?? this.email,
    photo: photo.present ? photo.value : this.photo,
    clinic: clinic ?? this.clinic,
  );
  OtRow copyWithCompanion(OtsCompanion data) {
    return OtRow(
      patientId: data.patientId.present ? data.patientId.value : this.patientId,
      fullName: data.fullName.present ? data.fullName.value : this.fullName,
      credentials: data.credentials.present
          ? data.credentials.value
          : this.credentials,
      phone: data.phone.present ? data.phone.value : this.phone,
      email: data.email.present ? data.email.value : this.email,
      photo: data.photo.present ? data.photo.value : this.photo,
      clinic: data.clinic.present ? data.clinic.value : this.clinic,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OtRow(')
          ..write('patientId: $patientId, ')
          ..write('fullName: $fullName, ')
          ..write('credentials: $credentials, ')
          ..write('phone: $phone, ')
          ..write('email: $email, ')
          ..write('photo: $photo, ')
          ..write('clinic: $clinic')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    patientId,
    fullName,
    credentials,
    phone,
    email,
    $driftBlobEquality.hash(photo),
    clinic,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OtRow &&
          other.patientId == this.patientId &&
          other.fullName == this.fullName &&
          other.credentials == this.credentials &&
          other.phone == this.phone &&
          other.email == this.email &&
          $driftBlobEquality.equals(other.photo, this.photo) &&
          other.clinic == this.clinic);
}

class OtsCompanion extends UpdateCompanion<OtRow> {
  final Value<String> patientId;
  final Value<String> fullName;
  final Value<String> credentials;
  final Value<String> phone;
  final Value<String> email;
  final Value<Uint8List?> photo;
  final Value<String> clinic;
  final Value<int> rowid;
  const OtsCompanion({
    this.patientId = const Value.absent(),
    this.fullName = const Value.absent(),
    this.credentials = const Value.absent(),
    this.phone = const Value.absent(),
    this.email = const Value.absent(),
    this.photo = const Value.absent(),
    this.clinic = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  OtsCompanion.insert({
    required String patientId,
    required String fullName,
    required String credentials,
    required String phone,
    required String email,
    this.photo = const Value.absent(),
    required String clinic,
    this.rowid = const Value.absent(),
  }) : patientId = Value(patientId),
       fullName = Value(fullName),
       credentials = Value(credentials),
       phone = Value(phone),
       email = Value(email),
       clinic = Value(clinic);
  static Insertable<OtRow> custom({
    Expression<String>? patientId,
    Expression<String>? fullName,
    Expression<String>? credentials,
    Expression<String>? phone,
    Expression<String>? email,
    Expression<Uint8List>? photo,
    Expression<String>? clinic,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (patientId != null) 'patient_id': patientId,
      if (fullName != null) 'full_name': fullName,
      if (credentials != null) 'credentials': credentials,
      if (phone != null) 'phone': phone,
      if (email != null) 'email': email,
      if (photo != null) 'photo': photo,
      if (clinic != null) 'clinic': clinic,
      if (rowid != null) 'rowid': rowid,
    });
  }

  OtsCompanion copyWith({
    Value<String>? patientId,
    Value<String>? fullName,
    Value<String>? credentials,
    Value<String>? phone,
    Value<String>? email,
    Value<Uint8List?>? photo,
    Value<String>? clinic,
    Value<int>? rowid,
  }) {
    return OtsCompanion(
      patientId: patientId ?? this.patientId,
      fullName: fullName ?? this.fullName,
      credentials: credentials ?? this.credentials,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      photo: photo ?? this.photo,
      clinic: clinic ?? this.clinic,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (patientId.present) {
      map['patient_id'] = Variable<String>(patientId.value);
    }
    if (fullName.present) {
      map['full_name'] = Variable<String>(fullName.value);
    }
    if (credentials.present) {
      map['credentials'] = Variable<String>(credentials.value);
    }
    if (phone.present) {
      map['phone'] = Variable<String>(phone.value);
    }
    if (email.present) {
      map['email'] = Variable<String>(email.value);
    }
    if (photo.present) {
      map['photo'] = Variable<Uint8List>(photo.value);
    }
    if (clinic.present) {
      map['clinic'] = Variable<String>(clinic.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OtsCompanion(')
          ..write('patientId: $patientId, ')
          ..write('fullName: $fullName, ')
          ..write('credentials: $credentials, ')
          ..write('phone: $phone, ')
          ..write('email: $email, ')
          ..write('photo: $photo, ')
          ..write('clinic: $clinic, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $OutboxTable extends Outbox with TableInfo<$OutboxTable, OutboxRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OutboxTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _runIdMeta = const VerificationMeta('runId');
  @override
  late final GeneratedColumn<String> runId = GeneratedColumn<String>(
    'run_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES exercise_runs (id)',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [runId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'outbox';
  @override
  VerificationContext validateIntegrity(
    Insertable<OutboxRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('run_id')) {
      context.handle(
        _runIdMeta,
        runId.isAcceptableOrUnknown(data['run_id']!, _runIdMeta),
      );
    } else if (isInserting) {
      context.missing(_runIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {runId};
  @override
  OutboxRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OutboxRow(
      runId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}run_id'],
      )!,
    );
  }

  @override
  $OutboxTable createAlias(String alias) {
    return $OutboxTable(attachedDatabase, alias);
  }
}

class OutboxRow extends DataClass implements Insertable<OutboxRow> {
  final String runId;
  const OutboxRow({required this.runId});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['run_id'] = Variable<String>(runId);
    return map;
  }

  OutboxCompanion toCompanion(bool nullToAbsent) {
    return OutboxCompanion(runId: Value(runId));
  }

  factory OutboxRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OutboxRow(runId: serializer.fromJson<String>(json['runId']));
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{'runId': serializer.toJson<String>(runId)};
  }

  OutboxRow copyWith({String? runId}) => OutboxRow(runId: runId ?? this.runId);
  OutboxRow copyWithCompanion(OutboxCompanion data) {
    return OutboxRow(runId: data.runId.present ? data.runId.value : this.runId);
  }

  @override
  String toString() {
    return (StringBuffer('OutboxRow(')
          ..write('runId: $runId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => runId.hashCode;
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OutboxRow && other.runId == this.runId);
}

class OutboxCompanion extends UpdateCompanion<OutboxRow> {
  final Value<String> runId;
  final Value<int> rowid;
  const OutboxCompanion({
    this.runId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  OutboxCompanion.insert({
    required String runId,
    this.rowid = const Value.absent(),
  }) : runId = Value(runId);
  static Insertable<OutboxRow> custom({
    Expression<String>? runId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (runId != null) 'run_id': runId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  OutboxCompanion copyWith({Value<String>? runId, Value<int>? rowid}) {
    return OutboxCompanion(
      runId: runId ?? this.runId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (runId.present) {
      map['run_id'] = Variable<String>(runId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OutboxCompanion(')
          ..write('runId: $runId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$HandsDatabase extends GeneratedDatabase {
  _$HandsDatabase(QueryExecutor e) : super(e);
  $HandsDatabaseManager get managers => $HandsDatabaseManager(this);
  late final $PatientsTable patients = $PatientsTable(this);
  late final $SessionsTable sessions = $SessionsTable(this);
  late final $ExerciseRunsTable exerciseRuns = $ExerciseRunsTable(this);
  late final $TrialsTable trials = $TrialsTable(this);
  late final $PausesTable pauses = $PausesTable(this);
  late final $ActionsTable actions = $ActionsTable(this);
  late final $TouchSamplesTable touchSamples = $TouchSamplesTable(this);
  late final $PatientProfilesTable patientProfiles = $PatientProfilesTable(
    this,
  );
  late final $PlanVersionsTable planVersions = $PlanVersionsTable(this);
  late final $PlanItemsTable planItems = $PlanItemsTable(this);
  late final $OtNotesTable otNotes = $OtNotesTable(this);
  late final $AppointmentsTable appointments = $AppointmentsTable(this);
  late final $OtsTable ots = $OtsTable(this);
  late final $OutboxTable outbox = $OutboxTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    patients,
    sessions,
    exerciseRuns,
    trials,
    pauses,
    actions,
    touchSamples,
    patientProfiles,
    planVersions,
    planItems,
    otNotes,
    appointments,
    ots,
    outbox,
  ];
  @override
  DriftDatabaseOptions get options =>
      const DriftDatabaseOptions(storeDateTimeAsText: true);
}

typedef $$PatientsTableCreateCompanionBuilder = PatientsCompanion Function({
  required String id,
  required DateTime createdAt,
  Value<String?> plusOnePlayedOn,
  Value<int> rowid,
});
typedef $$PatientsTableUpdateCompanionBuilder = PatientsCompanion Function({
  Value<String> id,
  Value<DateTime> createdAt,
  Value<String?> plusOnePlayedOn,
  Value<int> rowid,
});

final class $$PatientsTableReferences
    extends BaseReferences<_$HandsDatabase, $PatientsTable, PatientRow> {
  $$PatientsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$SessionsTable, List<SessionRow>>
  _sessionsRefsTable(_$HandsDatabase db) => MultiTypedResultKey.fromTable(
    db.sessions,
    aliasName: 'patients__id__sessions__patient_id',
  );

  $$SessionsTableProcessedTableManager get sessionsRefs {
    final manager = $$SessionsTableTableManager(
      $_db,
      $_db.sessions,
    ).filter((f) => f.patientId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_sessionsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$PatientProfilesTable, List<PatientProfileRow>>
  _patientProfilesRefsTable(_$HandsDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.patientProfiles,
        aliasName: 'patients__id__patient_profiles__patient_id',
      );

  $$PatientProfilesTableProcessedTableManager get patientProfilesRefs {
    final manager = $$PatientProfilesTableTableManager(
      $_db,
      $_db.patientProfiles,
    ).filter((f) => f.patientId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _patientProfilesRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$PatientsTableFilterComposer
    extends Composer<_$HandsDatabase, $PatientsTable> {
  $$PatientsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get plusOnePlayedOn => $composableBuilder(
    column: $table.plusOnePlayedOn,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> sessionsRefs(
    Expression<bool> Function($$SessionsTableFilterComposer f) f,
  ) {
    final $$SessionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.patientId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionsTableFilterComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> patientProfilesRefs(
    Expression<bool> Function($$PatientProfilesTableFilterComposer f) f,
  ) {
    final $$PatientProfilesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.patientProfiles,
      getReferencedColumn: (t) => t.patientId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PatientProfilesTableFilterComposer(
            $db: $db,
            $table: $db.patientProfiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$PatientsTableOrderingComposer
    extends Composer<_$HandsDatabase, $PatientsTable> {
  $$PatientsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get plusOnePlayedOn => $composableBuilder(
    column: $table.plusOnePlayedOn,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PatientsTableAnnotationComposer
    extends Composer<_$HandsDatabase, $PatientsTable> {
  $$PatientsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get plusOnePlayedOn => $composableBuilder(
    column: $table.plusOnePlayedOn,
    builder: (column) => column,
  );

  Expression<T> sessionsRefs<T extends Object>(
    Expression<T> Function($$SessionsTableAnnotationComposer a) f,
  ) {
    final $$SessionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.patientId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionsTableAnnotationComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> patientProfilesRefs<T extends Object>(
    Expression<T> Function($$PatientProfilesTableAnnotationComposer a) f,
  ) {
    final $$PatientProfilesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.patientProfiles,
      getReferencedColumn: (t) => t.patientId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PatientProfilesTableAnnotationComposer(
            $db: $db,
            $table: $db.patientProfiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$PatientsTableTableManager
    extends
        RootTableManager<
          _$HandsDatabase,
          $PatientsTable,
          PatientRow,
          $$PatientsTableFilterComposer,
          $$PatientsTableOrderingComposer,
          $$PatientsTableAnnotationComposer,
          $$PatientsTableCreateCompanionBuilder,
          $$PatientsTableUpdateCompanionBuilder,
          (PatientRow, $$PatientsTableReferences),
          PatientRow,
          PrefetchHooks Function({bool sessionsRefs, bool patientProfilesRefs})
        > {
  $$PatientsTableTableManager(_$HandsDatabase db, $PatientsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PatientsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PatientsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PatientsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<String?> plusOnePlayedOn = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PatientsCompanion(
                id: id,
                createdAt: createdAt,
                plusOnePlayedOn: plusOnePlayedOn,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required DateTime createdAt,
                Value<String?> plusOnePlayedOn = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PatientsCompanion.insert(
                id: id,
                createdAt: createdAt,
                plusOnePlayedOn: plusOnePlayedOn,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PatientsTable, PatientRow>(table),
                  $$PatientsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({sessionsRefs = false, patientProfilesRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (sessionsRefs) db.sessions,
                    if (patientProfilesRefs) db.patientProfiles,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (sessionsRefs)
                        await $_getPrefetchedDataByColumns<
                          PatientRow,
                          $PatientsTable,
                          SessionRow,
                          $SessionsTable
                        >(
                          currentTable: table,
                          referencedTable: $$PatientsTableReferences
                              ._sessionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$PatientsTableReferences(
                                db,
                                table,
                                p0,
                              ).sessionsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'patient_id',
                          typedResults: items,
                        ),
                      if (patientProfilesRefs)
                        await $_getPrefetchedDataByColumns<
                          PatientRow,
                          $PatientsTable,
                          PatientProfileRow,
                          $PatientProfilesTable
                        >(
                          currentTable: table,
                          referencedTable: $$PatientsTableReferences
                              ._patientProfilesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$PatientsTableReferences(
                                db,
                                table,
                                p0,
                              ).patientProfilesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'patient_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$PatientsTableProcessedTableManager =
    ProcessedTableManager<
      _$HandsDatabase,
      $PatientsTable,
      PatientRow,
      $$PatientsTableFilterComposer,
      $$PatientsTableOrderingComposer,
      $$PatientsTableAnnotationComposer,
      $$PatientsTableCreateCompanionBuilder,
      $$PatientsTableUpdateCompanionBuilder,
      (PatientRow, $$PatientsTableReferences),
      PatientRow,
      PrefetchHooks Function({bool sessionsRefs, bool patientProfilesRefs})
    >;
typedef $$SessionsTableCreateCompanionBuilder = SessionsCompanion Function({
  required String id,
  required String patientId,
  required DateTime startedAt,
  Value<DateTime?> endedAt,
  Value<int> rowid,
});
typedef $$SessionsTableUpdateCompanionBuilder = SessionsCompanion Function({
  Value<String> id,
  Value<String> patientId,
  Value<DateTime> startedAt,
  Value<DateTime?> endedAt,
  Value<int> rowid,
});

final class $$SessionsTableReferences
    extends BaseReferences<_$HandsDatabase, $SessionsTable, SessionRow> {
  $$SessionsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $PatientsTable _patientIdTable(_$HandsDatabase db) =>
      db.patients.createAlias('sessions__patient_id__patients__id');

  $$PatientsTableProcessedTableManager get patientId {
    final $_column = $_itemColumn<String>('patient_id')!;

    final manager = $$PatientsTableTableManager(
      $_db,
      $_db.patients,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_patientIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$ExerciseRunsTable, List<ExerciseRunRow>>
  _exerciseRunsRefsTable(_$HandsDatabase db) => MultiTypedResultKey.fromTable(
    db.exerciseRuns,
    aliasName: 'sessions__id__exercise_runs__session_id',
  );

  $$ExerciseRunsTableProcessedTableManager get exerciseRunsRefs {
    final manager = $$ExerciseRunsTableTableManager(
      $_db,
      $_db.exerciseRuns,
    ).filter((f) => f.sessionId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_exerciseRunsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$SessionsTableFilterComposer
    extends Composer<_$HandsDatabase, $SessionsTable> {
  $$SessionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get endedAt => $composableBuilder(
    column: $table.endedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$PatientsTableFilterComposer get patientId {
    final $$PatientsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.patientId,
      referencedTable: $db.patients,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PatientsTableFilterComposer(
            $db: $db,
            $table: $db.patients,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> exerciseRunsRefs(
    Expression<bool> Function($$ExerciseRunsTableFilterComposer f) f,
  ) {
    final $$ExerciseRunsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.exerciseRuns,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ExerciseRunsTableFilterComposer(
            $db: $db,
            $table: $db.exerciseRuns,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SessionsTableOrderingComposer
    extends Composer<_$HandsDatabase, $SessionsTable> {
  $$SessionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get endedAt => $composableBuilder(
    column: $table.endedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$PatientsTableOrderingComposer get patientId {
    final $$PatientsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.patientId,
      referencedTable: $db.patients,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PatientsTableOrderingComposer(
            $db: $db,
            $table: $db.patients,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SessionsTableAnnotationComposer
    extends Composer<_$HandsDatabase, $SessionsTable> {
  $$SessionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get endedAt =>
      $composableBuilder(column: $table.endedAt, builder: (column) => column);

  $$PatientsTableAnnotationComposer get patientId {
    final $$PatientsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.patientId,
      referencedTable: $db.patients,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PatientsTableAnnotationComposer(
            $db: $db,
            $table: $db.patients,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> exerciseRunsRefs<T extends Object>(
    Expression<T> Function($$ExerciseRunsTableAnnotationComposer a) f,
  ) {
    final $$ExerciseRunsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.exerciseRuns,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ExerciseRunsTableAnnotationComposer(
            $db: $db,
            $table: $db.exerciseRuns,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SessionsTableTableManager
    extends
        RootTableManager<
          _$HandsDatabase,
          $SessionsTable,
          SessionRow,
          $$SessionsTableFilterComposer,
          $$SessionsTableOrderingComposer,
          $$SessionsTableAnnotationComposer,
          $$SessionsTableCreateCompanionBuilder,
          $$SessionsTableUpdateCompanionBuilder,
          (SessionRow, $$SessionsTableReferences),
          SessionRow,
          PrefetchHooks Function({bool patientId, bool exerciseRunsRefs})
        > {
  $$SessionsTableTableManager(_$HandsDatabase db, $SessionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SessionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SessionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SessionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> patientId = const Value.absent(),
                Value<DateTime> startedAt = const Value.absent(),
                Value<DateTime?> endedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SessionsCompanion(
                id: id,
                patientId: patientId,
                startedAt: startedAt,
                endedAt: endedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String patientId,
                required DateTime startedAt,
                Value<DateTime?> endedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SessionsCompanion.insert(
                id: id,
                patientId: patientId,
                startedAt: startedAt,
                endedAt: endedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SessionsTable, SessionRow>(table),
                  $$SessionsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({patientId = false, exerciseRunsRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (exerciseRunsRefs) db.exerciseRuns,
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
                        if (patientId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.patientId,
                            referencedTable: $$SessionsTableReferences
                                ._patientIdTable(db),
                            referencedColumn: $$SessionsTableReferences
                                ._patientIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (exerciseRunsRefs)
                        await $_getPrefetchedDataByColumns<
                          SessionRow,
                          $SessionsTable,
                          ExerciseRunRow,
                          $ExerciseRunsTable
                        >(
                          currentTable: table,
                          referencedTable: $$SessionsTableReferences
                              ._exerciseRunsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$SessionsTableReferences(
                                db,
                                table,
                                p0,
                              ).exerciseRunsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'session_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$SessionsTableProcessedTableManager =
    ProcessedTableManager<
      _$HandsDatabase,
      $SessionsTable,
      SessionRow,
      $$SessionsTableFilterComposer,
      $$SessionsTableOrderingComposer,
      $$SessionsTableAnnotationComposer,
      $$SessionsTableCreateCompanionBuilder,
      $$SessionsTableUpdateCompanionBuilder,
      (SessionRow, $$SessionsTableReferences),
      SessionRow,
      PrefetchHooks Function({bool patientId, bool exerciseRunsRefs})
    >;
typedef $$ExerciseRunsTableCreateCompanionBuilder =
    ExerciseRunsCompanion Function({
      required String id,
      required String sessionId,
      required String exercise,
      required int difficultyLevel,
      required int balloonCount,
      required double areaWidth,
      required double areaHeight,
      required DateTime startedAt,
      Value<DateTime?> endedAt,
      Value<RunOutcome?> outcome,
      Value<int> rowid,
    });
typedef $$ExerciseRunsTableUpdateCompanionBuilder =
    ExerciseRunsCompanion Function({
      Value<String> id,
      Value<String> sessionId,
      Value<String> exercise,
      Value<int> difficultyLevel,
      Value<int> balloonCount,
      Value<double> areaWidth,
      Value<double> areaHeight,
      Value<DateTime> startedAt,
      Value<DateTime?> endedAt,
      Value<RunOutcome?> outcome,
      Value<int> rowid,
    });

final class $$ExerciseRunsTableReferences
    extends
        BaseReferences<_$HandsDatabase, $ExerciseRunsTable, ExerciseRunRow> {
  $$ExerciseRunsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $SessionsTable _sessionIdTable(_$HandsDatabase db) =>
      db.sessions.createAlias('exercise_runs__session_id__sessions__id');

  $$SessionsTableProcessedTableManager get sessionId {
    final $_column = $_itemColumn<String>('session_id')!;

    final manager = $$SessionsTableTableManager(
      $_db,
      $_db.sessions,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_sessionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$TrialsTable, List<TrialRow>> _trialsRefsTable(
    _$HandsDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.trials,
    aliasName: 'exercise_runs__id__trials__exercise_run_id',
  );

  $$TrialsTableProcessedTableManager get trialsRefs {
    final manager = $$TrialsTableTableManager(
      $_db,
      $_db.trials,
    ).filter((f) => f.exerciseRunId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_trialsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$PausesTable, List<PauseRow>> _pausesRefsTable(
    _$HandsDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.pauses,
    aliasName: 'exercise_runs__id__pauses__exercise_run_id',
  );

  $$PausesTableProcessedTableManager get pausesRefs {
    final manager = $$PausesTableTableManager(
      $_db,
      $_db.pauses,
    ).filter((f) => f.exerciseRunId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_pausesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$OutboxTable, List<OutboxRow>> _outboxRefsTable(
    _$HandsDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.outbox,
    aliasName: 'exercise_runs__id__outbox__run_id',
  );

  $$OutboxTableProcessedTableManager get outboxRefs {
    final manager = $$OutboxTableTableManager(
      $_db,
      $_db.outbox,
    ).filter((f) => f.runId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_outboxRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$ExerciseRunsTableFilterComposer
    extends Composer<_$HandsDatabase, $ExerciseRunsTable> {
  $$ExerciseRunsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get exercise => $composableBuilder(
    column: $table.exercise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get difficultyLevel => $composableBuilder(
    column: $table.difficultyLevel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get balloonCount => $composableBuilder(
    column: $table.balloonCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get areaWidth => $composableBuilder(
    column: $table.areaWidth,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get areaHeight => $composableBuilder(
    column: $table.areaHeight,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get endedAt => $composableBuilder(
    column: $table.endedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<RunOutcome?, RunOutcome, String> get outcome =>
      $composableBuilder(
        column: $table.outcome,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  $$SessionsTableFilterComposer get sessionId {
    final $$SessionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionsTableFilterComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> trialsRefs(
    Expression<bool> Function($$TrialsTableFilterComposer f) f,
  ) {
    final $$TrialsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.trials,
      getReferencedColumn: (t) => t.exerciseRunId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TrialsTableFilterComposer(
            $db: $db,
            $table: $db.trials,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> pausesRefs(
    Expression<bool> Function($$PausesTableFilterComposer f) f,
  ) {
    final $$PausesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.pauses,
      getReferencedColumn: (t) => t.exerciseRunId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PausesTableFilterComposer(
            $db: $db,
            $table: $db.pauses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> outboxRefs(
    Expression<bool> Function($$OutboxTableFilterComposer f) f,
  ) {
    final $$OutboxTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.outbox,
      getReferencedColumn: (t) => t.runId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$OutboxTableFilterComposer(
            $db: $db,
            $table: $db.outbox,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ExerciseRunsTableOrderingComposer
    extends Composer<_$HandsDatabase, $ExerciseRunsTable> {
  $$ExerciseRunsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get exercise => $composableBuilder(
    column: $table.exercise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get difficultyLevel => $composableBuilder(
    column: $table.difficultyLevel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get balloonCount => $composableBuilder(
    column: $table.balloonCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get areaWidth => $composableBuilder(
    column: $table.areaWidth,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get areaHeight => $composableBuilder(
    column: $table.areaHeight,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get endedAt => $composableBuilder(
    column: $table.endedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get outcome => $composableBuilder(
    column: $table.outcome,
    builder: (column) => ColumnOrderings(column),
  );

  $$SessionsTableOrderingComposer get sessionId {
    final $$SessionsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionsTableOrderingComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ExerciseRunsTableAnnotationComposer
    extends Composer<_$HandsDatabase, $ExerciseRunsTable> {
  $$ExerciseRunsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get exercise =>
      $composableBuilder(column: $table.exercise, builder: (column) => column);

  GeneratedColumn<int> get difficultyLevel => $composableBuilder(
    column: $table.difficultyLevel,
    builder: (column) => column,
  );

  GeneratedColumn<int> get balloonCount => $composableBuilder(
    column: $table.balloonCount,
    builder: (column) => column,
  );

  GeneratedColumn<double> get areaWidth =>
      $composableBuilder(column: $table.areaWidth, builder: (column) => column);

  GeneratedColumn<double> get areaHeight => $composableBuilder(
    column: $table.areaHeight,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get endedAt =>
      $composableBuilder(column: $table.endedAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<RunOutcome?, String> get outcome =>
      $composableBuilder(column: $table.outcome, builder: (column) => column);

  $$SessionsTableAnnotationComposer get sessionId {
    final $$SessionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionsTableAnnotationComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> trialsRefs<T extends Object>(
    Expression<T> Function($$TrialsTableAnnotationComposer a) f,
  ) {
    final $$TrialsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.trials,
      getReferencedColumn: (t) => t.exerciseRunId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TrialsTableAnnotationComposer(
            $db: $db,
            $table: $db.trials,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> pausesRefs<T extends Object>(
    Expression<T> Function($$PausesTableAnnotationComposer a) f,
  ) {
    final $$PausesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.pauses,
      getReferencedColumn: (t) => t.exerciseRunId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PausesTableAnnotationComposer(
            $db: $db,
            $table: $db.pauses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> outboxRefs<T extends Object>(
    Expression<T> Function($$OutboxTableAnnotationComposer a) f,
  ) {
    final $$OutboxTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.outbox,
      getReferencedColumn: (t) => t.runId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$OutboxTableAnnotationComposer(
            $db: $db,
            $table: $db.outbox,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ExerciseRunsTableTableManager
    extends
        RootTableManager<
          _$HandsDatabase,
          $ExerciseRunsTable,
          ExerciseRunRow,
          $$ExerciseRunsTableFilterComposer,
          $$ExerciseRunsTableOrderingComposer,
          $$ExerciseRunsTableAnnotationComposer,
          $$ExerciseRunsTableCreateCompanionBuilder,
          $$ExerciseRunsTableUpdateCompanionBuilder,
          (ExerciseRunRow, $$ExerciseRunsTableReferences),
          ExerciseRunRow,
          PrefetchHooks Function({
            bool sessionId,
            bool trialsRefs,
            bool pausesRefs,
            bool outboxRefs,
          })
        > {
  $$ExerciseRunsTableTableManager(_$HandsDatabase db, $ExerciseRunsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ExerciseRunsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ExerciseRunsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ExerciseRunsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> sessionId = const Value.absent(),
                Value<String> exercise = const Value.absent(),
                Value<int> difficultyLevel = const Value.absent(),
                Value<int> balloonCount = const Value.absent(),
                Value<double> areaWidth = const Value.absent(),
                Value<double> areaHeight = const Value.absent(),
                Value<DateTime> startedAt = const Value.absent(),
                Value<DateTime?> endedAt = const Value.absent(),
                Value<RunOutcome?> outcome = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ExerciseRunsCompanion(
                id: id,
                sessionId: sessionId,
                exercise: exercise,
                difficultyLevel: difficultyLevel,
                balloonCount: balloonCount,
                areaWidth: areaWidth,
                areaHeight: areaHeight,
                startedAt: startedAt,
                endedAt: endedAt,
                outcome: outcome,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String sessionId,
                required String exercise,
                required int difficultyLevel,
                required int balloonCount,
                required double areaWidth,
                required double areaHeight,
                required DateTime startedAt,
                Value<DateTime?> endedAt = const Value.absent(),
                Value<RunOutcome?> outcome = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ExerciseRunsCompanion.insert(
                id: id,
                sessionId: sessionId,
                exercise: exercise,
                difficultyLevel: difficultyLevel,
                balloonCount: balloonCount,
                areaWidth: areaWidth,
                areaHeight: areaHeight,
                startedAt: startedAt,
                endedAt: endedAt,
                outcome: outcome,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ExerciseRunsTable, ExerciseRunRow>(table),
                  $$ExerciseRunsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                sessionId = false,
                trialsRefs = false,
                pausesRefs = false,
                outboxRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (trialsRefs) db.trials,
                    if (pausesRefs) db.pauses,
                    if (outboxRefs) db.outbox,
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
                        if (sessionId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.sessionId,
                            referencedTable: $$ExerciseRunsTableReferences
                                ._sessionIdTable(db),
                            referencedColumn: $$ExerciseRunsTableReferences
                                ._sessionIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (trialsRefs)
                        await $_getPrefetchedDataByColumns<
                          ExerciseRunRow,
                          $ExerciseRunsTable,
                          TrialRow,
                          $TrialsTable
                        >(
                          currentTable: table,
                          referencedTable: $$ExerciseRunsTableReferences
                              ._trialsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ExerciseRunsTableReferences(
                                db,
                                table,
                                p0,
                              ).trialsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'exercise_run_id',
                          typedResults: items,
                        ),
                      if (pausesRefs)
                        await $_getPrefetchedDataByColumns<
                          ExerciseRunRow,
                          $ExerciseRunsTable,
                          PauseRow,
                          $PausesTable
                        >(
                          currentTable: table,
                          referencedTable: $$ExerciseRunsTableReferences
                              ._pausesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ExerciseRunsTableReferences(
                                db,
                                table,
                                p0,
                              ).pausesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'exercise_run_id',
                          typedResults: items,
                        ),
                      if (outboxRefs)
                        await $_getPrefetchedDataByColumns<
                          ExerciseRunRow,
                          $ExerciseRunsTable,
                          OutboxRow,
                          $OutboxTable
                        >(
                          currentTable: table,
                          referencedTable: $$ExerciseRunsTableReferences
                              ._outboxRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ExerciseRunsTableReferences(
                                db,
                                table,
                                p0,
                              ).outboxRefs,
                          currentColumn: 'id',
                          referencedColumn: 'run_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$ExerciseRunsTableProcessedTableManager =
    ProcessedTableManager<
      _$HandsDatabase,
      $ExerciseRunsTable,
      ExerciseRunRow,
      $$ExerciseRunsTableFilterComposer,
      $$ExerciseRunsTableOrderingComposer,
      $$ExerciseRunsTableAnnotationComposer,
      $$ExerciseRunsTableCreateCompanionBuilder,
      $$ExerciseRunsTableUpdateCompanionBuilder,
      (ExerciseRunRow, $$ExerciseRunsTableReferences),
      ExerciseRunRow,
      PrefetchHooks Function({
        bool sessionId,
        bool trialsRefs,
        bool pausesRefs,
        bool outboxRefs,
      })
    >;
typedef $$TrialsTableCreateCompanionBuilder = TrialsCompanion Function({
  required String id,
  required String exerciseRunId,
  required int number,
  required double centerX,
  required double centerY,
  required double bodyWidth,
  required double bodyHeight,
  required int zone,
  required DateTime presentedAt,
  Value<DateTime?> completedAt,
  required TrialStatus status,
  Value<int> rowid,
});
typedef $$TrialsTableUpdateCompanionBuilder = TrialsCompanion Function({
  Value<String> id,
  Value<String> exerciseRunId,
  Value<int> number,
  Value<double> centerX,
  Value<double> centerY,
  Value<double> bodyWidth,
  Value<double> bodyHeight,
  Value<int> zone,
  Value<DateTime> presentedAt,
  Value<DateTime?> completedAt,
  Value<TrialStatus> status,
  Value<int> rowid,
});

final class $$TrialsTableReferences
    extends BaseReferences<_$HandsDatabase, $TrialsTable, TrialRow> {
  $$TrialsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ExerciseRunsTable _exerciseRunIdTable(_$HandsDatabase db) =>
      db.exerciseRuns.createAlias('trials__exercise_run_id__exercise_runs__id');

  $$ExerciseRunsTableProcessedTableManager get exerciseRunId {
    final $_column = $_itemColumn<String>('exercise_run_id')!;

    final manager = $$ExerciseRunsTableTableManager(
      $_db,
      $_db.exerciseRuns,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_exerciseRunIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$ActionsTable, List<ActionRow>> _actionsRefsTable(
    _$HandsDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.actions,
    aliasName: 'trials__id__actions__trial_id',
  );

  $$ActionsTableProcessedTableManager get actionsRefs {
    final manager = $$ActionsTableTableManager(
      $_db,
      $_db.actions,
    ).filter((f) => f.trialId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_actionsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$TrialsTableFilterComposer
    extends Composer<_$HandsDatabase, $TrialsTable> {
  $$TrialsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get number => $composableBuilder(
    column: $table.number,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get centerX => $composableBuilder(
    column: $table.centerX,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get centerY => $composableBuilder(
    column: $table.centerY,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get bodyWidth => $composableBuilder(
    column: $table.bodyWidth,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get bodyHeight => $composableBuilder(
    column: $table.bodyHeight,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get zone => $composableBuilder(
    column: $table.zone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get presentedAt => $composableBuilder(
    column: $table.presentedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<TrialStatus, TrialStatus, String> get status =>
      $composableBuilder(
        column: $table.status,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  $$ExerciseRunsTableFilterComposer get exerciseRunId {
    final $$ExerciseRunsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.exerciseRunId,
      referencedTable: $db.exerciseRuns,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ExerciseRunsTableFilterComposer(
            $db: $db,
            $table: $db.exerciseRuns,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> actionsRefs(
    Expression<bool> Function($$ActionsTableFilterComposer f) f,
  ) {
    final $$ActionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.actions,
      getReferencedColumn: (t) => t.trialId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ActionsTableFilterComposer(
            $db: $db,
            $table: $db.actions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$TrialsTableOrderingComposer
    extends Composer<_$HandsDatabase, $TrialsTable> {
  $$TrialsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get number => $composableBuilder(
    column: $table.number,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get centerX => $composableBuilder(
    column: $table.centerX,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get centerY => $composableBuilder(
    column: $table.centerY,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get bodyWidth => $composableBuilder(
    column: $table.bodyWidth,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get bodyHeight => $composableBuilder(
    column: $table.bodyHeight,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get zone => $composableBuilder(
    column: $table.zone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get presentedAt => $composableBuilder(
    column: $table.presentedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  $$ExerciseRunsTableOrderingComposer get exerciseRunId {
    final $$ExerciseRunsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.exerciseRunId,
      referencedTable: $db.exerciseRuns,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ExerciseRunsTableOrderingComposer(
            $db: $db,
            $table: $db.exerciseRuns,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TrialsTableAnnotationComposer
    extends Composer<_$HandsDatabase, $TrialsTable> {
  $$TrialsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get number =>
      $composableBuilder(column: $table.number, builder: (column) => column);

  GeneratedColumn<double> get centerX =>
      $composableBuilder(column: $table.centerX, builder: (column) => column);

  GeneratedColumn<double> get centerY =>
      $composableBuilder(column: $table.centerY, builder: (column) => column);

  GeneratedColumn<double> get bodyWidth =>
      $composableBuilder(column: $table.bodyWidth, builder: (column) => column);

  GeneratedColumn<double> get bodyHeight => $composableBuilder(
    column: $table.bodyHeight,
    builder: (column) => column,
  );

  GeneratedColumn<int> get zone =>
      $composableBuilder(column: $table.zone, builder: (column) => column);

  GeneratedColumn<DateTime> get presentedAt => $composableBuilder(
    column: $table.presentedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<TrialStatus, String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  $$ExerciseRunsTableAnnotationComposer get exerciseRunId {
    final $$ExerciseRunsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.exerciseRunId,
      referencedTable: $db.exerciseRuns,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ExerciseRunsTableAnnotationComposer(
            $db: $db,
            $table: $db.exerciseRuns,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> actionsRefs<T extends Object>(
    Expression<T> Function($$ActionsTableAnnotationComposer a) f,
  ) {
    final $$ActionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.actions,
      getReferencedColumn: (t) => t.trialId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ActionsTableAnnotationComposer(
            $db: $db,
            $table: $db.actions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$TrialsTableTableManager
    extends
        RootTableManager<
          _$HandsDatabase,
          $TrialsTable,
          TrialRow,
          $$TrialsTableFilterComposer,
          $$TrialsTableOrderingComposer,
          $$TrialsTableAnnotationComposer,
          $$TrialsTableCreateCompanionBuilder,
          $$TrialsTableUpdateCompanionBuilder,
          (TrialRow, $$TrialsTableReferences),
          TrialRow,
          PrefetchHooks Function({bool exerciseRunId, bool actionsRefs})
        > {
  $$TrialsTableTableManager(_$HandsDatabase db, $TrialsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TrialsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TrialsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TrialsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> exerciseRunId = const Value.absent(),
                Value<int> number = const Value.absent(),
                Value<double> centerX = const Value.absent(),
                Value<double> centerY = const Value.absent(),
                Value<double> bodyWidth = const Value.absent(),
                Value<double> bodyHeight = const Value.absent(),
                Value<int> zone = const Value.absent(),
                Value<DateTime> presentedAt = const Value.absent(),
                Value<DateTime?> completedAt = const Value.absent(),
                Value<TrialStatus> status = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TrialsCompanion(
                id: id,
                exerciseRunId: exerciseRunId,
                number: number,
                centerX: centerX,
                centerY: centerY,
                bodyWidth: bodyWidth,
                bodyHeight: bodyHeight,
                zone: zone,
                presentedAt: presentedAt,
                completedAt: completedAt,
                status: status,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String exerciseRunId,
                required int number,
                required double centerX,
                required double centerY,
                required double bodyWidth,
                required double bodyHeight,
                required int zone,
                required DateTime presentedAt,
                Value<DateTime?> completedAt = const Value.absent(),
                required TrialStatus status,
                Value<int> rowid = const Value.absent(),
              }) => TrialsCompanion.insert(
                id: id,
                exerciseRunId: exerciseRunId,
                number: number,
                centerX: centerX,
                centerY: centerY,
                bodyWidth: bodyWidth,
                bodyHeight: bodyHeight,
                zone: zone,
                presentedAt: presentedAt,
                completedAt: completedAt,
                status: status,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TrialsTable, TrialRow>(table),
                  $$TrialsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({exerciseRunId = false, actionsRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [if (actionsRefs) db.actions],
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
                        if (exerciseRunId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.exerciseRunId,
                            referencedTable: $$TrialsTableReferences
                                ._exerciseRunIdTable(db),
                            referencedColumn: $$TrialsTableReferences
                                ._exerciseRunIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (actionsRefs)
                        await $_getPrefetchedDataByColumns<
                          TrialRow,
                          $TrialsTable,
                          ActionRow,
                          $ActionsTable
                        >(
                          currentTable: table,
                          referencedTable: $$TrialsTableReferences
                              ._actionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$TrialsTableReferences(
                                db,
                                table,
                                p0,
                              ).actionsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'trial_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$TrialsTableProcessedTableManager =
    ProcessedTableManager<
      _$HandsDatabase,
      $TrialsTable,
      TrialRow,
      $$TrialsTableFilterComposer,
      $$TrialsTableOrderingComposer,
      $$TrialsTableAnnotationComposer,
      $$TrialsTableCreateCompanionBuilder,
      $$TrialsTableUpdateCompanionBuilder,
      (TrialRow, $$TrialsTableReferences),
      TrialRow,
      PrefetchHooks Function({bool exerciseRunId, bool actionsRefs})
    >;
typedef $$PausesTableCreateCompanionBuilder = PausesCompanion Function({
  required String exerciseRunId,
  required int number,
  required DateTime pausedAt,
  Value<DateTime?> resumedAt,
  Value<int> rowid,
});
typedef $$PausesTableUpdateCompanionBuilder = PausesCompanion Function({
  Value<String> exerciseRunId,
  Value<int> number,
  Value<DateTime> pausedAt,
  Value<DateTime?> resumedAt,
  Value<int> rowid,
});

final class $$PausesTableReferences
    extends BaseReferences<_$HandsDatabase, $PausesTable, PauseRow> {
  $$PausesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ExerciseRunsTable _exerciseRunIdTable(_$HandsDatabase db) =>
      db.exerciseRuns.createAlias('pauses__exercise_run_id__exercise_runs__id');

  $$ExerciseRunsTableProcessedTableManager get exerciseRunId {
    final $_column = $_itemColumn<String>('exercise_run_id')!;

    final manager = $$ExerciseRunsTableTableManager(
      $_db,
      $_db.exerciseRuns,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_exerciseRunIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$PausesTableFilterComposer
    extends Composer<_$HandsDatabase, $PausesTable> {
  $$PausesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get number => $composableBuilder(
    column: $table.number,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get pausedAt => $composableBuilder(
    column: $table.pausedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get resumedAt => $composableBuilder(
    column: $table.resumedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$ExerciseRunsTableFilterComposer get exerciseRunId {
    final $$ExerciseRunsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.exerciseRunId,
      referencedTable: $db.exerciseRuns,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ExerciseRunsTableFilterComposer(
            $db: $db,
            $table: $db.exerciseRuns,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PausesTableOrderingComposer
    extends Composer<_$HandsDatabase, $PausesTable> {
  $$PausesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get number => $composableBuilder(
    column: $table.number,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get pausedAt => $composableBuilder(
    column: $table.pausedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get resumedAt => $composableBuilder(
    column: $table.resumedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$ExerciseRunsTableOrderingComposer get exerciseRunId {
    final $$ExerciseRunsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.exerciseRunId,
      referencedTable: $db.exerciseRuns,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ExerciseRunsTableOrderingComposer(
            $db: $db,
            $table: $db.exerciseRuns,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PausesTableAnnotationComposer
    extends Composer<_$HandsDatabase, $PausesTable> {
  $$PausesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get number =>
      $composableBuilder(column: $table.number, builder: (column) => column);

  GeneratedColumn<DateTime> get pausedAt =>
      $composableBuilder(column: $table.pausedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get resumedAt =>
      $composableBuilder(column: $table.resumedAt, builder: (column) => column);

  $$ExerciseRunsTableAnnotationComposer get exerciseRunId {
    final $$ExerciseRunsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.exerciseRunId,
      referencedTable: $db.exerciseRuns,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ExerciseRunsTableAnnotationComposer(
            $db: $db,
            $table: $db.exerciseRuns,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PausesTableTableManager
    extends
        RootTableManager<
          _$HandsDatabase,
          $PausesTable,
          PauseRow,
          $$PausesTableFilterComposer,
          $$PausesTableOrderingComposer,
          $$PausesTableAnnotationComposer,
          $$PausesTableCreateCompanionBuilder,
          $$PausesTableUpdateCompanionBuilder,
          (PauseRow, $$PausesTableReferences),
          PauseRow,
          PrefetchHooks Function({bool exerciseRunId})
        > {
  $$PausesTableTableManager(_$HandsDatabase db, $PausesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PausesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PausesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PausesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> exerciseRunId = const Value.absent(),
                Value<int> number = const Value.absent(),
                Value<DateTime> pausedAt = const Value.absent(),
                Value<DateTime?> resumedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PausesCompanion(
                exerciseRunId: exerciseRunId,
                number: number,
                pausedAt: pausedAt,
                resumedAt: resumedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String exerciseRunId,
                required int number,
                required DateTime pausedAt,
                Value<DateTime?> resumedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PausesCompanion.insert(
                exerciseRunId: exerciseRunId,
                number: number,
                pausedAt: pausedAt,
                resumedAt: resumedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PausesTable, PauseRow>(table),
                  $$PausesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({exerciseRunId = false}) {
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
                    if (exerciseRunId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.exerciseRunId,
                        referencedTable: $$PausesTableReferences
                            ._exerciseRunIdTable(db),
                        referencedColumn: $$PausesTableReferences
                            ._exerciseRunIdTable(db)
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

typedef $$PausesTableProcessedTableManager =
    ProcessedTableManager<
      _$HandsDatabase,
      $PausesTable,
      PauseRow,
      $$PausesTableFilterComposer,
      $$PausesTableOrderingComposer,
      $$PausesTableAnnotationComposer,
      $$PausesTableCreateCompanionBuilder,
      $$PausesTableUpdateCompanionBuilder,
      (PauseRow, $$PausesTableReferences),
      PauseRow,
      PrefetchHooks Function({bool exerciseRunId})
    >;
typedef $$ActionsTableCreateCompanionBuilder = ActionsCompanion Function({
  required String id,
  required String trialId,
  required DateTime touchdownAt,
  required DateTime liftOffAt,
  required ActionOutcome outcome,
  Value<int> rowid,
});
typedef $$ActionsTableUpdateCompanionBuilder = ActionsCompanion Function({
  Value<String> id,
  Value<String> trialId,
  Value<DateTime> touchdownAt,
  Value<DateTime> liftOffAt,
  Value<ActionOutcome> outcome,
  Value<int> rowid,
});

final class $$ActionsTableReferences
    extends BaseReferences<_$HandsDatabase, $ActionsTable, ActionRow> {
  $$ActionsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $TrialsTable _trialIdTable(_$HandsDatabase db) =>
      db.trials.createAlias('actions__trial_id__trials__id');

  $$TrialsTableProcessedTableManager get trialId {
    final $_column = $_itemColumn<String>('trial_id')!;

    final manager = $$TrialsTableTableManager(
      $_db,
      $_db.trials,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_trialIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$TouchSamplesTable, List<TouchSampleRow>>
  _touchSamplesRefsTable(_$HandsDatabase db) => MultiTypedResultKey.fromTable(
    db.touchSamples,
    aliasName: 'actions__id__touch_samples__action_id',
  );

  $$TouchSamplesTableProcessedTableManager get touchSamplesRefs {
    final manager = $$TouchSamplesTableTableManager(
      $_db,
      $_db.touchSamples,
    ).filter((f) => f.actionId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_touchSamplesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$ActionsTableFilterComposer
    extends Composer<_$HandsDatabase, $ActionsTable> {
  $$ActionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get touchdownAt => $composableBuilder(
    column: $table.touchdownAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get liftOffAt => $composableBuilder(
    column: $table.liftOffAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<ActionOutcome, ActionOutcome, String>
  get outcome => $composableBuilder(
    column: $table.outcome,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  $$TrialsTableFilterComposer get trialId {
    final $$TrialsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.trialId,
      referencedTable: $db.trials,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TrialsTableFilterComposer(
            $db: $db,
            $table: $db.trials,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> touchSamplesRefs(
    Expression<bool> Function($$TouchSamplesTableFilterComposer f) f,
  ) {
    final $$TouchSamplesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.touchSamples,
      getReferencedColumn: (t) => t.actionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TouchSamplesTableFilterComposer(
            $db: $db,
            $table: $db.touchSamples,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ActionsTableOrderingComposer
    extends Composer<_$HandsDatabase, $ActionsTable> {
  $$ActionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get touchdownAt => $composableBuilder(
    column: $table.touchdownAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get liftOffAt => $composableBuilder(
    column: $table.liftOffAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get outcome => $composableBuilder(
    column: $table.outcome,
    builder: (column) => ColumnOrderings(column),
  );

  $$TrialsTableOrderingComposer get trialId {
    final $$TrialsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.trialId,
      referencedTable: $db.trials,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TrialsTableOrderingComposer(
            $db: $db,
            $table: $db.trials,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ActionsTableAnnotationComposer
    extends Composer<_$HandsDatabase, $ActionsTable> {
  $$ActionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get touchdownAt => $composableBuilder(
    column: $table.touchdownAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get liftOffAt =>
      $composableBuilder(column: $table.liftOffAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<ActionOutcome, String> get outcome =>
      $composableBuilder(column: $table.outcome, builder: (column) => column);

  $$TrialsTableAnnotationComposer get trialId {
    final $$TrialsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.trialId,
      referencedTable: $db.trials,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TrialsTableAnnotationComposer(
            $db: $db,
            $table: $db.trials,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> touchSamplesRefs<T extends Object>(
    Expression<T> Function($$TouchSamplesTableAnnotationComposer a) f,
  ) {
    final $$TouchSamplesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.touchSamples,
      getReferencedColumn: (t) => t.actionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TouchSamplesTableAnnotationComposer(
            $db: $db,
            $table: $db.touchSamples,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ActionsTableTableManager
    extends
        RootTableManager<
          _$HandsDatabase,
          $ActionsTable,
          ActionRow,
          $$ActionsTableFilterComposer,
          $$ActionsTableOrderingComposer,
          $$ActionsTableAnnotationComposer,
          $$ActionsTableCreateCompanionBuilder,
          $$ActionsTableUpdateCompanionBuilder,
          (ActionRow, $$ActionsTableReferences),
          ActionRow,
          PrefetchHooks Function({bool trialId, bool touchSamplesRefs})
        > {
  $$ActionsTableTableManager(_$HandsDatabase db, $ActionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ActionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ActionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ActionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> trialId = const Value.absent(),
                Value<DateTime> touchdownAt = const Value.absent(),
                Value<DateTime> liftOffAt = const Value.absent(),
                Value<ActionOutcome> outcome = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ActionsCompanion(
                id: id,
                trialId: trialId,
                touchdownAt: touchdownAt,
                liftOffAt: liftOffAt,
                outcome: outcome,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String trialId,
                required DateTime touchdownAt,
                required DateTime liftOffAt,
                required ActionOutcome outcome,
                Value<int> rowid = const Value.absent(),
              }) => ActionsCompanion.insert(
                id: id,
                trialId: trialId,
                touchdownAt: touchdownAt,
                liftOffAt: liftOffAt,
                outcome: outcome,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ActionsTable, ActionRow>(table),
                  $$ActionsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({trialId = false, touchSamplesRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (touchSamplesRefs) db.touchSamples],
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
                    if (trialId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.trialId,
                        referencedTable: $$ActionsTableReferences._trialIdTable(
                          db,
                        ),
                        referencedColumn: $$ActionsTableReferences
                            ._trialIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [
                  if (touchSamplesRefs)
                    await $_getPrefetchedDataByColumns<
                      ActionRow,
                      $ActionsTable,
                      TouchSampleRow,
                      $TouchSamplesTable
                    >(
                      currentTable: table,
                      referencedTable: $$ActionsTableReferences
                          ._touchSamplesRefsTable(db),
                      managerFromTypedResult: (p0) => $$ActionsTableReferences(
                        db,
                        table,
                        p0,
                      ).touchSamplesRefs,
                      currentColumn: 'id',
                      referencedColumn: 'action_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$ActionsTableProcessedTableManager =
    ProcessedTableManager<
      _$HandsDatabase,
      $ActionsTable,
      ActionRow,
      $$ActionsTableFilterComposer,
      $$ActionsTableOrderingComposer,
      $$ActionsTableAnnotationComposer,
      $$ActionsTableCreateCompanionBuilder,
      $$ActionsTableUpdateCompanionBuilder,
      (ActionRow, $$ActionsTableReferences),
      ActionRow,
      PrefetchHooks Function({bool trialId, bool touchSamplesRefs})
    >;
typedef $$TouchSamplesTableCreateCompanionBuilder =
    TouchSamplesCompanion Function({
      required String actionId,
      required int sequence,
      required DateTime time,
      required double x,
      required double y,
      required double pressure,
      required TouchKind kind,
      Value<int> rowid,
    });
typedef $$TouchSamplesTableUpdateCompanionBuilder =
    TouchSamplesCompanion Function({
      Value<String> actionId,
      Value<int> sequence,
      Value<DateTime> time,
      Value<double> x,
      Value<double> y,
      Value<double> pressure,
      Value<TouchKind> kind,
      Value<int> rowid,
    });

final class $$TouchSamplesTableReferences
    extends
        BaseReferences<_$HandsDatabase, $TouchSamplesTable, TouchSampleRow> {
  $$TouchSamplesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ActionsTable _actionIdTable(_$HandsDatabase db) =>
      db.actions.createAlias('touch_samples__action_id__actions__id');

  $$ActionsTableProcessedTableManager get actionId {
    final $_column = $_itemColumn<String>('action_id')!;

    final manager = $$ActionsTableTableManager(
      $_db,
      $_db.actions,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_actionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$TouchSamplesTableFilterComposer
    extends Composer<_$HandsDatabase, $TouchSamplesTable> {
  $$TouchSamplesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get sequence => $composableBuilder(
    column: $table.sequence,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get time => $composableBuilder(
    column: $table.time,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get x => $composableBuilder(
    column: $table.x,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get y => $composableBuilder(
    column: $table.y,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get pressure => $composableBuilder(
    column: $table.pressure,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<TouchKind, TouchKind, String> get kind =>
      $composableBuilder(
        column: $table.kind,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  $$ActionsTableFilterComposer get actionId {
    final $$ActionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.actionId,
      referencedTable: $db.actions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ActionsTableFilterComposer(
            $db: $db,
            $table: $db.actions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TouchSamplesTableOrderingComposer
    extends Composer<_$HandsDatabase, $TouchSamplesTable> {
  $$TouchSamplesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get sequence => $composableBuilder(
    column: $table.sequence,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get time => $composableBuilder(
    column: $table.time,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get x => $composableBuilder(
    column: $table.x,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get y => $composableBuilder(
    column: $table.y,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get pressure => $composableBuilder(
    column: $table.pressure,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  $$ActionsTableOrderingComposer get actionId {
    final $$ActionsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.actionId,
      referencedTable: $db.actions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ActionsTableOrderingComposer(
            $db: $db,
            $table: $db.actions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TouchSamplesTableAnnotationComposer
    extends Composer<_$HandsDatabase, $TouchSamplesTable> {
  $$TouchSamplesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get sequence =>
      $composableBuilder(column: $table.sequence, builder: (column) => column);

  GeneratedColumn<DateTime> get time =>
      $composableBuilder(column: $table.time, builder: (column) => column);

  GeneratedColumn<double> get x =>
      $composableBuilder(column: $table.x, builder: (column) => column);

  GeneratedColumn<double> get y =>
      $composableBuilder(column: $table.y, builder: (column) => column);

  GeneratedColumn<double> get pressure =>
      $composableBuilder(column: $table.pressure, builder: (column) => column);

  GeneratedColumnWithTypeConverter<TouchKind, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  $$ActionsTableAnnotationComposer get actionId {
    final $$ActionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.actionId,
      referencedTable: $db.actions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ActionsTableAnnotationComposer(
            $db: $db,
            $table: $db.actions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TouchSamplesTableTableManager
    extends
        RootTableManager<
          _$HandsDatabase,
          $TouchSamplesTable,
          TouchSampleRow,
          $$TouchSamplesTableFilterComposer,
          $$TouchSamplesTableOrderingComposer,
          $$TouchSamplesTableAnnotationComposer,
          $$TouchSamplesTableCreateCompanionBuilder,
          $$TouchSamplesTableUpdateCompanionBuilder,
          (TouchSampleRow, $$TouchSamplesTableReferences),
          TouchSampleRow,
          PrefetchHooks Function({bool actionId})
        > {
  $$TouchSamplesTableTableManager(_$HandsDatabase db, $TouchSamplesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TouchSamplesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TouchSamplesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TouchSamplesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> actionId = const Value.absent(),
                Value<int> sequence = const Value.absent(),
                Value<DateTime> time = const Value.absent(),
                Value<double> x = const Value.absent(),
                Value<double> y = const Value.absent(),
                Value<double> pressure = const Value.absent(),
                Value<TouchKind> kind = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TouchSamplesCompanion(
                actionId: actionId,
                sequence: sequence,
                time: time,
                x: x,
                y: y,
                pressure: pressure,
                kind: kind,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String actionId,
                required int sequence,
                required DateTime time,
                required double x,
                required double y,
                required double pressure,
                required TouchKind kind,
                Value<int> rowid = const Value.absent(),
              }) => TouchSamplesCompanion.insert(
                actionId: actionId,
                sequence: sequence,
                time: time,
                x: x,
                y: y,
                pressure: pressure,
                kind: kind,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TouchSamplesTable, TouchSampleRow>(table),
                  $$TouchSamplesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({actionId = false}) {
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
                    if (actionId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.actionId,
                        referencedTable: $$TouchSamplesTableReferences
                            ._actionIdTable(db),
                        referencedColumn: $$TouchSamplesTableReferences
                            ._actionIdTable(db)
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

typedef $$TouchSamplesTableProcessedTableManager =
    ProcessedTableManager<
      _$HandsDatabase,
      $TouchSamplesTable,
      TouchSampleRow,
      $$TouchSamplesTableFilterComposer,
      $$TouchSamplesTableOrderingComposer,
      $$TouchSamplesTableAnnotationComposer,
      $$TouchSamplesTableCreateCompanionBuilder,
      $$TouchSamplesTableUpdateCompanionBuilder,
      (TouchSampleRow, $$TouchSamplesTableReferences),
      TouchSampleRow,
      PrefetchHooks Function({bool actionId})
    >;
typedef $$PatientProfilesTableCreateCompanionBuilder =
    PatientProfilesCompanion Function({
      required String patientId,
      required String fullName,
      required DateTime birthday,
      required DateTime startDate,
      Value<Uint8List?> photo,
      Value<DateTime?> photoChangedAt,
      Value<int> rowid,
    });
typedef $$PatientProfilesTableUpdateCompanionBuilder =
    PatientProfilesCompanion Function({
      Value<String> patientId,
      Value<String> fullName,
      Value<DateTime> birthday,
      Value<DateTime> startDate,
      Value<Uint8List?> photo,
      Value<DateTime?> photoChangedAt,
      Value<int> rowid,
    });

final class $$PatientProfilesTableReferences
    extends
        BaseReferences<
          _$HandsDatabase,
          $PatientProfilesTable,
          PatientProfileRow
        > {
  $$PatientProfilesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $PatientsTable _patientIdTable(_$HandsDatabase db) =>
      db.patients.createAlias('patient_profiles__patient_id__patients__id');

  $$PatientsTableProcessedTableManager get patientId {
    final $_column = $_itemColumn<String>('patient_id')!;

    final manager = $$PatientsTableTableManager(
      $_db,
      $_db.patients,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_patientIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$PatientProfilesTableFilterComposer
    extends Composer<_$HandsDatabase, $PatientProfilesTable> {
  $$PatientProfilesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get fullName => $composableBuilder(
    column: $table.fullName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get birthday => $composableBuilder(
    column: $table.birthday,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get startDate => $composableBuilder(
    column: $table.startDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get photo => $composableBuilder(
    column: $table.photo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get photoChangedAt => $composableBuilder(
    column: $table.photoChangedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$PatientsTableFilterComposer get patientId {
    final $$PatientsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.patientId,
      referencedTable: $db.patients,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PatientsTableFilterComposer(
            $db: $db,
            $table: $db.patients,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PatientProfilesTableOrderingComposer
    extends Composer<_$HandsDatabase, $PatientProfilesTable> {
  $$PatientProfilesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get fullName => $composableBuilder(
    column: $table.fullName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get birthday => $composableBuilder(
    column: $table.birthday,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get startDate => $composableBuilder(
    column: $table.startDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get photo => $composableBuilder(
    column: $table.photo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get photoChangedAt => $composableBuilder(
    column: $table.photoChangedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$PatientsTableOrderingComposer get patientId {
    final $$PatientsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.patientId,
      referencedTable: $db.patients,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PatientsTableOrderingComposer(
            $db: $db,
            $table: $db.patients,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PatientProfilesTableAnnotationComposer
    extends Composer<_$HandsDatabase, $PatientProfilesTable> {
  $$PatientProfilesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get fullName =>
      $composableBuilder(column: $table.fullName, builder: (column) => column);

  GeneratedColumn<DateTime> get birthday =>
      $composableBuilder(column: $table.birthday, builder: (column) => column);

  GeneratedColumn<DateTime> get startDate =>
      $composableBuilder(column: $table.startDate, builder: (column) => column);

  GeneratedColumn<Uint8List> get photo =>
      $composableBuilder(column: $table.photo, builder: (column) => column);

  GeneratedColumn<DateTime> get photoChangedAt => $composableBuilder(
    column: $table.photoChangedAt,
    builder: (column) => column,
  );

  $$PatientsTableAnnotationComposer get patientId {
    final $$PatientsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.patientId,
      referencedTable: $db.patients,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PatientsTableAnnotationComposer(
            $db: $db,
            $table: $db.patients,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PatientProfilesTableTableManager
    extends
        RootTableManager<
          _$HandsDatabase,
          $PatientProfilesTable,
          PatientProfileRow,
          $$PatientProfilesTableFilterComposer,
          $$PatientProfilesTableOrderingComposer,
          $$PatientProfilesTableAnnotationComposer,
          $$PatientProfilesTableCreateCompanionBuilder,
          $$PatientProfilesTableUpdateCompanionBuilder,
          (PatientProfileRow, $$PatientProfilesTableReferences),
          PatientProfileRow,
          PrefetchHooks Function({bool patientId})
        > {
  $$PatientProfilesTableTableManager(
    _$HandsDatabase db,
    $PatientProfilesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PatientProfilesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PatientProfilesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PatientProfilesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> patientId = const Value.absent(),
                Value<String> fullName = const Value.absent(),
                Value<DateTime> birthday = const Value.absent(),
                Value<DateTime> startDate = const Value.absent(),
                Value<Uint8List?> photo = const Value.absent(),
                Value<DateTime?> photoChangedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PatientProfilesCompanion(
                patientId: patientId,
                fullName: fullName,
                birthday: birthday,
                startDate: startDate,
                photo: photo,
                photoChangedAt: photoChangedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String patientId,
                required String fullName,
                required DateTime birthday,
                required DateTime startDate,
                Value<Uint8List?> photo = const Value.absent(),
                Value<DateTime?> photoChangedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PatientProfilesCompanion.insert(
                patientId: patientId,
                fullName: fullName,
                birthday: birthday,
                startDate: startDate,
                photo: photo,
                photoChangedAt: photoChangedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PatientProfilesTable, PatientProfileRow>(table),
                  $$PatientProfilesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({patientId = false}) {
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
                    if (patientId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.patientId,
                        referencedTable: $$PatientProfilesTableReferences
                            ._patientIdTable(db),
                        referencedColumn: $$PatientProfilesTableReferences
                            ._patientIdTable(db)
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

typedef $$PatientProfilesTableProcessedTableManager =
    ProcessedTableManager<
      _$HandsDatabase,
      $PatientProfilesTable,
      PatientProfileRow,
      $$PatientProfilesTableFilterComposer,
      $$PatientProfilesTableOrderingComposer,
      $$PatientProfilesTableAnnotationComposer,
      $$PatientProfilesTableCreateCompanionBuilder,
      $$PatientProfilesTableUpdateCompanionBuilder,
      (PatientProfileRow, $$PatientProfilesTableReferences),
      PatientProfileRow,
      PrefetchHooks Function({bool patientId})
    >;
typedef $$PlanVersionsTableCreateCompanionBuilder =
    PlanVersionsCompanion Function({
      required String patientId,
      required int number,
      required DateTime effectiveFrom,
      required int weekdays,
      Value<int> rowid,
    });
typedef $$PlanVersionsTableUpdateCompanionBuilder =
    PlanVersionsCompanion Function({
      Value<String> patientId,
      Value<int> number,
      Value<DateTime> effectiveFrom,
      Value<int> weekdays,
      Value<int> rowid,
    });

class $$PlanVersionsTableFilterComposer
    extends Composer<_$HandsDatabase, $PlanVersionsTable> {
  $$PlanVersionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get patientId => $composableBuilder(
    column: $table.patientId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get number => $composableBuilder(
    column: $table.number,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get effectiveFrom => $composableBuilder(
    column: $table.effectiveFrom,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get weekdays => $composableBuilder(
    column: $table.weekdays,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PlanVersionsTableOrderingComposer
    extends Composer<_$HandsDatabase, $PlanVersionsTable> {
  $$PlanVersionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get patientId => $composableBuilder(
    column: $table.patientId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get number => $composableBuilder(
    column: $table.number,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get effectiveFrom => $composableBuilder(
    column: $table.effectiveFrom,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get weekdays => $composableBuilder(
    column: $table.weekdays,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PlanVersionsTableAnnotationComposer
    extends Composer<_$HandsDatabase, $PlanVersionsTable> {
  $$PlanVersionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get patientId =>
      $composableBuilder(column: $table.patientId, builder: (column) => column);

  GeneratedColumn<int> get number =>
      $composableBuilder(column: $table.number, builder: (column) => column);

  GeneratedColumn<DateTime> get effectiveFrom => $composableBuilder(
    column: $table.effectiveFrom,
    builder: (column) => column,
  );

  GeneratedColumn<int> get weekdays =>
      $composableBuilder(column: $table.weekdays, builder: (column) => column);
}

class $$PlanVersionsTableTableManager
    extends
        RootTableManager<
          _$HandsDatabase,
          $PlanVersionsTable,
          PlanVersionRow,
          $$PlanVersionsTableFilterComposer,
          $$PlanVersionsTableOrderingComposer,
          $$PlanVersionsTableAnnotationComposer,
          $$PlanVersionsTableCreateCompanionBuilder,
          $$PlanVersionsTableUpdateCompanionBuilder,
          (
            PlanVersionRow,
            BaseReferences<_$HandsDatabase, $PlanVersionsTable, PlanVersionRow>,
          ),
          PlanVersionRow,
          PrefetchHooks Function()
        > {
  $$PlanVersionsTableTableManager(_$HandsDatabase db, $PlanVersionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PlanVersionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PlanVersionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PlanVersionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> patientId = const Value.absent(),
                Value<int> number = const Value.absent(),
                Value<DateTime> effectiveFrom = const Value.absent(),
                Value<int> weekdays = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PlanVersionsCompanion(
                patientId: patientId,
                number: number,
                effectiveFrom: effectiveFrom,
                weekdays: weekdays,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String patientId,
                required int number,
                required DateTime effectiveFrom,
                required int weekdays,
                Value<int> rowid = const Value.absent(),
              }) => PlanVersionsCompanion.insert(
                patientId: patientId,
                number: number,
                effectiveFrom: effectiveFrom,
                weekdays: weekdays,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PlanVersionsTable, PlanVersionRow>(table),
                  BaseReferences<
                    _$HandsDatabase,
                    $PlanVersionsTable,
                    PlanVersionRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PlanVersionsTableProcessedTableManager =
    ProcessedTableManager<
      _$HandsDatabase,
      $PlanVersionsTable,
      PlanVersionRow,
      $$PlanVersionsTableFilterComposer,
      $$PlanVersionsTableOrderingComposer,
      $$PlanVersionsTableAnnotationComposer,
      $$PlanVersionsTableCreateCompanionBuilder,
      $$PlanVersionsTableUpdateCompanionBuilder,
      (
        PlanVersionRow,
        BaseReferences<_$HandsDatabase, $PlanVersionsTable, PlanVersionRow>,
      ),
      PlanVersionRow,
      PrefetchHooks Function()
    >;
typedef $$PlanItemsTableCreateCompanionBuilder = PlanItemsCompanion Function({
  required String patientId,
  required int planVersion,
  required int position,
  required String exercise,
  required int difficultyLevel,
  required int trials,
  required int runs,
  Value<int> rowid,
});
typedef $$PlanItemsTableUpdateCompanionBuilder = PlanItemsCompanion Function({
  Value<String> patientId,
  Value<int> planVersion,
  Value<int> position,
  Value<String> exercise,
  Value<int> difficultyLevel,
  Value<int> trials,
  Value<int> runs,
  Value<int> rowid,
});

class $$PlanItemsTableFilterComposer
    extends Composer<_$HandsDatabase, $PlanItemsTable> {
  $$PlanItemsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get patientId => $composableBuilder(
    column: $table.patientId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get planVersion => $composableBuilder(
    column: $table.planVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get exercise => $composableBuilder(
    column: $table.exercise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get difficultyLevel => $composableBuilder(
    column: $table.difficultyLevel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get trials => $composableBuilder(
    column: $table.trials,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get runs => $composableBuilder(
    column: $table.runs,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PlanItemsTableOrderingComposer
    extends Composer<_$HandsDatabase, $PlanItemsTable> {
  $$PlanItemsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get patientId => $composableBuilder(
    column: $table.patientId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get planVersion => $composableBuilder(
    column: $table.planVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get exercise => $composableBuilder(
    column: $table.exercise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get difficultyLevel => $composableBuilder(
    column: $table.difficultyLevel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get trials => $composableBuilder(
    column: $table.trials,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get runs => $composableBuilder(
    column: $table.runs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PlanItemsTableAnnotationComposer
    extends Composer<_$HandsDatabase, $PlanItemsTable> {
  $$PlanItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get patientId =>
      $composableBuilder(column: $table.patientId, builder: (column) => column);

  GeneratedColumn<int> get planVersion => $composableBuilder(
    column: $table.planVersion,
    builder: (column) => column,
  );

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<String> get exercise =>
      $composableBuilder(column: $table.exercise, builder: (column) => column);

  GeneratedColumn<int> get difficultyLevel => $composableBuilder(
    column: $table.difficultyLevel,
    builder: (column) => column,
  );

  GeneratedColumn<int> get trials =>
      $composableBuilder(column: $table.trials, builder: (column) => column);

  GeneratedColumn<int> get runs =>
      $composableBuilder(column: $table.runs, builder: (column) => column);
}

class $$PlanItemsTableTableManager
    extends
        RootTableManager<
          _$HandsDatabase,
          $PlanItemsTable,
          PlanItemRow,
          $$PlanItemsTableFilterComposer,
          $$PlanItemsTableOrderingComposer,
          $$PlanItemsTableAnnotationComposer,
          $$PlanItemsTableCreateCompanionBuilder,
          $$PlanItemsTableUpdateCompanionBuilder,
          (
            PlanItemRow,
            BaseReferences<_$HandsDatabase, $PlanItemsTable, PlanItemRow>,
          ),
          PlanItemRow,
          PrefetchHooks Function()
        > {
  $$PlanItemsTableTableManager(_$HandsDatabase db, $PlanItemsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PlanItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PlanItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PlanItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> patientId = const Value.absent(),
                Value<int> planVersion = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<String> exercise = const Value.absent(),
                Value<int> difficultyLevel = const Value.absent(),
                Value<int> trials = const Value.absent(),
                Value<int> runs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PlanItemsCompanion(
                patientId: patientId,
                planVersion: planVersion,
                position: position,
                exercise: exercise,
                difficultyLevel: difficultyLevel,
                trials: trials,
                runs: runs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String patientId,
                required int planVersion,
                required int position,
                required String exercise,
                required int difficultyLevel,
                required int trials,
                required int runs,
                Value<int> rowid = const Value.absent(),
              }) => PlanItemsCompanion.insert(
                patientId: patientId,
                planVersion: planVersion,
                position: position,
                exercise: exercise,
                difficultyLevel: difficultyLevel,
                trials: trials,
                runs: runs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PlanItemsTable, PlanItemRow>(table),
                  BaseReferences<_$HandsDatabase, $PlanItemsTable, PlanItemRow>(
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

typedef $$PlanItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$HandsDatabase,
      $PlanItemsTable,
      PlanItemRow,
      $$PlanItemsTableFilterComposer,
      $$PlanItemsTableOrderingComposer,
      $$PlanItemsTableAnnotationComposer,
      $$PlanItemsTableCreateCompanionBuilder,
      $$PlanItemsTableUpdateCompanionBuilder,
      (
        PlanItemRow,
        BaseReferences<_$HandsDatabase, $PlanItemsTable, PlanItemRow>,
      ),
      PlanItemRow,
      PrefetchHooks Function()
    >;
typedef $$OtNotesTableCreateCompanionBuilder = OtNotesCompanion Function({
  required String patientId,
  required String content,
  required DateTime updatedAt,
  Value<int> rowid,
});
typedef $$OtNotesTableUpdateCompanionBuilder = OtNotesCompanion Function({
  Value<String> patientId,
  Value<String> content,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});

class $$OtNotesTableFilterComposer
    extends Composer<_$HandsDatabase, $OtNotesTable> {
  $$OtNotesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get patientId => $composableBuilder(
    column: $table.patientId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get content => $composableBuilder(
    column: $table.content,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$OtNotesTableOrderingComposer
    extends Composer<_$HandsDatabase, $OtNotesTable> {
  $$OtNotesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get patientId => $composableBuilder(
    column: $table.patientId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get content => $composableBuilder(
    column: $table.content,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$OtNotesTableAnnotationComposer
    extends Composer<_$HandsDatabase, $OtNotesTable> {
  $$OtNotesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get patientId =>
      $composableBuilder(column: $table.patientId, builder: (column) => column);

  GeneratedColumn<String> get content =>
      $composableBuilder(column: $table.content, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$OtNotesTableTableManager
    extends
        RootTableManager<
          _$HandsDatabase,
          $OtNotesTable,
          OtNoteRow,
          $$OtNotesTableFilterComposer,
          $$OtNotesTableOrderingComposer,
          $$OtNotesTableAnnotationComposer,
          $$OtNotesTableCreateCompanionBuilder,
          $$OtNotesTableUpdateCompanionBuilder,
          (
            OtNoteRow,
            BaseReferences<_$HandsDatabase, $OtNotesTable, OtNoteRow>,
          ),
          OtNoteRow,
          PrefetchHooks Function()
        > {
  $$OtNotesTableTableManager(_$HandsDatabase db, $OtNotesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$OtNotesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$OtNotesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$OtNotesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> patientId = const Value.absent(),
                Value<String> content = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OtNotesCompanion(
                patientId: patientId,
                content: content,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String patientId,
                required String content,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => OtNotesCompanion.insert(
                patientId: patientId,
                content: content,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$OtNotesTable, OtNoteRow>(table),
                  BaseReferences<_$HandsDatabase, $OtNotesTable, OtNoteRow>(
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

typedef $$OtNotesTableProcessedTableManager =
    ProcessedTableManager<
      _$HandsDatabase,
      $OtNotesTable,
      OtNoteRow,
      $$OtNotesTableFilterComposer,
      $$OtNotesTableOrderingComposer,
      $$OtNotesTableAnnotationComposer,
      $$OtNotesTableCreateCompanionBuilder,
      $$OtNotesTableUpdateCompanionBuilder,
      (OtNoteRow, BaseReferences<_$HandsDatabase, $OtNotesTable, OtNoteRow>),
      OtNoteRow,
      PrefetchHooks Function()
    >;
typedef $$AppointmentsTableCreateCompanionBuilder =
    AppointmentsCompanion Function({
      required String patientId,
      required DateTime startsAt,
      Value<int> rowid,
    });
typedef $$AppointmentsTableUpdateCompanionBuilder =
    AppointmentsCompanion Function({
      Value<String> patientId,
      Value<DateTime> startsAt,
      Value<int> rowid,
    });

class $$AppointmentsTableFilterComposer
    extends Composer<_$HandsDatabase, $AppointmentsTable> {
  $$AppointmentsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get patientId => $composableBuilder(
    column: $table.patientId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get startsAt => $composableBuilder(
    column: $table.startsAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AppointmentsTableOrderingComposer
    extends Composer<_$HandsDatabase, $AppointmentsTable> {
  $$AppointmentsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get patientId => $composableBuilder(
    column: $table.patientId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get startsAt => $composableBuilder(
    column: $table.startsAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AppointmentsTableAnnotationComposer
    extends Composer<_$HandsDatabase, $AppointmentsTable> {
  $$AppointmentsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get patientId =>
      $composableBuilder(column: $table.patientId, builder: (column) => column);

  GeneratedColumn<DateTime> get startsAt =>
      $composableBuilder(column: $table.startsAt, builder: (column) => column);
}

class $$AppointmentsTableTableManager
    extends
        RootTableManager<
          _$HandsDatabase,
          $AppointmentsTable,
          AppointmentRow,
          $$AppointmentsTableFilterComposer,
          $$AppointmentsTableOrderingComposer,
          $$AppointmentsTableAnnotationComposer,
          $$AppointmentsTableCreateCompanionBuilder,
          $$AppointmentsTableUpdateCompanionBuilder,
          (
            AppointmentRow,
            BaseReferences<_$HandsDatabase, $AppointmentsTable, AppointmentRow>,
          ),
          AppointmentRow,
          PrefetchHooks Function()
        > {
  $$AppointmentsTableTableManager(_$HandsDatabase db, $AppointmentsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AppointmentsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AppointmentsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AppointmentsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> patientId = const Value.absent(),
                Value<DateTime> startsAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AppointmentsCompanion(
                patientId: patientId,
                startsAt: startsAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String patientId,
                required DateTime startsAt,
                Value<int> rowid = const Value.absent(),
              }) => AppointmentsCompanion.insert(
                patientId: patientId,
                startsAt: startsAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AppointmentsTable, AppointmentRow>(table),
                  BaseReferences<
                    _$HandsDatabase,
                    $AppointmentsTable,
                    AppointmentRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AppointmentsTableProcessedTableManager =
    ProcessedTableManager<
      _$HandsDatabase,
      $AppointmentsTable,
      AppointmentRow,
      $$AppointmentsTableFilterComposer,
      $$AppointmentsTableOrderingComposer,
      $$AppointmentsTableAnnotationComposer,
      $$AppointmentsTableCreateCompanionBuilder,
      $$AppointmentsTableUpdateCompanionBuilder,
      (
        AppointmentRow,
        BaseReferences<_$HandsDatabase, $AppointmentsTable, AppointmentRow>,
      ),
      AppointmentRow,
      PrefetchHooks Function()
    >;
typedef $$OtsTableCreateCompanionBuilder = OtsCompanion Function({
  required String patientId,
  required String fullName,
  required String credentials,
  required String phone,
  required String email,
  Value<Uint8List?> photo,
  required String clinic,
  Value<int> rowid,
});
typedef $$OtsTableUpdateCompanionBuilder = OtsCompanion Function({
  Value<String> patientId,
  Value<String> fullName,
  Value<String> credentials,
  Value<String> phone,
  Value<String> email,
  Value<Uint8List?> photo,
  Value<String> clinic,
  Value<int> rowid,
});

class $$OtsTableFilterComposer extends Composer<_$HandsDatabase, $OtsTable> {
  $$OtsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get patientId => $composableBuilder(
    column: $table.patientId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fullName => $composableBuilder(
    column: $table.fullName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get credentials => $composableBuilder(
    column: $table.credentials,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get phone => $composableBuilder(
    column: $table.phone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get email => $composableBuilder(
    column: $table.email,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get photo => $composableBuilder(
    column: $table.photo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get clinic => $composableBuilder(
    column: $table.clinic,
    builder: (column) => ColumnFilters(column),
  );
}

class $$OtsTableOrderingComposer extends Composer<_$HandsDatabase, $OtsTable> {
  $$OtsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get patientId => $composableBuilder(
    column: $table.patientId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fullName => $composableBuilder(
    column: $table.fullName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get credentials => $composableBuilder(
    column: $table.credentials,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get phone => $composableBuilder(
    column: $table.phone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get email => $composableBuilder(
    column: $table.email,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get photo => $composableBuilder(
    column: $table.photo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get clinic => $composableBuilder(
    column: $table.clinic,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$OtsTableAnnotationComposer
    extends Composer<_$HandsDatabase, $OtsTable> {
  $$OtsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get patientId =>
      $composableBuilder(column: $table.patientId, builder: (column) => column);

  GeneratedColumn<String> get fullName =>
      $composableBuilder(column: $table.fullName, builder: (column) => column);

  GeneratedColumn<String> get credentials => $composableBuilder(
    column: $table.credentials,
    builder: (column) => column,
  );

  GeneratedColumn<String> get phone =>
      $composableBuilder(column: $table.phone, builder: (column) => column);

  GeneratedColumn<String> get email =>
      $composableBuilder(column: $table.email, builder: (column) => column);

  GeneratedColumn<Uint8List> get photo =>
      $composableBuilder(column: $table.photo, builder: (column) => column);

  GeneratedColumn<String> get clinic =>
      $composableBuilder(column: $table.clinic, builder: (column) => column);
}

class $$OtsTableTableManager
    extends
        RootTableManager<
          _$HandsDatabase,
          $OtsTable,
          OtRow,
          $$OtsTableFilterComposer,
          $$OtsTableOrderingComposer,
          $$OtsTableAnnotationComposer,
          $$OtsTableCreateCompanionBuilder,
          $$OtsTableUpdateCompanionBuilder,
          (OtRow, BaseReferences<_$HandsDatabase, $OtsTable, OtRow>),
          OtRow,
          PrefetchHooks Function()
        > {
  $$OtsTableTableManager(_$HandsDatabase db, $OtsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$OtsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$OtsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$OtsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> patientId = const Value.absent(),
                Value<String> fullName = const Value.absent(),
                Value<String> credentials = const Value.absent(),
                Value<String> phone = const Value.absent(),
                Value<String> email = const Value.absent(),
                Value<Uint8List?> photo = const Value.absent(),
                Value<String> clinic = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OtsCompanion(
                patientId: patientId,
                fullName: fullName,
                credentials: credentials,
                phone: phone,
                email: email,
                photo: photo,
                clinic: clinic,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String patientId,
                required String fullName,
                required String credentials,
                required String phone,
                required String email,
                Value<Uint8List?> photo = const Value.absent(),
                required String clinic,
                Value<int> rowid = const Value.absent(),
              }) => OtsCompanion.insert(
                patientId: patientId,
                fullName: fullName,
                credentials: credentials,
                phone: phone,
                email: email,
                photo: photo,
                clinic: clinic,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$OtsTable, OtRow>(table),
                  BaseReferences<_$HandsDatabase, $OtsTable, OtRow>(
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

typedef $$OtsTableProcessedTableManager =
    ProcessedTableManager<
      _$HandsDatabase,
      $OtsTable,
      OtRow,
      $$OtsTableFilterComposer,
      $$OtsTableOrderingComposer,
      $$OtsTableAnnotationComposer,
      $$OtsTableCreateCompanionBuilder,
      $$OtsTableUpdateCompanionBuilder,
      (OtRow, BaseReferences<_$HandsDatabase, $OtsTable, OtRow>),
      OtRow,
      PrefetchHooks Function()
    >;
typedef $$OutboxTableCreateCompanionBuilder = OutboxCompanion Function({
  required String runId,
  Value<int> rowid,
});
typedef $$OutboxTableUpdateCompanionBuilder = OutboxCompanion Function({
  Value<String> runId,
  Value<int> rowid,
});

final class $$OutboxTableReferences
    extends BaseReferences<_$HandsDatabase, $OutboxTable, OutboxRow> {
  $$OutboxTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ExerciseRunsTable _runIdTable(_$HandsDatabase db) =>
      db.exerciseRuns.createAlias('outbox__run_id__exercise_runs__id');

  $$ExerciseRunsTableProcessedTableManager get runId {
    final $_column = $_itemColumn<String>('run_id')!;

    final manager = $$ExerciseRunsTableTableManager(
      $_db,
      $_db.exerciseRuns,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_runIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$OutboxTableFilterComposer
    extends Composer<_$HandsDatabase, $OutboxTable> {
  $$OutboxTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  $$ExerciseRunsTableFilterComposer get runId {
    final $$ExerciseRunsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.runId,
      referencedTable: $db.exerciseRuns,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ExerciseRunsTableFilterComposer(
            $db: $db,
            $table: $db.exerciseRuns,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$OutboxTableOrderingComposer
    extends Composer<_$HandsDatabase, $OutboxTable> {
  $$OutboxTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  $$ExerciseRunsTableOrderingComposer get runId {
    final $$ExerciseRunsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.runId,
      referencedTable: $db.exerciseRuns,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ExerciseRunsTableOrderingComposer(
            $db: $db,
            $table: $db.exerciseRuns,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$OutboxTableAnnotationComposer
    extends Composer<_$HandsDatabase, $OutboxTable> {
  $$OutboxTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  $$ExerciseRunsTableAnnotationComposer get runId {
    final $$ExerciseRunsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.runId,
      referencedTable: $db.exerciseRuns,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ExerciseRunsTableAnnotationComposer(
            $db: $db,
            $table: $db.exerciseRuns,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$OutboxTableTableManager
    extends
        RootTableManager<
          _$HandsDatabase,
          $OutboxTable,
          OutboxRow,
          $$OutboxTableFilterComposer,
          $$OutboxTableOrderingComposer,
          $$OutboxTableAnnotationComposer,
          $$OutboxTableCreateCompanionBuilder,
          $$OutboxTableUpdateCompanionBuilder,
          (OutboxRow, $$OutboxTableReferences),
          OutboxRow,
          PrefetchHooks Function({bool runId})
        > {
  $$OutboxTableTableManager(_$HandsDatabase db, $OutboxTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$OutboxTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$OutboxTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$OutboxTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> runId = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => OutboxCompanion(runId: runId, rowid: rowid),
          createCompanionCallback: ({
            required String runId,
            Value<int> rowid = const Value.absent(),
          }) => OutboxCompanion.insert(runId: runId, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$OutboxTable, OutboxRow>(table),
                  $$OutboxTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({runId = false}) {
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
                    if (runId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.runId,
                        referencedTable: $$OutboxTableReferences._runIdTable(
                          db,
                        ),
                        referencedColumn: $$OutboxTableReferences
                            ._runIdTable(db)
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

typedef $$OutboxTableProcessedTableManager =
    ProcessedTableManager<
      _$HandsDatabase,
      $OutboxTable,
      OutboxRow,
      $$OutboxTableFilterComposer,
      $$OutboxTableOrderingComposer,
      $$OutboxTableAnnotationComposer,
      $$OutboxTableCreateCompanionBuilder,
      $$OutboxTableUpdateCompanionBuilder,
      (OutboxRow, $$OutboxTableReferences),
      OutboxRow,
      PrefetchHooks Function({bool runId})
    >;

class $HandsDatabaseManager {
  final _$HandsDatabase _db;
  $HandsDatabaseManager(this._db);
  $$PatientsTableTableManager get patients =>
      $$PatientsTableTableManager(_db, _db.patients);
  $$SessionsTableTableManager get sessions =>
      $$SessionsTableTableManager(_db, _db.sessions);
  $$ExerciseRunsTableTableManager get exerciseRuns =>
      $$ExerciseRunsTableTableManager(_db, _db.exerciseRuns);
  $$TrialsTableTableManager get trials =>
      $$TrialsTableTableManager(_db, _db.trials);
  $$PausesTableTableManager get pauses =>
      $$PausesTableTableManager(_db, _db.pauses);
  $$ActionsTableTableManager get actions =>
      $$ActionsTableTableManager(_db, _db.actions);
  $$TouchSamplesTableTableManager get touchSamples =>
      $$TouchSamplesTableTableManager(_db, _db.touchSamples);
  $$PatientProfilesTableTableManager get patientProfiles =>
      $$PatientProfilesTableTableManager(_db, _db.patientProfiles);
  $$PlanVersionsTableTableManager get planVersions =>
      $$PlanVersionsTableTableManager(_db, _db.planVersions);
  $$PlanItemsTableTableManager get planItems =>
      $$PlanItemsTableTableManager(_db, _db.planItems);
  $$OtNotesTableTableManager get otNotes =>
      $$OtNotesTableTableManager(_db, _db.otNotes);
  $$AppointmentsTableTableManager get appointments =>
      $$AppointmentsTableTableManager(_db, _db.appointments);
  $$OtsTableTableManager get ots => $$OtsTableTableManager(_db, _db.ots);
  $$OutboxTableTableManager get outbox =>
      $$OutboxTableTableManager(_db, _db.outbox);
}
