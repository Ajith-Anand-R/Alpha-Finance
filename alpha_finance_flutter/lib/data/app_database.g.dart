// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $WorkspacesTable extends Workspaces
    with TableInfo<$WorkspacesTable, Workspace> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WorkspacesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
    defaultValue: const Constant('INR'),
  );
  static const VerificationMeta _fyStartMonthMeta = const VerificationMeta(
    'fyStartMonth',
  );
  @override
  late final GeneratedColumn<int> fyStartMonth = GeneratedColumn<int>(
    'fy_start_month',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(4),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _syncStateMeta = const VerificationMeta(
    'syncState',
  );
  @override
  late final GeneratedColumn<String> syncState = GeneratedColumn<String>(
    'sync_state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('LOCAL_ONLY'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    type,
    currency,
    fyStartMonth,
    createdAt,
    updatedAt,
    syncState,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'workspaces';
  @override
  VerificationContext validateIntegrity(
    Insertable<Workspace> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('currency')) {
      context.handle(
        _currencyMeta,
        currency.isAcceptableOrUnknown(data['currency']!, _currencyMeta),
      );
    }
    if (data.containsKey('fy_start_month')) {
      context.handle(
        _fyStartMonthMeta,
        fyStartMonth.isAcceptableOrUnknown(
          data['fy_start_month']!,
          _fyStartMonthMeta,
        ),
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
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('sync_state')) {
      context.handle(
        _syncStateMeta,
        syncState.isAcceptableOrUnknown(data['sync_state']!, _syncStateMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Workspace map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Workspace(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      currency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency'],
      )!,
      fyStartMonth: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}fy_start_month'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
      syncState: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_state'],
      )!,
    );
  }

  @override
  $WorkspacesTable createAlias(String alias) {
    return $WorkspacesTable(attachedDatabase, alias);
  }
}

class Workspace extends DataClass implements Insertable<Workspace> {
  final String id;
  final String name;
  final String type;
  final String currency;
  final int fyStartMonth;
  final int createdAt;
  final int updatedAt;
  final String syncState;
  const Workspace({
    required this.id,
    required this.name,
    required this.type,
    required this.currency,
    required this.fyStartMonth,
    required this.createdAt,
    required this.updatedAt,
    required this.syncState,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['type'] = Variable<String>(type);
    map['currency'] = Variable<String>(currency);
    map['fy_start_month'] = Variable<int>(fyStartMonth);
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    map['sync_state'] = Variable<String>(syncState);
    return map;
  }

  WorkspacesCompanion toCompanion(bool nullToAbsent) {
    return WorkspacesCompanion(
      id: Value(id),
      name: Value(name),
      type: Value(type),
      currency: Value(currency),
      fyStartMonth: Value(fyStartMonth),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      syncState: Value(syncState),
    );
  }

  factory Workspace.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Workspace(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      type: serializer.fromJson<String>(json['type']),
      currency: serializer.fromJson<String>(json['currency']),
      fyStartMonth: serializer.fromJson<int>(json['fyStartMonth']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      syncState: serializer.fromJson<String>(json['syncState']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'type': serializer.toJson<String>(type),
      'currency': serializer.toJson<String>(currency),
      'fyStartMonth': serializer.toJson<int>(fyStartMonth),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'syncState': serializer.toJson<String>(syncState),
    };
  }

  Workspace copyWith({
    String? id,
    String? name,
    String? type,
    String? currency,
    int? fyStartMonth,
    int? createdAt,
    int? updatedAt,
    String? syncState,
  }) => Workspace(
    id: id ?? this.id,
    name: name ?? this.name,
    type: type ?? this.type,
    currency: currency ?? this.currency,
    fyStartMonth: fyStartMonth ?? this.fyStartMonth,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    syncState: syncState ?? this.syncState,
  );
  Workspace copyWithCompanion(WorkspacesCompanion data) {
    return Workspace(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      type: data.type.present ? data.type.value : this.type,
      currency: data.currency.present ? data.currency.value : this.currency,
      fyStartMonth: data.fyStartMonth.present
          ? data.fyStartMonth.value
          : this.fyStartMonth,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      syncState: data.syncState.present ? data.syncState.value : this.syncState,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Workspace(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('type: $type, ')
          ..write('currency: $currency, ')
          ..write('fyStartMonth: $fyStartMonth, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('syncState: $syncState')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    type,
    currency,
    fyStartMonth,
    createdAt,
    updatedAt,
    syncState,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Workspace &&
          other.id == this.id &&
          other.name == this.name &&
          other.type == this.type &&
          other.currency == this.currency &&
          other.fyStartMonth == this.fyStartMonth &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.syncState == this.syncState);
}

class WorkspacesCompanion extends UpdateCompanion<Workspace> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> type;
  final Value<String> currency;
  final Value<int> fyStartMonth;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<String> syncState;
  final Value<int> rowid;
  const WorkspacesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.type = const Value.absent(),
    this.currency = const Value.absent(),
    this.fyStartMonth = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.syncState = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  WorkspacesCompanion.insert({
    required String id,
    required String name,
    required String type,
    this.currency = const Value.absent(),
    this.fyStartMonth = const Value.absent(),
    required int createdAt,
    required int updatedAt,
    this.syncState = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       type = Value(type),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<Workspace> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? type,
    Expression<String>? currency,
    Expression<int>? fyStartMonth,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<String>? syncState,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (type != null) 'type': type,
      if (currency != null) 'currency': currency,
      if (fyStartMonth != null) 'fy_start_month': fyStartMonth,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (syncState != null) 'sync_state': syncState,
      if (rowid != null) 'rowid': rowid,
    });
  }

  WorkspacesCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? type,
    Value<String>? currency,
    Value<int>? fyStartMonth,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<String>? syncState,
    Value<int>? rowid,
  }) {
    return WorkspacesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      currency: currency ?? this.currency,
      fyStartMonth: fyStartMonth ?? this.fyStartMonth,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncState: syncState ?? this.syncState,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (fyStartMonth.present) {
      map['fy_start_month'] = Variable<int>(fyStartMonth.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (syncState.present) {
      map['sync_state'] = Variable<String>(syncState.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WorkspacesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('type: $type, ')
          ..write('currency: $currency, ')
          ..write('fyStartMonth: $fyStartMonth, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('syncState: $syncState, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $FamilyMembersTable extends FamilyMembers
    with TableInfo<$FamilyMembersTable, FamilyMember> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FamilyMembersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _workspaceIdMeta = const VerificationMeta(
    'workspaceId',
  );
  @override
  late final GeneratedColumn<String> workspaceId = GeneratedColumn<String>(
    'workspace_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES workspaces (id) ON DELETE CASCADE',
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
  static const VerificationMeta _roleMeta = const VerificationMeta('role');
  @override
  late final GeneratedColumn<String> role = GeneratedColumn<String>(
    'role',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _authUserIdMeta = const VerificationMeta(
    'authUserId',
  );
  @override
  late final GeneratedColumn<String> authUserId = GeneratedColumn<String>(
    'auth_user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _relationshipMeta = const VerificationMeta(
    'relationship',
  );
  @override
  late final GeneratedColumn<String> relationship = GeneratedColumn<String>(
    'relationship',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('Self'),
  );
  static const VerificationMeta _colorHexMeta = const VerificationMeta(
    'colorHex',
  );
  @override
  late final GeneratedColumn<String> colorHex = GeneratedColumn<String>(
    'color_hex',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('#0E7C66'),
  );
  static const VerificationMeta _monthlyAllowancePaiseMeta =
      const VerificationMeta('monthlyAllowancePaise');
  @override
  late final GeneratedColumn<int> monthlyAllowancePaise = GeneratedColumn<int>(
    'monthly_allowance_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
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
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _syncStateMeta = const VerificationMeta(
    'syncState',
  );
  @override
  late final GeneratedColumn<String> syncState = GeneratedColumn<String>(
    'sync_state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('LOCAL_ONLY'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    workspaceId,
    name,
    role,
    authUserId,
    relationship,
    colorHex,
    monthlyAllowancePaise,
    isActive,
    updatedAt,
    syncState,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'family_members';
  @override
  VerificationContext validateIntegrity(
    Insertable<FamilyMember> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('workspace_id')) {
      context.handle(
        _workspaceIdMeta,
        workspaceId.isAcceptableOrUnknown(
          data['workspace_id']!,
          _workspaceIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_workspaceIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('role')) {
      context.handle(
        _roleMeta,
        role.isAcceptableOrUnknown(data['role']!, _roleMeta),
      );
    } else if (isInserting) {
      context.missing(_roleMeta);
    }
    if (data.containsKey('auth_user_id')) {
      context.handle(
        _authUserIdMeta,
        authUserId.isAcceptableOrUnknown(
          data['auth_user_id']!,
          _authUserIdMeta,
        ),
      );
    }
    if (data.containsKey('relationship')) {
      context.handle(
        _relationshipMeta,
        relationship.isAcceptableOrUnknown(
          data['relationship']!,
          _relationshipMeta,
        ),
      );
    }
    if (data.containsKey('color_hex')) {
      context.handle(
        _colorHexMeta,
        colorHex.isAcceptableOrUnknown(data['color_hex']!, _colorHexMeta),
      );
    }
    if (data.containsKey('monthly_allowance_paise')) {
      context.handle(
        _monthlyAllowancePaiseMeta,
        monthlyAllowancePaise.isAcceptableOrUnknown(
          data['monthly_allowance_paise']!,
          _monthlyAllowancePaiseMeta,
        ),
      );
    }
    if (data.containsKey('is_active')) {
      context.handle(
        _isActiveMeta,
        isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('sync_state')) {
      context.handle(
        _syncStateMeta,
        syncState.isAcceptableOrUnknown(data['sync_state']!, _syncStateMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FamilyMember map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FamilyMember(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      workspaceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}workspace_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      role: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}role'],
      )!,
      authUserId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}auth_user_id'],
      )!,
      relationship: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}relationship'],
      )!,
      colorHex: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}color_hex'],
      )!,
      monthlyAllowancePaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}monthly_allowance_paise'],
      )!,
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_active'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
      syncState: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_state'],
      )!,
    );
  }

  @override
  $FamilyMembersTable createAlias(String alias) {
    return $FamilyMembersTable(attachedDatabase, alias);
  }
}

class FamilyMember extends DataClass implements Insertable<FamilyMember> {
  final String id;
  final String workspaceId;
  final String name;
  final String role;
  final String authUserId;
  final String relationship;
  final String colorHex;
  final int monthlyAllowancePaise;
  final bool isActive;
  final int updatedAt;
  final String syncState;
  const FamilyMember({
    required this.id,
    required this.workspaceId,
    required this.name,
    required this.role,
    required this.authUserId,
    required this.relationship,
    required this.colorHex,
    required this.monthlyAllowancePaise,
    required this.isActive,
    required this.updatedAt,
    required this.syncState,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['workspace_id'] = Variable<String>(workspaceId);
    map['name'] = Variable<String>(name);
    map['role'] = Variable<String>(role);
    map['auth_user_id'] = Variable<String>(authUserId);
    map['relationship'] = Variable<String>(relationship);
    map['color_hex'] = Variable<String>(colorHex);
    map['monthly_allowance_paise'] = Variable<int>(monthlyAllowancePaise);
    map['is_active'] = Variable<bool>(isActive);
    map['updated_at'] = Variable<int>(updatedAt);
    map['sync_state'] = Variable<String>(syncState);
    return map;
  }

  FamilyMembersCompanion toCompanion(bool nullToAbsent) {
    return FamilyMembersCompanion(
      id: Value(id),
      workspaceId: Value(workspaceId),
      name: Value(name),
      role: Value(role),
      authUserId: Value(authUserId),
      relationship: Value(relationship),
      colorHex: Value(colorHex),
      monthlyAllowancePaise: Value(monthlyAllowancePaise),
      isActive: Value(isActive),
      updatedAt: Value(updatedAt),
      syncState: Value(syncState),
    );
  }

  factory FamilyMember.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FamilyMember(
      id: serializer.fromJson<String>(json['id']),
      workspaceId: serializer.fromJson<String>(json['workspaceId']),
      name: serializer.fromJson<String>(json['name']),
      role: serializer.fromJson<String>(json['role']),
      authUserId: serializer.fromJson<String>(json['authUserId']),
      relationship: serializer.fromJson<String>(json['relationship']),
      colorHex: serializer.fromJson<String>(json['colorHex']),
      monthlyAllowancePaise: serializer.fromJson<int>(
        json['monthlyAllowancePaise'],
      ),
      isActive: serializer.fromJson<bool>(json['isActive']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      syncState: serializer.fromJson<String>(json['syncState']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'workspaceId': serializer.toJson<String>(workspaceId),
      'name': serializer.toJson<String>(name),
      'role': serializer.toJson<String>(role),
      'authUserId': serializer.toJson<String>(authUserId),
      'relationship': serializer.toJson<String>(relationship),
      'colorHex': serializer.toJson<String>(colorHex),
      'monthlyAllowancePaise': serializer.toJson<int>(monthlyAllowancePaise),
      'isActive': serializer.toJson<bool>(isActive),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'syncState': serializer.toJson<String>(syncState),
    };
  }

  FamilyMember copyWith({
    String? id,
    String? workspaceId,
    String? name,
    String? role,
    String? authUserId,
    String? relationship,
    String? colorHex,
    int? monthlyAllowancePaise,
    bool? isActive,
    int? updatedAt,
    String? syncState,
  }) => FamilyMember(
    id: id ?? this.id,
    workspaceId: workspaceId ?? this.workspaceId,
    name: name ?? this.name,
    role: role ?? this.role,
    authUserId: authUserId ?? this.authUserId,
    relationship: relationship ?? this.relationship,
    colorHex: colorHex ?? this.colorHex,
    monthlyAllowancePaise: monthlyAllowancePaise ?? this.monthlyAllowancePaise,
    isActive: isActive ?? this.isActive,
    updatedAt: updatedAt ?? this.updatedAt,
    syncState: syncState ?? this.syncState,
  );
  FamilyMember copyWithCompanion(FamilyMembersCompanion data) {
    return FamilyMember(
      id: data.id.present ? data.id.value : this.id,
      workspaceId: data.workspaceId.present
          ? data.workspaceId.value
          : this.workspaceId,
      name: data.name.present ? data.name.value : this.name,
      role: data.role.present ? data.role.value : this.role,
      authUserId: data.authUserId.present
          ? data.authUserId.value
          : this.authUserId,
      relationship: data.relationship.present
          ? data.relationship.value
          : this.relationship,
      colorHex: data.colorHex.present ? data.colorHex.value : this.colorHex,
      monthlyAllowancePaise: data.monthlyAllowancePaise.present
          ? data.monthlyAllowancePaise.value
          : this.monthlyAllowancePaise,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      syncState: data.syncState.present ? data.syncState.value : this.syncState,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FamilyMember(')
          ..write('id: $id, ')
          ..write('workspaceId: $workspaceId, ')
          ..write('name: $name, ')
          ..write('role: $role, ')
          ..write('authUserId: $authUserId, ')
          ..write('relationship: $relationship, ')
          ..write('colorHex: $colorHex, ')
          ..write('monthlyAllowancePaise: $monthlyAllowancePaise, ')
          ..write('isActive: $isActive, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('syncState: $syncState')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    workspaceId,
    name,
    role,
    authUserId,
    relationship,
    colorHex,
    monthlyAllowancePaise,
    isActive,
    updatedAt,
    syncState,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FamilyMember &&
          other.id == this.id &&
          other.workspaceId == this.workspaceId &&
          other.name == this.name &&
          other.role == this.role &&
          other.authUserId == this.authUserId &&
          other.relationship == this.relationship &&
          other.colorHex == this.colorHex &&
          other.monthlyAllowancePaise == this.monthlyAllowancePaise &&
          other.isActive == this.isActive &&
          other.updatedAt == this.updatedAt &&
          other.syncState == this.syncState);
}

class FamilyMembersCompanion extends UpdateCompanion<FamilyMember> {
  final Value<String> id;
  final Value<String> workspaceId;
  final Value<String> name;
  final Value<String> role;
  final Value<String> authUserId;
  final Value<String> relationship;
  final Value<String> colorHex;
  final Value<int> monthlyAllowancePaise;
  final Value<bool> isActive;
  final Value<int> updatedAt;
  final Value<String> syncState;
  final Value<int> rowid;
  const FamilyMembersCompanion({
    this.id = const Value.absent(),
    this.workspaceId = const Value.absent(),
    this.name = const Value.absent(),
    this.role = const Value.absent(),
    this.authUserId = const Value.absent(),
    this.relationship = const Value.absent(),
    this.colorHex = const Value.absent(),
    this.monthlyAllowancePaise = const Value.absent(),
    this.isActive = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.syncState = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FamilyMembersCompanion.insert({
    required String id,
    required String workspaceId,
    required String name,
    required String role,
    this.authUserId = const Value.absent(),
    this.relationship = const Value.absent(),
    this.colorHex = const Value.absent(),
    this.monthlyAllowancePaise = const Value.absent(),
    this.isActive = const Value.absent(),
    required int updatedAt,
    this.syncState = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       workspaceId = Value(workspaceId),
       name = Value(name),
       role = Value(role),
       updatedAt = Value(updatedAt);
  static Insertable<FamilyMember> custom({
    Expression<String>? id,
    Expression<String>? workspaceId,
    Expression<String>? name,
    Expression<String>? role,
    Expression<String>? authUserId,
    Expression<String>? relationship,
    Expression<String>? colorHex,
    Expression<int>? monthlyAllowancePaise,
    Expression<bool>? isActive,
    Expression<int>? updatedAt,
    Expression<String>? syncState,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (workspaceId != null) 'workspace_id': workspaceId,
      if (name != null) 'name': name,
      if (role != null) 'role': role,
      if (authUserId != null) 'auth_user_id': authUserId,
      if (relationship != null) 'relationship': relationship,
      if (colorHex != null) 'color_hex': colorHex,
      if (monthlyAllowancePaise != null)
        'monthly_allowance_paise': monthlyAllowancePaise,
      if (isActive != null) 'is_active': isActive,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (syncState != null) 'sync_state': syncState,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FamilyMembersCompanion copyWith({
    Value<String>? id,
    Value<String>? workspaceId,
    Value<String>? name,
    Value<String>? role,
    Value<String>? authUserId,
    Value<String>? relationship,
    Value<String>? colorHex,
    Value<int>? monthlyAllowancePaise,
    Value<bool>? isActive,
    Value<int>? updatedAt,
    Value<String>? syncState,
    Value<int>? rowid,
  }) {
    return FamilyMembersCompanion(
      id: id ?? this.id,
      workspaceId: workspaceId ?? this.workspaceId,
      name: name ?? this.name,
      role: role ?? this.role,
      authUserId: authUserId ?? this.authUserId,
      relationship: relationship ?? this.relationship,
      colorHex: colorHex ?? this.colorHex,
      monthlyAllowancePaise:
          monthlyAllowancePaise ?? this.monthlyAllowancePaise,
      isActive: isActive ?? this.isActive,
      updatedAt: updatedAt ?? this.updatedAt,
      syncState: syncState ?? this.syncState,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (workspaceId.present) {
      map['workspace_id'] = Variable<String>(workspaceId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (role.present) {
      map['role'] = Variable<String>(role.value);
    }
    if (authUserId.present) {
      map['auth_user_id'] = Variable<String>(authUserId.value);
    }
    if (relationship.present) {
      map['relationship'] = Variable<String>(relationship.value);
    }
    if (colorHex.present) {
      map['color_hex'] = Variable<String>(colorHex.value);
    }
    if (monthlyAllowancePaise.present) {
      map['monthly_allowance_paise'] = Variable<int>(
        monthlyAllowancePaise.value,
      );
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (syncState.present) {
      map['sync_state'] = Variable<String>(syncState.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FamilyMembersCompanion(')
          ..write('id: $id, ')
          ..write('workspaceId: $workspaceId, ')
          ..write('name: $name, ')
          ..write('role: $role, ')
          ..write('authUserId: $authUserId, ')
          ..write('relationship: $relationship, ')
          ..write('colorHex: $colorHex, ')
          ..write('monthlyAllowancePaise: $monthlyAllowancePaise, ')
          ..write('isActive: $isActive, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('syncState: $syncState, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AccountsTable extends Accounts with TableInfo<$AccountsTable, Account> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AccountsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _workspaceIdMeta = const VerificationMeta(
    'workspaceId',
  );
  @override
  late final GeneratedColumn<String> workspaceId = GeneratedColumn<String>(
    'workspace_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES workspaces (id) ON DELETE CASCADE',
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
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _institutionMeta = const VerificationMeta(
    'institution',
  );
  @override
  late final GeneratedColumn<String> institution = GeneratedColumn<String>(
    'institution',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _lastFourDigitsMeta = const VerificationMeta(
    'lastFourDigits',
  );
  @override
  late final GeneratedColumn<String> lastFourDigits = GeneratedColumn<String>(
    'last_four_digits',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _creditLimitPaiseMeta = const VerificationMeta(
    'creditLimitPaise',
  );
  @override
  late final GeneratedColumn<int> creditLimitPaise = GeneratedColumn<int>(
    'credit_limit_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _isDefaultCashMeta = const VerificationMeta(
    'isDefaultCash',
  );
  @override
  late final GeneratedColumn<bool> isDefaultCash = GeneratedColumn<bool>(
    'is_default_cash',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_default_cash" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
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
  static const VerificationMeta _ownerMemberIdMeta = const VerificationMeta(
    'ownerMemberId',
  );
  @override
  late final GeneratedColumn<String> ownerMemberId = GeneratedColumn<String>(
    'owner_member_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _visibilityMeta = const VerificationMeta(
    'visibility',
  );
  @override
  late final GeneratedColumn<String> visibility = GeneratedColumn<String>(
    'visibility',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('FULLY_SHARED'),
  );
  static const VerificationMeta _sharedWithCsvMeta = const VerificationMeta(
    'sharedWithCsv',
  );
  @override
  late final GeneratedColumn<String> sharedWithCsv = GeneratedColumn<String>(
    'shared_with_csv',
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
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _syncStateMeta = const VerificationMeta(
    'syncState',
  );
  @override
  late final GeneratedColumn<String> syncState = GeneratedColumn<String>(
    'sync_state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('LOCAL_ONLY'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    workspaceId,
    name,
    type,
    institution,
    lastFourDigits,
    creditLimitPaise,
    isDefaultCash,
    isActive,
    ownerMemberId,
    visibility,
    sharedWithCsv,
    updatedAt,
    syncState,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'accounts';
  @override
  VerificationContext validateIntegrity(
    Insertable<Account> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('workspace_id')) {
      context.handle(
        _workspaceIdMeta,
        workspaceId.isAcceptableOrUnknown(
          data['workspace_id']!,
          _workspaceIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_workspaceIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('institution')) {
      context.handle(
        _institutionMeta,
        institution.isAcceptableOrUnknown(
          data['institution']!,
          _institutionMeta,
        ),
      );
    }
    if (data.containsKey('last_four_digits')) {
      context.handle(
        _lastFourDigitsMeta,
        lastFourDigits.isAcceptableOrUnknown(
          data['last_four_digits']!,
          _lastFourDigitsMeta,
        ),
      );
    }
    if (data.containsKey('credit_limit_paise')) {
      context.handle(
        _creditLimitPaiseMeta,
        creditLimitPaise.isAcceptableOrUnknown(
          data['credit_limit_paise']!,
          _creditLimitPaiseMeta,
        ),
      );
    }
    if (data.containsKey('is_default_cash')) {
      context.handle(
        _isDefaultCashMeta,
        isDefaultCash.isAcceptableOrUnknown(
          data['is_default_cash']!,
          _isDefaultCashMeta,
        ),
      );
    }
    if (data.containsKey('is_active')) {
      context.handle(
        _isActiveMeta,
        isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta),
      );
    }
    if (data.containsKey('owner_member_id')) {
      context.handle(
        _ownerMemberIdMeta,
        ownerMemberId.isAcceptableOrUnknown(
          data['owner_member_id']!,
          _ownerMemberIdMeta,
        ),
      );
    }
    if (data.containsKey('visibility')) {
      context.handle(
        _visibilityMeta,
        visibility.isAcceptableOrUnknown(data['visibility']!, _visibilityMeta),
      );
    }
    if (data.containsKey('shared_with_csv')) {
      context.handle(
        _sharedWithCsvMeta,
        sharedWithCsv.isAcceptableOrUnknown(
          data['shared_with_csv']!,
          _sharedWithCsvMeta,
        ),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('sync_state')) {
      context.handle(
        _syncStateMeta,
        syncState.isAcceptableOrUnknown(data['sync_state']!, _syncStateMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Account map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Account(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      workspaceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}workspace_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      institution: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}institution'],
      )!,
      lastFourDigits: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_four_digits'],
      )!,
      creditLimitPaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}credit_limit_paise'],
      )!,
      isDefaultCash: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_default_cash'],
      )!,
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_active'],
      )!,
      ownerMemberId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_member_id'],
      )!,
      visibility: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}visibility'],
      )!,
      sharedWithCsv: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}shared_with_csv'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
      syncState: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_state'],
      )!,
    );
  }

  @override
  $AccountsTable createAlias(String alias) {
    return $AccountsTable(attachedDatabase, alias);
  }
}

class Account extends DataClass implements Insertable<Account> {
  final String id;
  final String workspaceId;
  final String name;
  final String type;
  final String institution;
  final String lastFourDigits;
  final int creditLimitPaise;
  final bool isDefaultCash;
  final bool isActive;
  final String ownerMemberId;
  final String visibility;
  final String sharedWithCsv;
  final int updatedAt;
  final String syncState;
  const Account({
    required this.id,
    required this.workspaceId,
    required this.name,
    required this.type,
    required this.institution,
    required this.lastFourDigits,
    required this.creditLimitPaise,
    required this.isDefaultCash,
    required this.isActive,
    required this.ownerMemberId,
    required this.visibility,
    required this.sharedWithCsv,
    required this.updatedAt,
    required this.syncState,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['workspace_id'] = Variable<String>(workspaceId);
    map['name'] = Variable<String>(name);
    map['type'] = Variable<String>(type);
    map['institution'] = Variable<String>(institution);
    map['last_four_digits'] = Variable<String>(lastFourDigits);
    map['credit_limit_paise'] = Variable<int>(creditLimitPaise);
    map['is_default_cash'] = Variable<bool>(isDefaultCash);
    map['is_active'] = Variable<bool>(isActive);
    map['owner_member_id'] = Variable<String>(ownerMemberId);
    map['visibility'] = Variable<String>(visibility);
    map['shared_with_csv'] = Variable<String>(sharedWithCsv);
    map['updated_at'] = Variable<int>(updatedAt);
    map['sync_state'] = Variable<String>(syncState);
    return map;
  }

  AccountsCompanion toCompanion(bool nullToAbsent) {
    return AccountsCompanion(
      id: Value(id),
      workspaceId: Value(workspaceId),
      name: Value(name),
      type: Value(type),
      institution: Value(institution),
      lastFourDigits: Value(lastFourDigits),
      creditLimitPaise: Value(creditLimitPaise),
      isDefaultCash: Value(isDefaultCash),
      isActive: Value(isActive),
      ownerMemberId: Value(ownerMemberId),
      visibility: Value(visibility),
      sharedWithCsv: Value(sharedWithCsv),
      updatedAt: Value(updatedAt),
      syncState: Value(syncState),
    );
  }

  factory Account.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Account(
      id: serializer.fromJson<String>(json['id']),
      workspaceId: serializer.fromJson<String>(json['workspaceId']),
      name: serializer.fromJson<String>(json['name']),
      type: serializer.fromJson<String>(json['type']),
      institution: serializer.fromJson<String>(json['institution']),
      lastFourDigits: serializer.fromJson<String>(json['lastFourDigits']),
      creditLimitPaise: serializer.fromJson<int>(json['creditLimitPaise']),
      isDefaultCash: serializer.fromJson<bool>(json['isDefaultCash']),
      isActive: serializer.fromJson<bool>(json['isActive']),
      ownerMemberId: serializer.fromJson<String>(json['ownerMemberId']),
      visibility: serializer.fromJson<String>(json['visibility']),
      sharedWithCsv: serializer.fromJson<String>(json['sharedWithCsv']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      syncState: serializer.fromJson<String>(json['syncState']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'workspaceId': serializer.toJson<String>(workspaceId),
      'name': serializer.toJson<String>(name),
      'type': serializer.toJson<String>(type),
      'institution': serializer.toJson<String>(institution),
      'lastFourDigits': serializer.toJson<String>(lastFourDigits),
      'creditLimitPaise': serializer.toJson<int>(creditLimitPaise),
      'isDefaultCash': serializer.toJson<bool>(isDefaultCash),
      'isActive': serializer.toJson<bool>(isActive),
      'ownerMemberId': serializer.toJson<String>(ownerMemberId),
      'visibility': serializer.toJson<String>(visibility),
      'sharedWithCsv': serializer.toJson<String>(sharedWithCsv),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'syncState': serializer.toJson<String>(syncState),
    };
  }

  Account copyWith({
    String? id,
    String? workspaceId,
    String? name,
    String? type,
    String? institution,
    String? lastFourDigits,
    int? creditLimitPaise,
    bool? isDefaultCash,
    bool? isActive,
    String? ownerMemberId,
    String? visibility,
    String? sharedWithCsv,
    int? updatedAt,
    String? syncState,
  }) => Account(
    id: id ?? this.id,
    workspaceId: workspaceId ?? this.workspaceId,
    name: name ?? this.name,
    type: type ?? this.type,
    institution: institution ?? this.institution,
    lastFourDigits: lastFourDigits ?? this.lastFourDigits,
    creditLimitPaise: creditLimitPaise ?? this.creditLimitPaise,
    isDefaultCash: isDefaultCash ?? this.isDefaultCash,
    isActive: isActive ?? this.isActive,
    ownerMemberId: ownerMemberId ?? this.ownerMemberId,
    visibility: visibility ?? this.visibility,
    sharedWithCsv: sharedWithCsv ?? this.sharedWithCsv,
    updatedAt: updatedAt ?? this.updatedAt,
    syncState: syncState ?? this.syncState,
  );
  Account copyWithCompanion(AccountsCompanion data) {
    return Account(
      id: data.id.present ? data.id.value : this.id,
      workspaceId: data.workspaceId.present
          ? data.workspaceId.value
          : this.workspaceId,
      name: data.name.present ? data.name.value : this.name,
      type: data.type.present ? data.type.value : this.type,
      institution: data.institution.present
          ? data.institution.value
          : this.institution,
      lastFourDigits: data.lastFourDigits.present
          ? data.lastFourDigits.value
          : this.lastFourDigits,
      creditLimitPaise: data.creditLimitPaise.present
          ? data.creditLimitPaise.value
          : this.creditLimitPaise,
      isDefaultCash: data.isDefaultCash.present
          ? data.isDefaultCash.value
          : this.isDefaultCash,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      ownerMemberId: data.ownerMemberId.present
          ? data.ownerMemberId.value
          : this.ownerMemberId,
      visibility: data.visibility.present
          ? data.visibility.value
          : this.visibility,
      sharedWithCsv: data.sharedWithCsv.present
          ? data.sharedWithCsv.value
          : this.sharedWithCsv,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      syncState: data.syncState.present ? data.syncState.value : this.syncState,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Account(')
          ..write('id: $id, ')
          ..write('workspaceId: $workspaceId, ')
          ..write('name: $name, ')
          ..write('type: $type, ')
          ..write('institution: $institution, ')
          ..write('lastFourDigits: $lastFourDigits, ')
          ..write('creditLimitPaise: $creditLimitPaise, ')
          ..write('isDefaultCash: $isDefaultCash, ')
          ..write('isActive: $isActive, ')
          ..write('ownerMemberId: $ownerMemberId, ')
          ..write('visibility: $visibility, ')
          ..write('sharedWithCsv: $sharedWithCsv, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('syncState: $syncState')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    workspaceId,
    name,
    type,
    institution,
    lastFourDigits,
    creditLimitPaise,
    isDefaultCash,
    isActive,
    ownerMemberId,
    visibility,
    sharedWithCsv,
    updatedAt,
    syncState,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Account &&
          other.id == this.id &&
          other.workspaceId == this.workspaceId &&
          other.name == this.name &&
          other.type == this.type &&
          other.institution == this.institution &&
          other.lastFourDigits == this.lastFourDigits &&
          other.creditLimitPaise == this.creditLimitPaise &&
          other.isDefaultCash == this.isDefaultCash &&
          other.isActive == this.isActive &&
          other.ownerMemberId == this.ownerMemberId &&
          other.visibility == this.visibility &&
          other.sharedWithCsv == this.sharedWithCsv &&
          other.updatedAt == this.updatedAt &&
          other.syncState == this.syncState);
}

class AccountsCompanion extends UpdateCompanion<Account> {
  final Value<String> id;
  final Value<String> workspaceId;
  final Value<String> name;
  final Value<String> type;
  final Value<String> institution;
  final Value<String> lastFourDigits;
  final Value<int> creditLimitPaise;
  final Value<bool> isDefaultCash;
  final Value<bool> isActive;
  final Value<String> ownerMemberId;
  final Value<String> visibility;
  final Value<String> sharedWithCsv;
  final Value<int> updatedAt;
  final Value<String> syncState;
  final Value<int> rowid;
  const AccountsCompanion({
    this.id = const Value.absent(),
    this.workspaceId = const Value.absent(),
    this.name = const Value.absent(),
    this.type = const Value.absent(),
    this.institution = const Value.absent(),
    this.lastFourDigits = const Value.absent(),
    this.creditLimitPaise = const Value.absent(),
    this.isDefaultCash = const Value.absent(),
    this.isActive = const Value.absent(),
    this.ownerMemberId = const Value.absent(),
    this.visibility = const Value.absent(),
    this.sharedWithCsv = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.syncState = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AccountsCompanion.insert({
    required String id,
    required String workspaceId,
    required String name,
    required String type,
    this.institution = const Value.absent(),
    this.lastFourDigits = const Value.absent(),
    this.creditLimitPaise = const Value.absent(),
    this.isDefaultCash = const Value.absent(),
    this.isActive = const Value.absent(),
    this.ownerMemberId = const Value.absent(),
    this.visibility = const Value.absent(),
    this.sharedWithCsv = const Value.absent(),
    required int updatedAt,
    this.syncState = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       workspaceId = Value(workspaceId),
       name = Value(name),
       type = Value(type),
       updatedAt = Value(updatedAt);
  static Insertable<Account> custom({
    Expression<String>? id,
    Expression<String>? workspaceId,
    Expression<String>? name,
    Expression<String>? type,
    Expression<String>? institution,
    Expression<String>? lastFourDigits,
    Expression<int>? creditLimitPaise,
    Expression<bool>? isDefaultCash,
    Expression<bool>? isActive,
    Expression<String>? ownerMemberId,
    Expression<String>? visibility,
    Expression<String>? sharedWithCsv,
    Expression<int>? updatedAt,
    Expression<String>? syncState,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (workspaceId != null) 'workspace_id': workspaceId,
      if (name != null) 'name': name,
      if (type != null) 'type': type,
      if (institution != null) 'institution': institution,
      if (lastFourDigits != null) 'last_four_digits': lastFourDigits,
      if (creditLimitPaise != null) 'credit_limit_paise': creditLimitPaise,
      if (isDefaultCash != null) 'is_default_cash': isDefaultCash,
      if (isActive != null) 'is_active': isActive,
      if (ownerMemberId != null) 'owner_member_id': ownerMemberId,
      if (visibility != null) 'visibility': visibility,
      if (sharedWithCsv != null) 'shared_with_csv': sharedWithCsv,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (syncState != null) 'sync_state': syncState,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AccountsCompanion copyWith({
    Value<String>? id,
    Value<String>? workspaceId,
    Value<String>? name,
    Value<String>? type,
    Value<String>? institution,
    Value<String>? lastFourDigits,
    Value<int>? creditLimitPaise,
    Value<bool>? isDefaultCash,
    Value<bool>? isActive,
    Value<String>? ownerMemberId,
    Value<String>? visibility,
    Value<String>? sharedWithCsv,
    Value<int>? updatedAt,
    Value<String>? syncState,
    Value<int>? rowid,
  }) {
    return AccountsCompanion(
      id: id ?? this.id,
      workspaceId: workspaceId ?? this.workspaceId,
      name: name ?? this.name,
      type: type ?? this.type,
      institution: institution ?? this.institution,
      lastFourDigits: lastFourDigits ?? this.lastFourDigits,
      creditLimitPaise: creditLimitPaise ?? this.creditLimitPaise,
      isDefaultCash: isDefaultCash ?? this.isDefaultCash,
      isActive: isActive ?? this.isActive,
      ownerMemberId: ownerMemberId ?? this.ownerMemberId,
      visibility: visibility ?? this.visibility,
      sharedWithCsv: sharedWithCsv ?? this.sharedWithCsv,
      updatedAt: updatedAt ?? this.updatedAt,
      syncState: syncState ?? this.syncState,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (workspaceId.present) {
      map['workspace_id'] = Variable<String>(workspaceId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (institution.present) {
      map['institution'] = Variable<String>(institution.value);
    }
    if (lastFourDigits.present) {
      map['last_four_digits'] = Variable<String>(lastFourDigits.value);
    }
    if (creditLimitPaise.present) {
      map['credit_limit_paise'] = Variable<int>(creditLimitPaise.value);
    }
    if (isDefaultCash.present) {
      map['is_default_cash'] = Variable<bool>(isDefaultCash.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    if (ownerMemberId.present) {
      map['owner_member_id'] = Variable<String>(ownerMemberId.value);
    }
    if (visibility.present) {
      map['visibility'] = Variable<String>(visibility.value);
    }
    if (sharedWithCsv.present) {
      map['shared_with_csv'] = Variable<String>(sharedWithCsv.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (syncState.present) {
      map['sync_state'] = Variable<String>(syncState.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AccountsCompanion(')
          ..write('id: $id, ')
          ..write('workspaceId: $workspaceId, ')
          ..write('name: $name, ')
          ..write('type: $type, ')
          ..write('institution: $institution, ')
          ..write('lastFourDigits: $lastFourDigits, ')
          ..write('creditLimitPaise: $creditLimitPaise, ')
          ..write('isDefaultCash: $isDefaultCash, ')
          ..write('isActive: $isActive, ')
          ..write('ownerMemberId: $ownerMemberId, ')
          ..write('visibility: $visibility, ')
          ..write('sharedWithCsv: $sharedWithCsv, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('syncState: $syncState, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $JournalEntriesTable extends JournalEntries
    with TableInfo<$JournalEntriesTable, JournalEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $JournalEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _workspaceIdMeta = const VerificationMeta(
    'workspaceId',
  );
  @override
  late final GeneratedColumn<String> workspaceId = GeneratedColumn<String>(
    'workspace_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES workspaces (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _timestampMillisMeta = const VerificationMeta(
    'timestampMillis',
  );
  @override
  late final GeneratedColumn<int> timestampMillis = GeneratedColumn<int>(
    'timestamp_millis',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _merchantMeta = const VerificationMeta(
    'merchant',
  );
  @override
  late final GeneratedColumn<String> merchant = GeneratedColumn<String>(
    'merchant',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _paymentMethodMeta = const VerificationMeta(
    'paymentMethod',
  );
  @override
  late final GeneratedColumn<String> paymentMethod = GeneratedColumn<String>(
    'payment_method',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('upi'),
  );
  static const VerificationMeta _referenceIdMeta = const VerificationMeta(
    'referenceId',
  );
  @override
  late final GeneratedColumn<String> referenceId = GeneratedColumn<String>(
    'reference_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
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
  static const VerificationMeta _tagsCsvMeta = const VerificationMeta(
    'tagsCsv',
  );
  @override
  late final GeneratedColumn<String> tagsCsv = GeneratedColumn<String>(
    'tags_csv',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _memberIdMeta = const VerificationMeta(
    'memberId',
  );
  @override
  late final GeneratedColumn<String> memberId = GeneratedColumn<String>(
    'member_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _ownerMemberIdMeta = const VerificationMeta(
    'ownerMemberId',
  );
  @override
  late final GeneratedColumn<String> ownerMemberId = GeneratedColumn<String>(
    'owner_member_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _visibilityMeta = const VerificationMeta(
    'visibility',
  );
  @override
  late final GeneratedColumn<String> visibility = GeneratedColumn<String>(
    'visibility',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('FULLY_SHARED'),
  );
  static const VerificationMeta _sharedWithCsvMeta = const VerificationMeta(
    'sharedWithCsv',
  );
  @override
  late final GeneratedColumn<String> sharedWithCsv = GeneratedColumn<String>(
    'shared_with_csv',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _importSourceMeta = const VerificationMeta(
    'importSource',
  );
  @override
  late final GeneratedColumn<String> importSource = GeneratedColumn<String>(
    'import_source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('manual'),
  );
  static const VerificationMeta _reconciliationStatusMeta =
      const VerificationMeta('reconciliationStatus');
  @override
  late final GeneratedColumn<String> reconciliationStatus =
      GeneratedColumn<String>(
        'reconciliation_status',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('PENDING'),
      );
  static const VerificationMeta _confidenceScoreMeta = const VerificationMeta(
    'confidenceScore',
  );
  @override
  late final GeneratedColumn<double> confidenceScore = GeneratedColumn<double>(
    'confidence_score',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(1.0),
  );
  static const VerificationMeta _linkedEntryIdMeta = const VerificationMeta(
    'linkedEntryId',
  );
  @override
  late final GeneratedColumn<String> linkedEntryId = GeneratedColumn<String>(
    'linked_entry_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _contentFingerprintMeta =
      const VerificationMeta('contentFingerprint');
  @override
  late final GeneratedColumn<String> contentFingerprint =
      GeneratedColumn<String>(
        'content_fingerprint',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant(''),
      );
  static const VerificationMeta _isDeletedMeta = const VerificationMeta(
    'isDeleted',
  );
  @override
  late final GeneratedColumn<bool> isDeleted = GeneratedColumn<bool>(
    'is_deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _syncStateMeta = const VerificationMeta(
    'syncState',
  );
  @override
  late final GeneratedColumn<String> syncState = GeneratedColumn<String>(
    'sync_state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('LOCAL_ONLY'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    workspaceId,
    timestampMillis,
    kind,
    title,
    merchant,
    paymentMethod,
    referenceId,
    notes,
    tagsCsv,
    memberId,
    ownerMemberId,
    visibility,
    sharedWithCsv,
    importSource,
    reconciliationStatus,
    confidenceScore,
    linkedEntryId,
    contentFingerprint,
    isDeleted,
    updatedAt,
    syncState,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'journal_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<JournalEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('workspace_id')) {
      context.handle(
        _workspaceIdMeta,
        workspaceId.isAcceptableOrUnknown(
          data['workspace_id']!,
          _workspaceIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_workspaceIdMeta);
    }
    if (data.containsKey('timestamp_millis')) {
      context.handle(
        _timestampMillisMeta,
        timestampMillis.isAcceptableOrUnknown(
          data['timestamp_millis']!,
          _timestampMillisMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_timestampMillisMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('merchant')) {
      context.handle(
        _merchantMeta,
        merchant.isAcceptableOrUnknown(data['merchant']!, _merchantMeta),
      );
    }
    if (data.containsKey('payment_method')) {
      context.handle(
        _paymentMethodMeta,
        paymentMethod.isAcceptableOrUnknown(
          data['payment_method']!,
          _paymentMethodMeta,
        ),
      );
    }
    if (data.containsKey('reference_id')) {
      context.handle(
        _referenceIdMeta,
        referenceId.isAcceptableOrUnknown(
          data['reference_id']!,
          _referenceIdMeta,
        ),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('tags_csv')) {
      context.handle(
        _tagsCsvMeta,
        tagsCsv.isAcceptableOrUnknown(data['tags_csv']!, _tagsCsvMeta),
      );
    }
    if (data.containsKey('member_id')) {
      context.handle(
        _memberIdMeta,
        memberId.isAcceptableOrUnknown(data['member_id']!, _memberIdMeta),
      );
    }
    if (data.containsKey('owner_member_id')) {
      context.handle(
        _ownerMemberIdMeta,
        ownerMemberId.isAcceptableOrUnknown(
          data['owner_member_id']!,
          _ownerMemberIdMeta,
        ),
      );
    }
    if (data.containsKey('visibility')) {
      context.handle(
        _visibilityMeta,
        visibility.isAcceptableOrUnknown(data['visibility']!, _visibilityMeta),
      );
    }
    if (data.containsKey('shared_with_csv')) {
      context.handle(
        _sharedWithCsvMeta,
        sharedWithCsv.isAcceptableOrUnknown(
          data['shared_with_csv']!,
          _sharedWithCsvMeta,
        ),
      );
    }
    if (data.containsKey('import_source')) {
      context.handle(
        _importSourceMeta,
        importSource.isAcceptableOrUnknown(
          data['import_source']!,
          _importSourceMeta,
        ),
      );
    }
    if (data.containsKey('reconciliation_status')) {
      context.handle(
        _reconciliationStatusMeta,
        reconciliationStatus.isAcceptableOrUnknown(
          data['reconciliation_status']!,
          _reconciliationStatusMeta,
        ),
      );
    }
    if (data.containsKey('confidence_score')) {
      context.handle(
        _confidenceScoreMeta,
        confidenceScore.isAcceptableOrUnknown(
          data['confidence_score']!,
          _confidenceScoreMeta,
        ),
      );
    }
    if (data.containsKey('linked_entry_id')) {
      context.handle(
        _linkedEntryIdMeta,
        linkedEntryId.isAcceptableOrUnknown(
          data['linked_entry_id']!,
          _linkedEntryIdMeta,
        ),
      );
    }
    if (data.containsKey('content_fingerprint')) {
      context.handle(
        _contentFingerprintMeta,
        contentFingerprint.isAcceptableOrUnknown(
          data['content_fingerprint']!,
          _contentFingerprintMeta,
        ),
      );
    }
    if (data.containsKey('is_deleted')) {
      context.handle(
        _isDeletedMeta,
        isDeleted.isAcceptableOrUnknown(data['is_deleted']!, _isDeletedMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('sync_state')) {
      context.handle(
        _syncStateMeta,
        syncState.isAcceptableOrUnknown(data['sync_state']!, _syncStateMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  JournalEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return JournalEntry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      workspaceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}workspace_id'],
      )!,
      timestampMillis: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}timestamp_millis'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      merchant: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}merchant'],
      )!,
      paymentMethod: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payment_method'],
      )!,
      referenceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reference_id'],
      )!,
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      )!,
      tagsCsv: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tags_csv'],
      )!,
      memberId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}member_id'],
      ),
      ownerMemberId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_member_id'],
      )!,
      visibility: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}visibility'],
      )!,
      sharedWithCsv: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}shared_with_csv'],
      )!,
      importSource: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}import_source'],
      )!,
      reconciliationStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reconciliation_status'],
      )!,
      confidenceScore: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}confidence_score'],
      )!,
      linkedEntryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}linked_entry_id'],
      ),
      contentFingerprint: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}content_fingerprint'],
      )!,
      isDeleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_deleted'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
      syncState: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_state'],
      )!,
    );
  }

  @override
  $JournalEntriesTable createAlias(String alias) {
    return $JournalEntriesTable(attachedDatabase, alias);
  }
}

class JournalEntry extends DataClass implements Insertable<JournalEntry> {
  final String id;
  final String workspaceId;
  final int timestampMillis;
  final String kind;
  final String title;
  final String merchant;
  final String paymentMethod;
  final String referenceId;
  final String notes;
  final String tagsCsv;
  final String? memberId;
  final String ownerMemberId;
  final String visibility;
  final String sharedWithCsv;
  final String importSource;
  final String reconciliationStatus;
  final double confidenceScore;
  final String? linkedEntryId;
  final String contentFingerprint;
  final bool isDeleted;
  final int updatedAt;
  final String syncState;
  const JournalEntry({
    required this.id,
    required this.workspaceId,
    required this.timestampMillis,
    required this.kind,
    required this.title,
    required this.merchant,
    required this.paymentMethod,
    required this.referenceId,
    required this.notes,
    required this.tagsCsv,
    this.memberId,
    required this.ownerMemberId,
    required this.visibility,
    required this.sharedWithCsv,
    required this.importSource,
    required this.reconciliationStatus,
    required this.confidenceScore,
    this.linkedEntryId,
    required this.contentFingerprint,
    required this.isDeleted,
    required this.updatedAt,
    required this.syncState,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['workspace_id'] = Variable<String>(workspaceId);
    map['timestamp_millis'] = Variable<int>(timestampMillis);
    map['kind'] = Variable<String>(kind);
    map['title'] = Variable<String>(title);
    map['merchant'] = Variable<String>(merchant);
    map['payment_method'] = Variable<String>(paymentMethod);
    map['reference_id'] = Variable<String>(referenceId);
    map['notes'] = Variable<String>(notes);
    map['tags_csv'] = Variable<String>(tagsCsv);
    if (!nullToAbsent || memberId != null) {
      map['member_id'] = Variable<String>(memberId);
    }
    map['owner_member_id'] = Variable<String>(ownerMemberId);
    map['visibility'] = Variable<String>(visibility);
    map['shared_with_csv'] = Variable<String>(sharedWithCsv);
    map['import_source'] = Variable<String>(importSource);
    map['reconciliation_status'] = Variable<String>(reconciliationStatus);
    map['confidence_score'] = Variable<double>(confidenceScore);
    if (!nullToAbsent || linkedEntryId != null) {
      map['linked_entry_id'] = Variable<String>(linkedEntryId);
    }
    map['content_fingerprint'] = Variable<String>(contentFingerprint);
    map['is_deleted'] = Variable<bool>(isDeleted);
    map['updated_at'] = Variable<int>(updatedAt);
    map['sync_state'] = Variable<String>(syncState);
    return map;
  }

  JournalEntriesCompanion toCompanion(bool nullToAbsent) {
    return JournalEntriesCompanion(
      id: Value(id),
      workspaceId: Value(workspaceId),
      timestampMillis: Value(timestampMillis),
      kind: Value(kind),
      title: Value(title),
      merchant: Value(merchant),
      paymentMethod: Value(paymentMethod),
      referenceId: Value(referenceId),
      notes: Value(notes),
      tagsCsv: Value(tagsCsv),
      memberId: memberId == null && nullToAbsent
          ? const Value.absent()
          : Value(memberId),
      ownerMemberId: Value(ownerMemberId),
      visibility: Value(visibility),
      sharedWithCsv: Value(sharedWithCsv),
      importSource: Value(importSource),
      reconciliationStatus: Value(reconciliationStatus),
      confidenceScore: Value(confidenceScore),
      linkedEntryId: linkedEntryId == null && nullToAbsent
          ? const Value.absent()
          : Value(linkedEntryId),
      contentFingerprint: Value(contentFingerprint),
      isDeleted: Value(isDeleted),
      updatedAt: Value(updatedAt),
      syncState: Value(syncState),
    );
  }

  factory JournalEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return JournalEntry(
      id: serializer.fromJson<String>(json['id']),
      workspaceId: serializer.fromJson<String>(json['workspaceId']),
      timestampMillis: serializer.fromJson<int>(json['timestampMillis']),
      kind: serializer.fromJson<String>(json['kind']),
      title: serializer.fromJson<String>(json['title']),
      merchant: serializer.fromJson<String>(json['merchant']),
      paymentMethod: serializer.fromJson<String>(json['paymentMethod']),
      referenceId: serializer.fromJson<String>(json['referenceId']),
      notes: serializer.fromJson<String>(json['notes']),
      tagsCsv: serializer.fromJson<String>(json['tagsCsv']),
      memberId: serializer.fromJson<String?>(json['memberId']),
      ownerMemberId: serializer.fromJson<String>(json['ownerMemberId']),
      visibility: serializer.fromJson<String>(json['visibility']),
      sharedWithCsv: serializer.fromJson<String>(json['sharedWithCsv']),
      importSource: serializer.fromJson<String>(json['importSource']),
      reconciliationStatus: serializer.fromJson<String>(
        json['reconciliationStatus'],
      ),
      confidenceScore: serializer.fromJson<double>(json['confidenceScore']),
      linkedEntryId: serializer.fromJson<String?>(json['linkedEntryId']),
      contentFingerprint: serializer.fromJson<String>(
        json['contentFingerprint'],
      ),
      isDeleted: serializer.fromJson<bool>(json['isDeleted']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      syncState: serializer.fromJson<String>(json['syncState']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'workspaceId': serializer.toJson<String>(workspaceId),
      'timestampMillis': serializer.toJson<int>(timestampMillis),
      'kind': serializer.toJson<String>(kind),
      'title': serializer.toJson<String>(title),
      'merchant': serializer.toJson<String>(merchant),
      'paymentMethod': serializer.toJson<String>(paymentMethod),
      'referenceId': serializer.toJson<String>(referenceId),
      'notes': serializer.toJson<String>(notes),
      'tagsCsv': serializer.toJson<String>(tagsCsv),
      'memberId': serializer.toJson<String?>(memberId),
      'ownerMemberId': serializer.toJson<String>(ownerMemberId),
      'visibility': serializer.toJson<String>(visibility),
      'sharedWithCsv': serializer.toJson<String>(sharedWithCsv),
      'importSource': serializer.toJson<String>(importSource),
      'reconciliationStatus': serializer.toJson<String>(reconciliationStatus),
      'confidenceScore': serializer.toJson<double>(confidenceScore),
      'linkedEntryId': serializer.toJson<String?>(linkedEntryId),
      'contentFingerprint': serializer.toJson<String>(contentFingerprint),
      'isDeleted': serializer.toJson<bool>(isDeleted),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'syncState': serializer.toJson<String>(syncState),
    };
  }

  JournalEntry copyWith({
    String? id,
    String? workspaceId,
    int? timestampMillis,
    String? kind,
    String? title,
    String? merchant,
    String? paymentMethod,
    String? referenceId,
    String? notes,
    String? tagsCsv,
    Value<String?> memberId = const Value.absent(),
    String? ownerMemberId,
    String? visibility,
    String? sharedWithCsv,
    String? importSource,
    String? reconciliationStatus,
    double? confidenceScore,
    Value<String?> linkedEntryId = const Value.absent(),
    String? contentFingerprint,
    bool? isDeleted,
    int? updatedAt,
    String? syncState,
  }) => JournalEntry(
    id: id ?? this.id,
    workspaceId: workspaceId ?? this.workspaceId,
    timestampMillis: timestampMillis ?? this.timestampMillis,
    kind: kind ?? this.kind,
    title: title ?? this.title,
    merchant: merchant ?? this.merchant,
    paymentMethod: paymentMethod ?? this.paymentMethod,
    referenceId: referenceId ?? this.referenceId,
    notes: notes ?? this.notes,
    tagsCsv: tagsCsv ?? this.tagsCsv,
    memberId: memberId.present ? memberId.value : this.memberId,
    ownerMemberId: ownerMemberId ?? this.ownerMemberId,
    visibility: visibility ?? this.visibility,
    sharedWithCsv: sharedWithCsv ?? this.sharedWithCsv,
    importSource: importSource ?? this.importSource,
    reconciliationStatus: reconciliationStatus ?? this.reconciliationStatus,
    confidenceScore: confidenceScore ?? this.confidenceScore,
    linkedEntryId: linkedEntryId.present
        ? linkedEntryId.value
        : this.linkedEntryId,
    contentFingerprint: contentFingerprint ?? this.contentFingerprint,
    isDeleted: isDeleted ?? this.isDeleted,
    updatedAt: updatedAt ?? this.updatedAt,
    syncState: syncState ?? this.syncState,
  );
  JournalEntry copyWithCompanion(JournalEntriesCompanion data) {
    return JournalEntry(
      id: data.id.present ? data.id.value : this.id,
      workspaceId: data.workspaceId.present
          ? data.workspaceId.value
          : this.workspaceId,
      timestampMillis: data.timestampMillis.present
          ? data.timestampMillis.value
          : this.timestampMillis,
      kind: data.kind.present ? data.kind.value : this.kind,
      title: data.title.present ? data.title.value : this.title,
      merchant: data.merchant.present ? data.merchant.value : this.merchant,
      paymentMethod: data.paymentMethod.present
          ? data.paymentMethod.value
          : this.paymentMethod,
      referenceId: data.referenceId.present
          ? data.referenceId.value
          : this.referenceId,
      notes: data.notes.present ? data.notes.value : this.notes,
      tagsCsv: data.tagsCsv.present ? data.tagsCsv.value : this.tagsCsv,
      memberId: data.memberId.present ? data.memberId.value : this.memberId,
      ownerMemberId: data.ownerMemberId.present
          ? data.ownerMemberId.value
          : this.ownerMemberId,
      visibility: data.visibility.present
          ? data.visibility.value
          : this.visibility,
      sharedWithCsv: data.sharedWithCsv.present
          ? data.sharedWithCsv.value
          : this.sharedWithCsv,
      importSource: data.importSource.present
          ? data.importSource.value
          : this.importSource,
      reconciliationStatus: data.reconciliationStatus.present
          ? data.reconciliationStatus.value
          : this.reconciliationStatus,
      confidenceScore: data.confidenceScore.present
          ? data.confidenceScore.value
          : this.confidenceScore,
      linkedEntryId: data.linkedEntryId.present
          ? data.linkedEntryId.value
          : this.linkedEntryId,
      contentFingerprint: data.contentFingerprint.present
          ? data.contentFingerprint.value
          : this.contentFingerprint,
      isDeleted: data.isDeleted.present ? data.isDeleted.value : this.isDeleted,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      syncState: data.syncState.present ? data.syncState.value : this.syncState,
    );
  }

  @override
  String toString() {
    return (StringBuffer('JournalEntry(')
          ..write('id: $id, ')
          ..write('workspaceId: $workspaceId, ')
          ..write('timestampMillis: $timestampMillis, ')
          ..write('kind: $kind, ')
          ..write('title: $title, ')
          ..write('merchant: $merchant, ')
          ..write('paymentMethod: $paymentMethod, ')
          ..write('referenceId: $referenceId, ')
          ..write('notes: $notes, ')
          ..write('tagsCsv: $tagsCsv, ')
          ..write('memberId: $memberId, ')
          ..write('ownerMemberId: $ownerMemberId, ')
          ..write('visibility: $visibility, ')
          ..write('sharedWithCsv: $sharedWithCsv, ')
          ..write('importSource: $importSource, ')
          ..write('reconciliationStatus: $reconciliationStatus, ')
          ..write('confidenceScore: $confidenceScore, ')
          ..write('linkedEntryId: $linkedEntryId, ')
          ..write('contentFingerprint: $contentFingerprint, ')
          ..write('isDeleted: $isDeleted, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('syncState: $syncState')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    workspaceId,
    timestampMillis,
    kind,
    title,
    merchant,
    paymentMethod,
    referenceId,
    notes,
    tagsCsv,
    memberId,
    ownerMemberId,
    visibility,
    sharedWithCsv,
    importSource,
    reconciliationStatus,
    confidenceScore,
    linkedEntryId,
    contentFingerprint,
    isDeleted,
    updatedAt,
    syncState,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is JournalEntry &&
          other.id == this.id &&
          other.workspaceId == this.workspaceId &&
          other.timestampMillis == this.timestampMillis &&
          other.kind == this.kind &&
          other.title == this.title &&
          other.merchant == this.merchant &&
          other.paymentMethod == this.paymentMethod &&
          other.referenceId == this.referenceId &&
          other.notes == this.notes &&
          other.tagsCsv == this.tagsCsv &&
          other.memberId == this.memberId &&
          other.ownerMemberId == this.ownerMemberId &&
          other.visibility == this.visibility &&
          other.sharedWithCsv == this.sharedWithCsv &&
          other.importSource == this.importSource &&
          other.reconciliationStatus == this.reconciliationStatus &&
          other.confidenceScore == this.confidenceScore &&
          other.linkedEntryId == this.linkedEntryId &&
          other.contentFingerprint == this.contentFingerprint &&
          other.isDeleted == this.isDeleted &&
          other.updatedAt == this.updatedAt &&
          other.syncState == this.syncState);
}

class JournalEntriesCompanion extends UpdateCompanion<JournalEntry> {
  final Value<String> id;
  final Value<String> workspaceId;
  final Value<int> timestampMillis;
  final Value<String> kind;
  final Value<String> title;
  final Value<String> merchant;
  final Value<String> paymentMethod;
  final Value<String> referenceId;
  final Value<String> notes;
  final Value<String> tagsCsv;
  final Value<String?> memberId;
  final Value<String> ownerMemberId;
  final Value<String> visibility;
  final Value<String> sharedWithCsv;
  final Value<String> importSource;
  final Value<String> reconciliationStatus;
  final Value<double> confidenceScore;
  final Value<String?> linkedEntryId;
  final Value<String> contentFingerprint;
  final Value<bool> isDeleted;
  final Value<int> updatedAt;
  final Value<String> syncState;
  final Value<int> rowid;
  const JournalEntriesCompanion({
    this.id = const Value.absent(),
    this.workspaceId = const Value.absent(),
    this.timestampMillis = const Value.absent(),
    this.kind = const Value.absent(),
    this.title = const Value.absent(),
    this.merchant = const Value.absent(),
    this.paymentMethod = const Value.absent(),
    this.referenceId = const Value.absent(),
    this.notes = const Value.absent(),
    this.tagsCsv = const Value.absent(),
    this.memberId = const Value.absent(),
    this.ownerMemberId = const Value.absent(),
    this.visibility = const Value.absent(),
    this.sharedWithCsv = const Value.absent(),
    this.importSource = const Value.absent(),
    this.reconciliationStatus = const Value.absent(),
    this.confidenceScore = const Value.absent(),
    this.linkedEntryId = const Value.absent(),
    this.contentFingerprint = const Value.absent(),
    this.isDeleted = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.syncState = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  JournalEntriesCompanion.insert({
    required String id,
    required String workspaceId,
    required int timestampMillis,
    required String kind,
    required String title,
    this.merchant = const Value.absent(),
    this.paymentMethod = const Value.absent(),
    this.referenceId = const Value.absent(),
    this.notes = const Value.absent(),
    this.tagsCsv = const Value.absent(),
    this.memberId = const Value.absent(),
    this.ownerMemberId = const Value.absent(),
    this.visibility = const Value.absent(),
    this.sharedWithCsv = const Value.absent(),
    this.importSource = const Value.absent(),
    this.reconciliationStatus = const Value.absent(),
    this.confidenceScore = const Value.absent(),
    this.linkedEntryId = const Value.absent(),
    this.contentFingerprint = const Value.absent(),
    this.isDeleted = const Value.absent(),
    required int updatedAt,
    this.syncState = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       workspaceId = Value(workspaceId),
       timestampMillis = Value(timestampMillis),
       kind = Value(kind),
       title = Value(title),
       updatedAt = Value(updatedAt);
  static Insertable<JournalEntry> custom({
    Expression<String>? id,
    Expression<String>? workspaceId,
    Expression<int>? timestampMillis,
    Expression<String>? kind,
    Expression<String>? title,
    Expression<String>? merchant,
    Expression<String>? paymentMethod,
    Expression<String>? referenceId,
    Expression<String>? notes,
    Expression<String>? tagsCsv,
    Expression<String>? memberId,
    Expression<String>? ownerMemberId,
    Expression<String>? visibility,
    Expression<String>? sharedWithCsv,
    Expression<String>? importSource,
    Expression<String>? reconciliationStatus,
    Expression<double>? confidenceScore,
    Expression<String>? linkedEntryId,
    Expression<String>? contentFingerprint,
    Expression<bool>? isDeleted,
    Expression<int>? updatedAt,
    Expression<String>? syncState,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (workspaceId != null) 'workspace_id': workspaceId,
      if (timestampMillis != null) 'timestamp_millis': timestampMillis,
      if (kind != null) 'kind': kind,
      if (title != null) 'title': title,
      if (merchant != null) 'merchant': merchant,
      if (paymentMethod != null) 'payment_method': paymentMethod,
      if (referenceId != null) 'reference_id': referenceId,
      if (notes != null) 'notes': notes,
      if (tagsCsv != null) 'tags_csv': tagsCsv,
      if (memberId != null) 'member_id': memberId,
      if (ownerMemberId != null) 'owner_member_id': ownerMemberId,
      if (visibility != null) 'visibility': visibility,
      if (sharedWithCsv != null) 'shared_with_csv': sharedWithCsv,
      if (importSource != null) 'import_source': importSource,
      if (reconciliationStatus != null)
        'reconciliation_status': reconciliationStatus,
      if (confidenceScore != null) 'confidence_score': confidenceScore,
      if (linkedEntryId != null) 'linked_entry_id': linkedEntryId,
      if (contentFingerprint != null) 'content_fingerprint': contentFingerprint,
      if (isDeleted != null) 'is_deleted': isDeleted,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (syncState != null) 'sync_state': syncState,
      if (rowid != null) 'rowid': rowid,
    });
  }

  JournalEntriesCompanion copyWith({
    Value<String>? id,
    Value<String>? workspaceId,
    Value<int>? timestampMillis,
    Value<String>? kind,
    Value<String>? title,
    Value<String>? merchant,
    Value<String>? paymentMethod,
    Value<String>? referenceId,
    Value<String>? notes,
    Value<String>? tagsCsv,
    Value<String?>? memberId,
    Value<String>? ownerMemberId,
    Value<String>? visibility,
    Value<String>? sharedWithCsv,
    Value<String>? importSource,
    Value<String>? reconciliationStatus,
    Value<double>? confidenceScore,
    Value<String?>? linkedEntryId,
    Value<String>? contentFingerprint,
    Value<bool>? isDeleted,
    Value<int>? updatedAt,
    Value<String>? syncState,
    Value<int>? rowid,
  }) {
    return JournalEntriesCompanion(
      id: id ?? this.id,
      workspaceId: workspaceId ?? this.workspaceId,
      timestampMillis: timestampMillis ?? this.timestampMillis,
      kind: kind ?? this.kind,
      title: title ?? this.title,
      merchant: merchant ?? this.merchant,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      referenceId: referenceId ?? this.referenceId,
      notes: notes ?? this.notes,
      tagsCsv: tagsCsv ?? this.tagsCsv,
      memberId: memberId ?? this.memberId,
      ownerMemberId: ownerMemberId ?? this.ownerMemberId,
      visibility: visibility ?? this.visibility,
      sharedWithCsv: sharedWithCsv ?? this.sharedWithCsv,
      importSource: importSource ?? this.importSource,
      reconciliationStatus: reconciliationStatus ?? this.reconciliationStatus,
      confidenceScore: confidenceScore ?? this.confidenceScore,
      linkedEntryId: linkedEntryId ?? this.linkedEntryId,
      contentFingerprint: contentFingerprint ?? this.contentFingerprint,
      isDeleted: isDeleted ?? this.isDeleted,
      updatedAt: updatedAt ?? this.updatedAt,
      syncState: syncState ?? this.syncState,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (workspaceId.present) {
      map['workspace_id'] = Variable<String>(workspaceId.value);
    }
    if (timestampMillis.present) {
      map['timestamp_millis'] = Variable<int>(timestampMillis.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (merchant.present) {
      map['merchant'] = Variable<String>(merchant.value);
    }
    if (paymentMethod.present) {
      map['payment_method'] = Variable<String>(paymentMethod.value);
    }
    if (referenceId.present) {
      map['reference_id'] = Variable<String>(referenceId.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (tagsCsv.present) {
      map['tags_csv'] = Variable<String>(tagsCsv.value);
    }
    if (memberId.present) {
      map['member_id'] = Variable<String>(memberId.value);
    }
    if (ownerMemberId.present) {
      map['owner_member_id'] = Variable<String>(ownerMemberId.value);
    }
    if (visibility.present) {
      map['visibility'] = Variable<String>(visibility.value);
    }
    if (sharedWithCsv.present) {
      map['shared_with_csv'] = Variable<String>(sharedWithCsv.value);
    }
    if (importSource.present) {
      map['import_source'] = Variable<String>(importSource.value);
    }
    if (reconciliationStatus.present) {
      map['reconciliation_status'] = Variable<String>(
        reconciliationStatus.value,
      );
    }
    if (confidenceScore.present) {
      map['confidence_score'] = Variable<double>(confidenceScore.value);
    }
    if (linkedEntryId.present) {
      map['linked_entry_id'] = Variable<String>(linkedEntryId.value);
    }
    if (contentFingerprint.present) {
      map['content_fingerprint'] = Variable<String>(contentFingerprint.value);
    }
    if (isDeleted.present) {
      map['is_deleted'] = Variable<bool>(isDeleted.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (syncState.present) {
      map['sync_state'] = Variable<String>(syncState.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('JournalEntriesCompanion(')
          ..write('id: $id, ')
          ..write('workspaceId: $workspaceId, ')
          ..write('timestampMillis: $timestampMillis, ')
          ..write('kind: $kind, ')
          ..write('title: $title, ')
          ..write('merchant: $merchant, ')
          ..write('paymentMethod: $paymentMethod, ')
          ..write('referenceId: $referenceId, ')
          ..write('notes: $notes, ')
          ..write('tagsCsv: $tagsCsv, ')
          ..write('memberId: $memberId, ')
          ..write('ownerMemberId: $ownerMemberId, ')
          ..write('visibility: $visibility, ')
          ..write('sharedWithCsv: $sharedWithCsv, ')
          ..write('importSource: $importSource, ')
          ..write('reconciliationStatus: $reconciliationStatus, ')
          ..write('confidenceScore: $confidenceScore, ')
          ..write('linkedEntryId: $linkedEntryId, ')
          ..write('contentFingerprint: $contentFingerprint, ')
          ..write('isDeleted: $isDeleted, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('syncState: $syncState, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $JournalLinesTable extends JournalLines
    with TableInfo<$JournalLinesTable, JournalLine> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $JournalLinesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entryIdMeta = const VerificationMeta(
    'entryId',
  );
  @override
  late final GeneratedColumn<String> entryId = GeneratedColumn<String>(
    'entry_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES journal_entries (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES accounts (id) ON DELETE RESTRICT',
    ),
  );
  static const VerificationMeta _debitPaiseMeta = const VerificationMeta(
    'debitPaise',
  );
  @override
  late final GeneratedColumn<int> debitPaise = GeneratedColumn<int>(
    'debit_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _creditPaiseMeta = const VerificationMeta(
    'creditPaise',
  );
  @override
  late final GeneratedColumn<int> creditPaise = GeneratedColumn<int>(
    'credit_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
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
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _memoMeta = const VerificationMeta('memo');
  @override
  late final GeneratedColumn<String> memo = GeneratedColumn<String>(
    'memo',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _memberIdMeta = const VerificationMeta(
    'memberId',
  );
  @override
  late final GeneratedColumn<String> memberId = GeneratedColumn<String>(
    'member_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    entryId,
    accountId,
    debitPaise,
    creditPaise,
    category,
    memo,
    memberId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'journal_lines';
  @override
  VerificationContext validateIntegrity(
    Insertable<JournalLine> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('entry_id')) {
      context.handle(
        _entryIdMeta,
        entryId.isAcceptableOrUnknown(data['entry_id']!, _entryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_entryIdMeta);
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('debit_paise')) {
      context.handle(
        _debitPaiseMeta,
        debitPaise.isAcceptableOrUnknown(data['debit_paise']!, _debitPaiseMeta),
      );
    }
    if (data.containsKey('credit_paise')) {
      context.handle(
        _creditPaiseMeta,
        creditPaise.isAcceptableOrUnknown(
          data['credit_paise']!,
          _creditPaiseMeta,
        ),
      );
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    }
    if (data.containsKey('memo')) {
      context.handle(
        _memoMeta,
        memo.isAcceptableOrUnknown(data['memo']!, _memoMeta),
      );
    }
    if (data.containsKey('member_id')) {
      context.handle(
        _memberIdMeta,
        memberId.isAcceptableOrUnknown(data['member_id']!, _memberIdMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  JournalLine map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return JournalLine(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      entryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entry_id'],
      )!,
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      debitPaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}debit_paise'],
      )!,
      creditPaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}credit_paise'],
      )!,
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      )!,
      memo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}memo'],
      )!,
      memberId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}member_id'],
      ),
    );
  }

  @override
  $JournalLinesTable createAlias(String alias) {
    return $JournalLinesTable(attachedDatabase, alias);
  }
}

class JournalLine extends DataClass implements Insertable<JournalLine> {
  final String id;
  final String entryId;
  final String accountId;
  final int debitPaise;
  final int creditPaise;
  final String category;
  final String memo;
  final String? memberId;
  const JournalLine({
    required this.id,
    required this.entryId,
    required this.accountId,
    required this.debitPaise,
    required this.creditPaise,
    required this.category,
    required this.memo,
    this.memberId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['entry_id'] = Variable<String>(entryId);
    map['account_id'] = Variable<String>(accountId);
    map['debit_paise'] = Variable<int>(debitPaise);
    map['credit_paise'] = Variable<int>(creditPaise);
    map['category'] = Variable<String>(category);
    map['memo'] = Variable<String>(memo);
    if (!nullToAbsent || memberId != null) {
      map['member_id'] = Variable<String>(memberId);
    }
    return map;
  }

  JournalLinesCompanion toCompanion(bool nullToAbsent) {
    return JournalLinesCompanion(
      id: Value(id),
      entryId: Value(entryId),
      accountId: Value(accountId),
      debitPaise: Value(debitPaise),
      creditPaise: Value(creditPaise),
      category: Value(category),
      memo: Value(memo),
      memberId: memberId == null && nullToAbsent
          ? const Value.absent()
          : Value(memberId),
    );
  }

  factory JournalLine.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return JournalLine(
      id: serializer.fromJson<String>(json['id']),
      entryId: serializer.fromJson<String>(json['entryId']),
      accountId: serializer.fromJson<String>(json['accountId']),
      debitPaise: serializer.fromJson<int>(json['debitPaise']),
      creditPaise: serializer.fromJson<int>(json['creditPaise']),
      category: serializer.fromJson<String>(json['category']),
      memo: serializer.fromJson<String>(json['memo']),
      memberId: serializer.fromJson<String?>(json['memberId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'entryId': serializer.toJson<String>(entryId),
      'accountId': serializer.toJson<String>(accountId),
      'debitPaise': serializer.toJson<int>(debitPaise),
      'creditPaise': serializer.toJson<int>(creditPaise),
      'category': serializer.toJson<String>(category),
      'memo': serializer.toJson<String>(memo),
      'memberId': serializer.toJson<String?>(memberId),
    };
  }

  JournalLine copyWith({
    String? id,
    String? entryId,
    String? accountId,
    int? debitPaise,
    int? creditPaise,
    String? category,
    String? memo,
    Value<String?> memberId = const Value.absent(),
  }) => JournalLine(
    id: id ?? this.id,
    entryId: entryId ?? this.entryId,
    accountId: accountId ?? this.accountId,
    debitPaise: debitPaise ?? this.debitPaise,
    creditPaise: creditPaise ?? this.creditPaise,
    category: category ?? this.category,
    memo: memo ?? this.memo,
    memberId: memberId.present ? memberId.value : this.memberId,
  );
  JournalLine copyWithCompanion(JournalLinesCompanion data) {
    return JournalLine(
      id: data.id.present ? data.id.value : this.id,
      entryId: data.entryId.present ? data.entryId.value : this.entryId,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      debitPaise: data.debitPaise.present
          ? data.debitPaise.value
          : this.debitPaise,
      creditPaise: data.creditPaise.present
          ? data.creditPaise.value
          : this.creditPaise,
      category: data.category.present ? data.category.value : this.category,
      memo: data.memo.present ? data.memo.value : this.memo,
      memberId: data.memberId.present ? data.memberId.value : this.memberId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('JournalLine(')
          ..write('id: $id, ')
          ..write('entryId: $entryId, ')
          ..write('accountId: $accountId, ')
          ..write('debitPaise: $debitPaise, ')
          ..write('creditPaise: $creditPaise, ')
          ..write('category: $category, ')
          ..write('memo: $memo, ')
          ..write('memberId: $memberId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    entryId,
    accountId,
    debitPaise,
    creditPaise,
    category,
    memo,
    memberId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is JournalLine &&
          other.id == this.id &&
          other.entryId == this.entryId &&
          other.accountId == this.accountId &&
          other.debitPaise == this.debitPaise &&
          other.creditPaise == this.creditPaise &&
          other.category == this.category &&
          other.memo == this.memo &&
          other.memberId == this.memberId);
}

class JournalLinesCompanion extends UpdateCompanion<JournalLine> {
  final Value<String> id;
  final Value<String> entryId;
  final Value<String> accountId;
  final Value<int> debitPaise;
  final Value<int> creditPaise;
  final Value<String> category;
  final Value<String> memo;
  final Value<String?> memberId;
  final Value<int> rowid;
  const JournalLinesCompanion({
    this.id = const Value.absent(),
    this.entryId = const Value.absent(),
    this.accountId = const Value.absent(),
    this.debitPaise = const Value.absent(),
    this.creditPaise = const Value.absent(),
    this.category = const Value.absent(),
    this.memo = const Value.absent(),
    this.memberId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  JournalLinesCompanion.insert({
    required String id,
    required String entryId,
    required String accountId,
    this.debitPaise = const Value.absent(),
    this.creditPaise = const Value.absent(),
    this.category = const Value.absent(),
    this.memo = const Value.absent(),
    this.memberId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       entryId = Value(entryId),
       accountId = Value(accountId);
  static Insertable<JournalLine> custom({
    Expression<String>? id,
    Expression<String>? entryId,
    Expression<String>? accountId,
    Expression<int>? debitPaise,
    Expression<int>? creditPaise,
    Expression<String>? category,
    Expression<String>? memo,
    Expression<String>? memberId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (entryId != null) 'entry_id': entryId,
      if (accountId != null) 'account_id': accountId,
      if (debitPaise != null) 'debit_paise': debitPaise,
      if (creditPaise != null) 'credit_paise': creditPaise,
      if (category != null) 'category': category,
      if (memo != null) 'memo': memo,
      if (memberId != null) 'member_id': memberId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  JournalLinesCompanion copyWith({
    Value<String>? id,
    Value<String>? entryId,
    Value<String>? accountId,
    Value<int>? debitPaise,
    Value<int>? creditPaise,
    Value<String>? category,
    Value<String>? memo,
    Value<String?>? memberId,
    Value<int>? rowid,
  }) {
    return JournalLinesCompanion(
      id: id ?? this.id,
      entryId: entryId ?? this.entryId,
      accountId: accountId ?? this.accountId,
      debitPaise: debitPaise ?? this.debitPaise,
      creditPaise: creditPaise ?? this.creditPaise,
      category: category ?? this.category,
      memo: memo ?? this.memo,
      memberId: memberId ?? this.memberId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (entryId.present) {
      map['entry_id'] = Variable<String>(entryId.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (debitPaise.present) {
      map['debit_paise'] = Variable<int>(debitPaise.value);
    }
    if (creditPaise.present) {
      map['credit_paise'] = Variable<int>(creditPaise.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (memo.present) {
      map['memo'] = Variable<String>(memo.value);
    }
    if (memberId.present) {
      map['member_id'] = Variable<String>(memberId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('JournalLinesCompanion(')
          ..write('id: $id, ')
          ..write('entryId: $entryId, ')
          ..write('accountId: $accountId, ')
          ..write('debitPaise: $debitPaise, ')
          ..write('creditPaise: $creditPaise, ')
          ..write('category: $category, ')
          ..write('memo: $memo, ')
          ..write('memberId: $memberId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AuditLogsTable extends AuditLogs
    with TableInfo<$AuditLogsTable, AuditLog> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AuditLogsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _workspaceIdMeta = const VerificationMeta(
    'workspaceId',
  );
  @override
  late final GeneratedColumn<String> workspaceId = GeneratedColumn<String>(
    'workspace_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entryIdMeta = const VerificationMeta(
    'entryId',
  );
  @override
  late final GeneratedColumn<String> entryId = GeneratedColumn<String>(
    'entry_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _actionMeta = const VerificationMeta('action');
  @override
  late final GeneratedColumn<String> action = GeneratedColumn<String>(
    'action',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _actorMemberIdMeta = const VerificationMeta(
    'actorMemberId',
  );
  @override
  late final GeneratedColumn<String> actorMemberId = GeneratedColumn<String>(
    'actor_member_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
  static const VerificationMeta _timestampMillisMeta = const VerificationMeta(
    'timestampMillis',
  );
  @override
  late final GeneratedColumn<int> timestampMillis = GeneratedColumn<int>(
    'timestamp_millis',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _previousHashMeta = const VerificationMeta(
    'previousHash',
  );
  @override
  late final GeneratedColumn<String> previousHash = GeneratedColumn<String>(
    'previous_hash',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _recordHashMeta = const VerificationMeta(
    'recordHash',
  );
  @override
  late final GeneratedColumn<String> recordHash = GeneratedColumn<String>(
    'record_hash',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    workspaceId,
    entryId,
    action,
    actorMemberId,
    summary,
    timestampMillis,
    previousHash,
    recordHash,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'audit_logs';
  @override
  VerificationContext validateIntegrity(
    Insertable<AuditLog> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('workspace_id')) {
      context.handle(
        _workspaceIdMeta,
        workspaceId.isAcceptableOrUnknown(
          data['workspace_id']!,
          _workspaceIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_workspaceIdMeta);
    }
    if (data.containsKey('entry_id')) {
      context.handle(
        _entryIdMeta,
        entryId.isAcceptableOrUnknown(data['entry_id']!, _entryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_entryIdMeta);
    }
    if (data.containsKey('action')) {
      context.handle(
        _actionMeta,
        action.isAcceptableOrUnknown(data['action']!, _actionMeta),
      );
    } else if (isInserting) {
      context.missing(_actionMeta);
    }
    if (data.containsKey('actor_member_id')) {
      context.handle(
        _actorMemberIdMeta,
        actorMemberId.isAcceptableOrUnknown(
          data['actor_member_id']!,
          _actorMemberIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_actorMemberIdMeta);
    }
    if (data.containsKey('summary')) {
      context.handle(
        _summaryMeta,
        summary.isAcceptableOrUnknown(data['summary']!, _summaryMeta),
      );
    } else if (isInserting) {
      context.missing(_summaryMeta);
    }
    if (data.containsKey('timestamp_millis')) {
      context.handle(
        _timestampMillisMeta,
        timestampMillis.isAcceptableOrUnknown(
          data['timestamp_millis']!,
          _timestampMillisMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_timestampMillisMeta);
    }
    if (data.containsKey('previous_hash')) {
      context.handle(
        _previousHashMeta,
        previousHash.isAcceptableOrUnknown(
          data['previous_hash']!,
          _previousHashMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_previousHashMeta);
    }
    if (data.containsKey('record_hash')) {
      context.handle(
        _recordHashMeta,
        recordHash.isAcceptableOrUnknown(data['record_hash']!, _recordHashMeta),
      );
    } else if (isInserting) {
      context.missing(_recordHashMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AuditLog map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AuditLog(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      workspaceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}workspace_id'],
      )!,
      entryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entry_id'],
      )!,
      action: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}action'],
      )!,
      actorMemberId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}actor_member_id'],
      )!,
      summary: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}summary'],
      )!,
      timestampMillis: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}timestamp_millis'],
      )!,
      previousHash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}previous_hash'],
      )!,
      recordHash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}record_hash'],
      )!,
    );
  }

  @override
  $AuditLogsTable createAlias(String alias) {
    return $AuditLogsTable(attachedDatabase, alias);
  }
}

class AuditLog extends DataClass implements Insertable<AuditLog> {
  final String id;
  final String workspaceId;
  final String entryId;
  final String action;
  final String actorMemberId;
  final String summary;
  final int timestampMillis;
  final String previousHash;
  final String recordHash;
  const AuditLog({
    required this.id,
    required this.workspaceId,
    required this.entryId,
    required this.action,
    required this.actorMemberId,
    required this.summary,
    required this.timestampMillis,
    required this.previousHash,
    required this.recordHash,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['workspace_id'] = Variable<String>(workspaceId);
    map['entry_id'] = Variable<String>(entryId);
    map['action'] = Variable<String>(action);
    map['actor_member_id'] = Variable<String>(actorMemberId);
    map['summary'] = Variable<String>(summary);
    map['timestamp_millis'] = Variable<int>(timestampMillis);
    map['previous_hash'] = Variable<String>(previousHash);
    map['record_hash'] = Variable<String>(recordHash);
    return map;
  }

  AuditLogsCompanion toCompanion(bool nullToAbsent) {
    return AuditLogsCompanion(
      id: Value(id),
      workspaceId: Value(workspaceId),
      entryId: Value(entryId),
      action: Value(action),
      actorMemberId: Value(actorMemberId),
      summary: Value(summary),
      timestampMillis: Value(timestampMillis),
      previousHash: Value(previousHash),
      recordHash: Value(recordHash),
    );
  }

  factory AuditLog.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AuditLog(
      id: serializer.fromJson<String>(json['id']),
      workspaceId: serializer.fromJson<String>(json['workspaceId']),
      entryId: serializer.fromJson<String>(json['entryId']),
      action: serializer.fromJson<String>(json['action']),
      actorMemberId: serializer.fromJson<String>(json['actorMemberId']),
      summary: serializer.fromJson<String>(json['summary']),
      timestampMillis: serializer.fromJson<int>(json['timestampMillis']),
      previousHash: serializer.fromJson<String>(json['previousHash']),
      recordHash: serializer.fromJson<String>(json['recordHash']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'workspaceId': serializer.toJson<String>(workspaceId),
      'entryId': serializer.toJson<String>(entryId),
      'action': serializer.toJson<String>(action),
      'actorMemberId': serializer.toJson<String>(actorMemberId),
      'summary': serializer.toJson<String>(summary),
      'timestampMillis': serializer.toJson<int>(timestampMillis),
      'previousHash': serializer.toJson<String>(previousHash),
      'recordHash': serializer.toJson<String>(recordHash),
    };
  }

  AuditLog copyWith({
    String? id,
    String? workspaceId,
    String? entryId,
    String? action,
    String? actorMemberId,
    String? summary,
    int? timestampMillis,
    String? previousHash,
    String? recordHash,
  }) => AuditLog(
    id: id ?? this.id,
    workspaceId: workspaceId ?? this.workspaceId,
    entryId: entryId ?? this.entryId,
    action: action ?? this.action,
    actorMemberId: actorMemberId ?? this.actorMemberId,
    summary: summary ?? this.summary,
    timestampMillis: timestampMillis ?? this.timestampMillis,
    previousHash: previousHash ?? this.previousHash,
    recordHash: recordHash ?? this.recordHash,
  );
  AuditLog copyWithCompanion(AuditLogsCompanion data) {
    return AuditLog(
      id: data.id.present ? data.id.value : this.id,
      workspaceId: data.workspaceId.present
          ? data.workspaceId.value
          : this.workspaceId,
      entryId: data.entryId.present ? data.entryId.value : this.entryId,
      action: data.action.present ? data.action.value : this.action,
      actorMemberId: data.actorMemberId.present
          ? data.actorMemberId.value
          : this.actorMemberId,
      summary: data.summary.present ? data.summary.value : this.summary,
      timestampMillis: data.timestampMillis.present
          ? data.timestampMillis.value
          : this.timestampMillis,
      previousHash: data.previousHash.present
          ? data.previousHash.value
          : this.previousHash,
      recordHash: data.recordHash.present
          ? data.recordHash.value
          : this.recordHash,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AuditLog(')
          ..write('id: $id, ')
          ..write('workspaceId: $workspaceId, ')
          ..write('entryId: $entryId, ')
          ..write('action: $action, ')
          ..write('actorMemberId: $actorMemberId, ')
          ..write('summary: $summary, ')
          ..write('timestampMillis: $timestampMillis, ')
          ..write('previousHash: $previousHash, ')
          ..write('recordHash: $recordHash')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    workspaceId,
    entryId,
    action,
    actorMemberId,
    summary,
    timestampMillis,
    previousHash,
    recordHash,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AuditLog &&
          other.id == this.id &&
          other.workspaceId == this.workspaceId &&
          other.entryId == this.entryId &&
          other.action == this.action &&
          other.actorMemberId == this.actorMemberId &&
          other.summary == this.summary &&
          other.timestampMillis == this.timestampMillis &&
          other.previousHash == this.previousHash &&
          other.recordHash == this.recordHash);
}

class AuditLogsCompanion extends UpdateCompanion<AuditLog> {
  final Value<String> id;
  final Value<String> workspaceId;
  final Value<String> entryId;
  final Value<String> action;
  final Value<String> actorMemberId;
  final Value<String> summary;
  final Value<int> timestampMillis;
  final Value<String> previousHash;
  final Value<String> recordHash;
  final Value<int> rowid;
  const AuditLogsCompanion({
    this.id = const Value.absent(),
    this.workspaceId = const Value.absent(),
    this.entryId = const Value.absent(),
    this.action = const Value.absent(),
    this.actorMemberId = const Value.absent(),
    this.summary = const Value.absent(),
    this.timestampMillis = const Value.absent(),
    this.previousHash = const Value.absent(),
    this.recordHash = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AuditLogsCompanion.insert({
    required String id,
    required String workspaceId,
    required String entryId,
    required String action,
    required String actorMemberId,
    required String summary,
    required int timestampMillis,
    required String previousHash,
    required String recordHash,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       workspaceId = Value(workspaceId),
       entryId = Value(entryId),
       action = Value(action),
       actorMemberId = Value(actorMemberId),
       summary = Value(summary),
       timestampMillis = Value(timestampMillis),
       previousHash = Value(previousHash),
       recordHash = Value(recordHash);
  static Insertable<AuditLog> custom({
    Expression<String>? id,
    Expression<String>? workspaceId,
    Expression<String>? entryId,
    Expression<String>? action,
    Expression<String>? actorMemberId,
    Expression<String>? summary,
    Expression<int>? timestampMillis,
    Expression<String>? previousHash,
    Expression<String>? recordHash,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (workspaceId != null) 'workspace_id': workspaceId,
      if (entryId != null) 'entry_id': entryId,
      if (action != null) 'action': action,
      if (actorMemberId != null) 'actor_member_id': actorMemberId,
      if (summary != null) 'summary': summary,
      if (timestampMillis != null) 'timestamp_millis': timestampMillis,
      if (previousHash != null) 'previous_hash': previousHash,
      if (recordHash != null) 'record_hash': recordHash,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AuditLogsCompanion copyWith({
    Value<String>? id,
    Value<String>? workspaceId,
    Value<String>? entryId,
    Value<String>? action,
    Value<String>? actorMemberId,
    Value<String>? summary,
    Value<int>? timestampMillis,
    Value<String>? previousHash,
    Value<String>? recordHash,
    Value<int>? rowid,
  }) {
    return AuditLogsCompanion(
      id: id ?? this.id,
      workspaceId: workspaceId ?? this.workspaceId,
      entryId: entryId ?? this.entryId,
      action: action ?? this.action,
      actorMemberId: actorMemberId ?? this.actorMemberId,
      summary: summary ?? this.summary,
      timestampMillis: timestampMillis ?? this.timestampMillis,
      previousHash: previousHash ?? this.previousHash,
      recordHash: recordHash ?? this.recordHash,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (workspaceId.present) {
      map['workspace_id'] = Variable<String>(workspaceId.value);
    }
    if (entryId.present) {
      map['entry_id'] = Variable<String>(entryId.value);
    }
    if (action.present) {
      map['action'] = Variable<String>(action.value);
    }
    if (actorMemberId.present) {
      map['actor_member_id'] = Variable<String>(actorMemberId.value);
    }
    if (summary.present) {
      map['summary'] = Variable<String>(summary.value);
    }
    if (timestampMillis.present) {
      map['timestamp_millis'] = Variable<int>(timestampMillis.value);
    }
    if (previousHash.present) {
      map['previous_hash'] = Variable<String>(previousHash.value);
    }
    if (recordHash.present) {
      map['record_hash'] = Variable<String>(recordHash.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AuditLogsCompanion(')
          ..write('id: $id, ')
          ..write('workspaceId: $workspaceId, ')
          ..write('entryId: $entryId, ')
          ..write('action: $action, ')
          ..write('actorMemberId: $actorMemberId, ')
          ..write('summary: $summary, ')
          ..write('timestampMillis: $timestampMillis, ')
          ..write('previousHash: $previousHash, ')
          ..write('recordHash: $recordHash, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BudgetsTable extends Budgets with TableInfo<$BudgetsTable, Budget> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BudgetsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _workspaceIdMeta = const VerificationMeta(
    'workspaceId',
  );
  @override
  late final GeneratedColumn<String> workspaceId = GeneratedColumn<String>(
    'workspace_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES workspaces (id) ON DELETE CASCADE',
    ),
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
    requiredDuringInsert: true,
  );
  static const VerificationMeta _periodMeta = const VerificationMeta('period');
  @override
  late final GeneratedColumn<String> period = GeneratedColumn<String>(
    'period',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _limitPaiseMeta = const VerificationMeta(
    'limitPaise',
  );
  @override
  late final GeneratedColumn<int> limitPaise = GeneratedColumn<int>(
    'limit_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    workspaceId,
    category,
    period,
    limitPaise,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'budgets';
  @override
  VerificationContext validateIntegrity(
    Insertable<Budget> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('workspace_id')) {
      context.handle(
        _workspaceIdMeta,
        workspaceId.isAcceptableOrUnknown(
          data['workspace_id']!,
          _workspaceIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_workspaceIdMeta);
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryMeta);
    }
    if (data.containsKey('period')) {
      context.handle(
        _periodMeta,
        period.isAcceptableOrUnknown(data['period']!, _periodMeta),
      );
    } else if (isInserting) {
      context.missing(_periodMeta);
    }
    if (data.containsKey('limit_paise')) {
      context.handle(
        _limitPaiseMeta,
        limitPaise.isAcceptableOrUnknown(data['limit_paise']!, _limitPaiseMeta),
      );
    } else if (isInserting) {
      context.missing(_limitPaiseMeta);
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
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Budget map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Budget(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      workspaceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}workspace_id'],
      )!,
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      )!,
      period: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}period'],
      )!,
      limitPaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}limit_paise'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $BudgetsTable createAlias(String alias) {
    return $BudgetsTable(attachedDatabase, alias);
  }
}

class Budget extends DataClass implements Insertable<Budget> {
  final String id;
  final String workspaceId;
  final String category;
  final String period;
  final int limitPaise;
  final int updatedAt;
  const Budget({
    required this.id,
    required this.workspaceId,
    required this.category,
    required this.period,
    required this.limitPaise,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['workspace_id'] = Variable<String>(workspaceId);
    map['category'] = Variable<String>(category);
    map['period'] = Variable<String>(period);
    map['limit_paise'] = Variable<int>(limitPaise);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  BudgetsCompanion toCompanion(bool nullToAbsent) {
    return BudgetsCompanion(
      id: Value(id),
      workspaceId: Value(workspaceId),
      category: Value(category),
      period: Value(period),
      limitPaise: Value(limitPaise),
      updatedAt: Value(updatedAt),
    );
  }

  factory Budget.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Budget(
      id: serializer.fromJson<String>(json['id']),
      workspaceId: serializer.fromJson<String>(json['workspaceId']),
      category: serializer.fromJson<String>(json['category']),
      period: serializer.fromJson<String>(json['period']),
      limitPaise: serializer.fromJson<int>(json['limitPaise']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'workspaceId': serializer.toJson<String>(workspaceId),
      'category': serializer.toJson<String>(category),
      'period': serializer.toJson<String>(period),
      'limitPaise': serializer.toJson<int>(limitPaise),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  Budget copyWith({
    String? id,
    String? workspaceId,
    String? category,
    String? period,
    int? limitPaise,
    int? updatedAt,
  }) => Budget(
    id: id ?? this.id,
    workspaceId: workspaceId ?? this.workspaceId,
    category: category ?? this.category,
    period: period ?? this.period,
    limitPaise: limitPaise ?? this.limitPaise,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  Budget copyWithCompanion(BudgetsCompanion data) {
    return Budget(
      id: data.id.present ? data.id.value : this.id,
      workspaceId: data.workspaceId.present
          ? data.workspaceId.value
          : this.workspaceId,
      category: data.category.present ? data.category.value : this.category,
      period: data.period.present ? data.period.value : this.period,
      limitPaise: data.limitPaise.present
          ? data.limitPaise.value
          : this.limitPaise,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Budget(')
          ..write('id: $id, ')
          ..write('workspaceId: $workspaceId, ')
          ..write('category: $category, ')
          ..write('period: $period, ')
          ..write('limitPaise: $limitPaise, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, workspaceId, category, period, limitPaise, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Budget &&
          other.id == this.id &&
          other.workspaceId == this.workspaceId &&
          other.category == this.category &&
          other.period == this.period &&
          other.limitPaise == this.limitPaise &&
          other.updatedAt == this.updatedAt);
}

class BudgetsCompanion extends UpdateCompanion<Budget> {
  final Value<String> id;
  final Value<String> workspaceId;
  final Value<String> category;
  final Value<String> period;
  final Value<int> limitPaise;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const BudgetsCompanion({
    this.id = const Value.absent(),
    this.workspaceId = const Value.absent(),
    this.category = const Value.absent(),
    this.period = const Value.absent(),
    this.limitPaise = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BudgetsCompanion.insert({
    required String id,
    required String workspaceId,
    required String category,
    required String period,
    required int limitPaise,
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       workspaceId = Value(workspaceId),
       category = Value(category),
       period = Value(period),
       limitPaise = Value(limitPaise),
       updatedAt = Value(updatedAt);
  static Insertable<Budget> custom({
    Expression<String>? id,
    Expression<String>? workspaceId,
    Expression<String>? category,
    Expression<String>? period,
    Expression<int>? limitPaise,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (workspaceId != null) 'workspace_id': workspaceId,
      if (category != null) 'category': category,
      if (period != null) 'period': period,
      if (limitPaise != null) 'limit_paise': limitPaise,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BudgetsCompanion copyWith({
    Value<String>? id,
    Value<String>? workspaceId,
    Value<String>? category,
    Value<String>? period,
    Value<int>? limitPaise,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return BudgetsCompanion(
      id: id ?? this.id,
      workspaceId: workspaceId ?? this.workspaceId,
      category: category ?? this.category,
      period: period ?? this.period,
      limitPaise: limitPaise ?? this.limitPaise,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (workspaceId.present) {
      map['workspace_id'] = Variable<String>(workspaceId.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (period.present) {
      map['period'] = Variable<String>(period.value);
    }
    if (limitPaise.present) {
      map['limit_paise'] = Variable<int>(limitPaise.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BudgetsCompanion(')
          ..write('id: $id, ')
          ..write('workspaceId: $workspaceId, ')
          ..write('category: $category, ')
          ..write('period: $period, ')
          ..write('limitPaise: $limitPaise, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SavingsGoalsTable extends SavingsGoals
    with TableInfo<$SavingsGoalsTable, SavingsGoal> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SavingsGoalsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _workspaceIdMeta = const VerificationMeta(
    'workspaceId',
  );
  @override
  late final GeneratedColumn<String> workspaceId = GeneratedColumn<String>(
    'workspace_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES workspaces (id) ON DELETE CASCADE',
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
  static const VerificationMeta _targetPaiseMeta = const VerificationMeta(
    'targetPaise',
  );
  @override
  late final GeneratedColumn<int> targetPaise = GeneratedColumn<int>(
    'target_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _savedPaiseMeta = const VerificationMeta(
    'savedPaise',
  );
  @override
  late final GeneratedColumn<int> savedPaise = GeneratedColumn<int>(
    'saved_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _targetDateMillisMeta = const VerificationMeta(
    'targetDateMillis',
  );
  @override
  late final GeneratedColumn<int> targetDateMillis = GeneratedColumn<int>(
    'target_date_millis',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    workspaceId,
    name,
    targetPaise,
    savedPaise,
    targetDateMillis,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'savings_goals';
  @override
  VerificationContext validateIntegrity(
    Insertable<SavingsGoal> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('workspace_id')) {
      context.handle(
        _workspaceIdMeta,
        workspaceId.isAcceptableOrUnknown(
          data['workspace_id']!,
          _workspaceIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_workspaceIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('target_paise')) {
      context.handle(
        _targetPaiseMeta,
        targetPaise.isAcceptableOrUnknown(
          data['target_paise']!,
          _targetPaiseMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_targetPaiseMeta);
    }
    if (data.containsKey('saved_paise')) {
      context.handle(
        _savedPaiseMeta,
        savedPaise.isAcceptableOrUnknown(data['saved_paise']!, _savedPaiseMeta),
      );
    }
    if (data.containsKey('target_date_millis')) {
      context.handle(
        _targetDateMillisMeta,
        targetDateMillis.isAcceptableOrUnknown(
          data['target_date_millis']!,
          _targetDateMillisMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_targetDateMillisMeta);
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
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SavingsGoal map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SavingsGoal(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      workspaceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}workspace_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      targetPaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}target_paise'],
      )!,
      savedPaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}saved_paise'],
      )!,
      targetDateMillis: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}target_date_millis'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $SavingsGoalsTable createAlias(String alias) {
    return $SavingsGoalsTable(attachedDatabase, alias);
  }
}

class SavingsGoal extends DataClass implements Insertable<SavingsGoal> {
  final String id;
  final String workspaceId;
  final String name;
  final int targetPaise;
  final int savedPaise;
  final int targetDateMillis;
  final int updatedAt;
  const SavingsGoal({
    required this.id,
    required this.workspaceId,
    required this.name,
    required this.targetPaise,
    required this.savedPaise,
    required this.targetDateMillis,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['workspace_id'] = Variable<String>(workspaceId);
    map['name'] = Variable<String>(name);
    map['target_paise'] = Variable<int>(targetPaise);
    map['saved_paise'] = Variable<int>(savedPaise);
    map['target_date_millis'] = Variable<int>(targetDateMillis);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  SavingsGoalsCompanion toCompanion(bool nullToAbsent) {
    return SavingsGoalsCompanion(
      id: Value(id),
      workspaceId: Value(workspaceId),
      name: Value(name),
      targetPaise: Value(targetPaise),
      savedPaise: Value(savedPaise),
      targetDateMillis: Value(targetDateMillis),
      updatedAt: Value(updatedAt),
    );
  }

  factory SavingsGoal.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SavingsGoal(
      id: serializer.fromJson<String>(json['id']),
      workspaceId: serializer.fromJson<String>(json['workspaceId']),
      name: serializer.fromJson<String>(json['name']),
      targetPaise: serializer.fromJson<int>(json['targetPaise']),
      savedPaise: serializer.fromJson<int>(json['savedPaise']),
      targetDateMillis: serializer.fromJson<int>(json['targetDateMillis']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'workspaceId': serializer.toJson<String>(workspaceId),
      'name': serializer.toJson<String>(name),
      'targetPaise': serializer.toJson<int>(targetPaise),
      'savedPaise': serializer.toJson<int>(savedPaise),
      'targetDateMillis': serializer.toJson<int>(targetDateMillis),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  SavingsGoal copyWith({
    String? id,
    String? workspaceId,
    String? name,
    int? targetPaise,
    int? savedPaise,
    int? targetDateMillis,
    int? updatedAt,
  }) => SavingsGoal(
    id: id ?? this.id,
    workspaceId: workspaceId ?? this.workspaceId,
    name: name ?? this.name,
    targetPaise: targetPaise ?? this.targetPaise,
    savedPaise: savedPaise ?? this.savedPaise,
    targetDateMillis: targetDateMillis ?? this.targetDateMillis,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  SavingsGoal copyWithCompanion(SavingsGoalsCompanion data) {
    return SavingsGoal(
      id: data.id.present ? data.id.value : this.id,
      workspaceId: data.workspaceId.present
          ? data.workspaceId.value
          : this.workspaceId,
      name: data.name.present ? data.name.value : this.name,
      targetPaise: data.targetPaise.present
          ? data.targetPaise.value
          : this.targetPaise,
      savedPaise: data.savedPaise.present
          ? data.savedPaise.value
          : this.savedPaise,
      targetDateMillis: data.targetDateMillis.present
          ? data.targetDateMillis.value
          : this.targetDateMillis,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SavingsGoal(')
          ..write('id: $id, ')
          ..write('workspaceId: $workspaceId, ')
          ..write('name: $name, ')
          ..write('targetPaise: $targetPaise, ')
          ..write('savedPaise: $savedPaise, ')
          ..write('targetDateMillis: $targetDateMillis, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    workspaceId,
    name,
    targetPaise,
    savedPaise,
    targetDateMillis,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SavingsGoal &&
          other.id == this.id &&
          other.workspaceId == this.workspaceId &&
          other.name == this.name &&
          other.targetPaise == this.targetPaise &&
          other.savedPaise == this.savedPaise &&
          other.targetDateMillis == this.targetDateMillis &&
          other.updatedAt == this.updatedAt);
}

class SavingsGoalsCompanion extends UpdateCompanion<SavingsGoal> {
  final Value<String> id;
  final Value<String> workspaceId;
  final Value<String> name;
  final Value<int> targetPaise;
  final Value<int> savedPaise;
  final Value<int> targetDateMillis;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const SavingsGoalsCompanion({
    this.id = const Value.absent(),
    this.workspaceId = const Value.absent(),
    this.name = const Value.absent(),
    this.targetPaise = const Value.absent(),
    this.savedPaise = const Value.absent(),
    this.targetDateMillis = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SavingsGoalsCompanion.insert({
    required String id,
    required String workspaceId,
    required String name,
    required int targetPaise,
    this.savedPaise = const Value.absent(),
    required int targetDateMillis,
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       workspaceId = Value(workspaceId),
       name = Value(name),
       targetPaise = Value(targetPaise),
       targetDateMillis = Value(targetDateMillis),
       updatedAt = Value(updatedAt);
  static Insertable<SavingsGoal> custom({
    Expression<String>? id,
    Expression<String>? workspaceId,
    Expression<String>? name,
    Expression<int>? targetPaise,
    Expression<int>? savedPaise,
    Expression<int>? targetDateMillis,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (workspaceId != null) 'workspace_id': workspaceId,
      if (name != null) 'name': name,
      if (targetPaise != null) 'target_paise': targetPaise,
      if (savedPaise != null) 'saved_paise': savedPaise,
      if (targetDateMillis != null) 'target_date_millis': targetDateMillis,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SavingsGoalsCompanion copyWith({
    Value<String>? id,
    Value<String>? workspaceId,
    Value<String>? name,
    Value<int>? targetPaise,
    Value<int>? savedPaise,
    Value<int>? targetDateMillis,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return SavingsGoalsCompanion(
      id: id ?? this.id,
      workspaceId: workspaceId ?? this.workspaceId,
      name: name ?? this.name,
      targetPaise: targetPaise ?? this.targetPaise,
      savedPaise: savedPaise ?? this.savedPaise,
      targetDateMillis: targetDateMillis ?? this.targetDateMillis,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (workspaceId.present) {
      map['workspace_id'] = Variable<String>(workspaceId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (targetPaise.present) {
      map['target_paise'] = Variable<int>(targetPaise.value);
    }
    if (savedPaise.present) {
      map['saved_paise'] = Variable<int>(savedPaise.value);
    }
    if (targetDateMillis.present) {
      map['target_date_millis'] = Variable<int>(targetDateMillis.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SavingsGoalsCompanion(')
          ..write('id: $id, ')
          ..write('workspaceId: $workspaceId, ')
          ..write('name: $name, ')
          ..write('targetPaise: $targetPaise, ')
          ..write('savedPaise: $savedPaise, ')
          ..write('targetDateMillis: $targetDateMillis, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BillsDebtsTable extends BillsDebts
    with TableInfo<$BillsDebtsTable, BillsDebt> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BillsDebtsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _workspaceIdMeta = const VerificationMeta(
    'workspaceId',
  );
  @override
  late final GeneratedColumn<String> workspaceId = GeneratedColumn<String>(
    'workspace_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES workspaces (id) ON DELETE CASCADE',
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
  static const VerificationMeta _categoryMeta = const VerificationMeta(
    'category',
  );
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _amountPaiseMeta = const VerificationMeta(
    'amountPaise',
  );
  @override
  late final GeneratedColumn<int> amountPaise = GeneratedColumn<int>(
    'amount_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dueDateMillisMeta = const VerificationMeta(
    'dueDateMillis',
  );
  @override
  late final GeneratedColumn<int> dueDateMillis = GeneratedColumn<int>(
    'due_date_millis',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _frequencyMeta = const VerificationMeta(
    'frequency',
  );
  @override
  late final GeneratedColumn<String> frequency = GeneratedColumn<String>(
    'frequency',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _counterpartyMeta = const VerificationMeta(
    'counterparty',
  );
  @override
  late final GeneratedColumn<String> counterparty = GeneratedColumn<String>(
    'counterparty',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _isPaidMeta = const VerificationMeta('isPaid');
  @override
  late final GeneratedColumn<bool> isPaid = GeneratedColumn<bool>(
    'is_paid',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_paid" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    workspaceId,
    name,
    category,
    amountPaise,
    dueDateMillis,
    frequency,
    counterparty,
    isPaid,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'bills_debts';
  @override
  VerificationContext validateIntegrity(
    Insertable<BillsDebt> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('workspace_id')) {
      context.handle(
        _workspaceIdMeta,
        workspaceId.isAcceptableOrUnknown(
          data['workspace_id']!,
          _workspaceIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_workspaceIdMeta);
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
    } else if (isInserting) {
      context.missing(_categoryMeta);
    }
    if (data.containsKey('amount_paise')) {
      context.handle(
        _amountPaiseMeta,
        amountPaise.isAcceptableOrUnknown(
          data['amount_paise']!,
          _amountPaiseMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_amountPaiseMeta);
    }
    if (data.containsKey('due_date_millis')) {
      context.handle(
        _dueDateMillisMeta,
        dueDateMillis.isAcceptableOrUnknown(
          data['due_date_millis']!,
          _dueDateMillisMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_dueDateMillisMeta);
    }
    if (data.containsKey('frequency')) {
      context.handle(
        _frequencyMeta,
        frequency.isAcceptableOrUnknown(data['frequency']!, _frequencyMeta),
      );
    } else if (isInserting) {
      context.missing(_frequencyMeta);
    }
    if (data.containsKey('counterparty')) {
      context.handle(
        _counterpartyMeta,
        counterparty.isAcceptableOrUnknown(
          data['counterparty']!,
          _counterpartyMeta,
        ),
      );
    }
    if (data.containsKey('is_paid')) {
      context.handle(
        _isPaidMeta,
        isPaid.isAcceptableOrUnknown(data['is_paid']!, _isPaidMeta),
      );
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
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  BillsDebt map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BillsDebt(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      workspaceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}workspace_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      )!,
      amountPaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_paise'],
      )!,
      dueDateMillis: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}due_date_millis'],
      )!,
      frequency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}frequency'],
      )!,
      counterparty: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}counterparty'],
      )!,
      isPaid: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_paid'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $BillsDebtsTable createAlias(String alias) {
    return $BillsDebtsTable(attachedDatabase, alias);
  }
}

class BillsDebt extends DataClass implements Insertable<BillsDebt> {
  final String id;
  final String workspaceId;
  final String name;
  final String category;
  final int amountPaise;
  final int dueDateMillis;
  final String frequency;
  final String counterparty;
  final bool isPaid;
  final int updatedAt;
  const BillsDebt({
    required this.id,
    required this.workspaceId,
    required this.name,
    required this.category,
    required this.amountPaise,
    required this.dueDateMillis,
    required this.frequency,
    required this.counterparty,
    required this.isPaid,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['workspace_id'] = Variable<String>(workspaceId);
    map['name'] = Variable<String>(name);
    map['category'] = Variable<String>(category);
    map['amount_paise'] = Variable<int>(amountPaise);
    map['due_date_millis'] = Variable<int>(dueDateMillis);
    map['frequency'] = Variable<String>(frequency);
    map['counterparty'] = Variable<String>(counterparty);
    map['is_paid'] = Variable<bool>(isPaid);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  BillsDebtsCompanion toCompanion(bool nullToAbsent) {
    return BillsDebtsCompanion(
      id: Value(id),
      workspaceId: Value(workspaceId),
      name: Value(name),
      category: Value(category),
      amountPaise: Value(amountPaise),
      dueDateMillis: Value(dueDateMillis),
      frequency: Value(frequency),
      counterparty: Value(counterparty),
      isPaid: Value(isPaid),
      updatedAt: Value(updatedAt),
    );
  }

  factory BillsDebt.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BillsDebt(
      id: serializer.fromJson<String>(json['id']),
      workspaceId: serializer.fromJson<String>(json['workspaceId']),
      name: serializer.fromJson<String>(json['name']),
      category: serializer.fromJson<String>(json['category']),
      amountPaise: serializer.fromJson<int>(json['amountPaise']),
      dueDateMillis: serializer.fromJson<int>(json['dueDateMillis']),
      frequency: serializer.fromJson<String>(json['frequency']),
      counterparty: serializer.fromJson<String>(json['counterparty']),
      isPaid: serializer.fromJson<bool>(json['isPaid']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'workspaceId': serializer.toJson<String>(workspaceId),
      'name': serializer.toJson<String>(name),
      'category': serializer.toJson<String>(category),
      'amountPaise': serializer.toJson<int>(amountPaise),
      'dueDateMillis': serializer.toJson<int>(dueDateMillis),
      'frequency': serializer.toJson<String>(frequency),
      'counterparty': serializer.toJson<String>(counterparty),
      'isPaid': serializer.toJson<bool>(isPaid),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  BillsDebt copyWith({
    String? id,
    String? workspaceId,
    String? name,
    String? category,
    int? amountPaise,
    int? dueDateMillis,
    String? frequency,
    String? counterparty,
    bool? isPaid,
    int? updatedAt,
  }) => BillsDebt(
    id: id ?? this.id,
    workspaceId: workspaceId ?? this.workspaceId,
    name: name ?? this.name,
    category: category ?? this.category,
    amountPaise: amountPaise ?? this.amountPaise,
    dueDateMillis: dueDateMillis ?? this.dueDateMillis,
    frequency: frequency ?? this.frequency,
    counterparty: counterparty ?? this.counterparty,
    isPaid: isPaid ?? this.isPaid,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  BillsDebt copyWithCompanion(BillsDebtsCompanion data) {
    return BillsDebt(
      id: data.id.present ? data.id.value : this.id,
      workspaceId: data.workspaceId.present
          ? data.workspaceId.value
          : this.workspaceId,
      name: data.name.present ? data.name.value : this.name,
      category: data.category.present ? data.category.value : this.category,
      amountPaise: data.amountPaise.present
          ? data.amountPaise.value
          : this.amountPaise,
      dueDateMillis: data.dueDateMillis.present
          ? data.dueDateMillis.value
          : this.dueDateMillis,
      frequency: data.frequency.present ? data.frequency.value : this.frequency,
      counterparty: data.counterparty.present
          ? data.counterparty.value
          : this.counterparty,
      isPaid: data.isPaid.present ? data.isPaid.value : this.isPaid,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BillsDebt(')
          ..write('id: $id, ')
          ..write('workspaceId: $workspaceId, ')
          ..write('name: $name, ')
          ..write('category: $category, ')
          ..write('amountPaise: $amountPaise, ')
          ..write('dueDateMillis: $dueDateMillis, ')
          ..write('frequency: $frequency, ')
          ..write('counterparty: $counterparty, ')
          ..write('isPaid: $isPaid, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    workspaceId,
    name,
    category,
    amountPaise,
    dueDateMillis,
    frequency,
    counterparty,
    isPaid,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BillsDebt &&
          other.id == this.id &&
          other.workspaceId == this.workspaceId &&
          other.name == this.name &&
          other.category == this.category &&
          other.amountPaise == this.amountPaise &&
          other.dueDateMillis == this.dueDateMillis &&
          other.frequency == this.frequency &&
          other.counterparty == this.counterparty &&
          other.isPaid == this.isPaid &&
          other.updatedAt == this.updatedAt);
}

class BillsDebtsCompanion extends UpdateCompanion<BillsDebt> {
  final Value<String> id;
  final Value<String> workspaceId;
  final Value<String> name;
  final Value<String> category;
  final Value<int> amountPaise;
  final Value<int> dueDateMillis;
  final Value<String> frequency;
  final Value<String> counterparty;
  final Value<bool> isPaid;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const BillsDebtsCompanion({
    this.id = const Value.absent(),
    this.workspaceId = const Value.absent(),
    this.name = const Value.absent(),
    this.category = const Value.absent(),
    this.amountPaise = const Value.absent(),
    this.dueDateMillis = const Value.absent(),
    this.frequency = const Value.absent(),
    this.counterparty = const Value.absent(),
    this.isPaid = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BillsDebtsCompanion.insert({
    required String id,
    required String workspaceId,
    required String name,
    required String category,
    required int amountPaise,
    required int dueDateMillis,
    required String frequency,
    this.counterparty = const Value.absent(),
    this.isPaid = const Value.absent(),
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       workspaceId = Value(workspaceId),
       name = Value(name),
       category = Value(category),
       amountPaise = Value(amountPaise),
       dueDateMillis = Value(dueDateMillis),
       frequency = Value(frequency),
       updatedAt = Value(updatedAt);
  static Insertable<BillsDebt> custom({
    Expression<String>? id,
    Expression<String>? workspaceId,
    Expression<String>? name,
    Expression<String>? category,
    Expression<int>? amountPaise,
    Expression<int>? dueDateMillis,
    Expression<String>? frequency,
    Expression<String>? counterparty,
    Expression<bool>? isPaid,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (workspaceId != null) 'workspace_id': workspaceId,
      if (name != null) 'name': name,
      if (category != null) 'category': category,
      if (amountPaise != null) 'amount_paise': amountPaise,
      if (dueDateMillis != null) 'due_date_millis': dueDateMillis,
      if (frequency != null) 'frequency': frequency,
      if (counterparty != null) 'counterparty': counterparty,
      if (isPaid != null) 'is_paid': isPaid,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BillsDebtsCompanion copyWith({
    Value<String>? id,
    Value<String>? workspaceId,
    Value<String>? name,
    Value<String>? category,
    Value<int>? amountPaise,
    Value<int>? dueDateMillis,
    Value<String>? frequency,
    Value<String>? counterparty,
    Value<bool>? isPaid,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return BillsDebtsCompanion(
      id: id ?? this.id,
      workspaceId: workspaceId ?? this.workspaceId,
      name: name ?? this.name,
      category: category ?? this.category,
      amountPaise: amountPaise ?? this.amountPaise,
      dueDateMillis: dueDateMillis ?? this.dueDateMillis,
      frequency: frequency ?? this.frequency,
      counterparty: counterparty ?? this.counterparty,
      isPaid: isPaid ?? this.isPaid,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (workspaceId.present) {
      map['workspace_id'] = Variable<String>(workspaceId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (amountPaise.present) {
      map['amount_paise'] = Variable<int>(amountPaise.value);
    }
    if (dueDateMillis.present) {
      map['due_date_millis'] = Variable<int>(dueDateMillis.value);
    }
    if (frequency.present) {
      map['frequency'] = Variable<String>(frequency.value);
    }
    if (counterparty.present) {
      map['counterparty'] = Variable<String>(counterparty.value);
    }
    if (isPaid.present) {
      map['is_paid'] = Variable<bool>(isPaid.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BillsDebtsCompanion(')
          ..write('id: $id, ')
          ..write('workspaceId: $workspaceId, ')
          ..write('name: $name, ')
          ..write('category: $category, ')
          ..write('amountPaise: $amountPaise, ')
          ..write('dueDateMillis: $dueDateMillis, ')
          ..write('frequency: $frequency, ')
          ..write('counterparty: $counterparty, ')
          ..write('isPaid: $isPaid, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $InvestmentsTable extends Investments
    with TableInfo<$InvestmentsTable, Investment> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $InvestmentsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _workspaceIdMeta = const VerificationMeta(
    'workspaceId',
  );
  @override
  late final GeneratedColumn<String> workspaceId = GeneratedColumn<String>(
    'workspace_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES workspaces (id) ON DELETE CASCADE',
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
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _symbolOrFolioMeta = const VerificationMeta(
    'symbolOrFolio',
  );
  @override
  late final GeneratedColumn<String> symbolOrFolio = GeneratedColumn<String>(
    'symbol_or_folio',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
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
    requiredDuringInsert: true,
  );
  static const VerificationMeta _avgBuyPricePaiseMeta = const VerificationMeta(
    'avgBuyPricePaise',
  );
  @override
  late final GeneratedColumn<int> avgBuyPricePaise = GeneratedColumn<int>(
    'avg_buy_price_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _currentPricePaiseMeta = const VerificationMeta(
    'currentPricePaise',
  );
  @override
  late final GeneratedColumn<int> currentPricePaise = GeneratedColumn<int>(
    'current_price_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _interestRateBpsMeta = const VerificationMeta(
    'interestRateBps',
  );
  @override
  late final GeneratedColumn<int> interestRateBps = GeneratedColumn<int>(
    'interest_rate_bps',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _ownerMemberIdMeta = const VerificationMeta(
    'ownerMemberId',
  );
  @override
  late final GeneratedColumn<String> ownerMemberId = GeneratedColumn<String>(
    'owner_member_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _visibilityMeta = const VerificationMeta(
    'visibility',
  );
  @override
  late final GeneratedColumn<String> visibility = GeneratedColumn<String>(
    'visibility',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('FULLY_SHARED'),
  );
  static const VerificationMeta _sharedWithCsvMeta = const VerificationMeta(
    'sharedWithCsv',
  );
  @override
  late final GeneratedColumn<String> sharedWithCsv = GeneratedColumn<String>(
    'shared_with_csv',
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
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    workspaceId,
    name,
    type,
    symbolOrFolio,
    quantity,
    avgBuyPricePaise,
    currentPricePaise,
    interestRateBps,
    ownerMemberId,
    visibility,
    sharedWithCsv,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'investments';
  @override
  VerificationContext validateIntegrity(
    Insertable<Investment> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('workspace_id')) {
      context.handle(
        _workspaceIdMeta,
        workspaceId.isAcceptableOrUnknown(
          data['workspace_id']!,
          _workspaceIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_workspaceIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('symbol_or_folio')) {
      context.handle(
        _symbolOrFolioMeta,
        symbolOrFolio.isAcceptableOrUnknown(
          data['symbol_or_folio']!,
          _symbolOrFolioMeta,
        ),
      );
    }
    if (data.containsKey('quantity')) {
      context.handle(
        _quantityMeta,
        quantity.isAcceptableOrUnknown(data['quantity']!, _quantityMeta),
      );
    } else if (isInserting) {
      context.missing(_quantityMeta);
    }
    if (data.containsKey('avg_buy_price_paise')) {
      context.handle(
        _avgBuyPricePaiseMeta,
        avgBuyPricePaise.isAcceptableOrUnknown(
          data['avg_buy_price_paise']!,
          _avgBuyPricePaiseMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_avgBuyPricePaiseMeta);
    }
    if (data.containsKey('current_price_paise')) {
      context.handle(
        _currentPricePaiseMeta,
        currentPricePaise.isAcceptableOrUnknown(
          data['current_price_paise']!,
          _currentPricePaiseMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_currentPricePaiseMeta);
    }
    if (data.containsKey('interest_rate_bps')) {
      context.handle(
        _interestRateBpsMeta,
        interestRateBps.isAcceptableOrUnknown(
          data['interest_rate_bps']!,
          _interestRateBpsMeta,
        ),
      );
    }
    if (data.containsKey('owner_member_id')) {
      context.handle(
        _ownerMemberIdMeta,
        ownerMemberId.isAcceptableOrUnknown(
          data['owner_member_id']!,
          _ownerMemberIdMeta,
        ),
      );
    }
    if (data.containsKey('visibility')) {
      context.handle(
        _visibilityMeta,
        visibility.isAcceptableOrUnknown(data['visibility']!, _visibilityMeta),
      );
    }
    if (data.containsKey('shared_with_csv')) {
      context.handle(
        _sharedWithCsvMeta,
        sharedWithCsv.isAcceptableOrUnknown(
          data['shared_with_csv']!,
          _sharedWithCsvMeta,
        ),
      );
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
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Investment map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Investment(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      workspaceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}workspace_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      symbolOrFolio: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}symbol_or_folio'],
      )!,
      quantity: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}quantity'],
      )!,
      avgBuyPricePaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}avg_buy_price_paise'],
      )!,
      currentPricePaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}current_price_paise'],
      )!,
      interestRateBps: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}interest_rate_bps'],
      )!,
      ownerMemberId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_member_id'],
      )!,
      visibility: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}visibility'],
      )!,
      sharedWithCsv: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}shared_with_csv'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $InvestmentsTable createAlias(String alias) {
    return $InvestmentsTable(attachedDatabase, alias);
  }
}

class Investment extends DataClass implements Insertable<Investment> {
  final String id;
  final String workspaceId;
  final String name;
  final String type;
  final String symbolOrFolio;
  final double quantity;
  final int avgBuyPricePaise;
  final int currentPricePaise;
  final int interestRateBps;
  final String ownerMemberId;
  final String visibility;
  final String sharedWithCsv;
  final int updatedAt;
  const Investment({
    required this.id,
    required this.workspaceId,
    required this.name,
    required this.type,
    required this.symbolOrFolio,
    required this.quantity,
    required this.avgBuyPricePaise,
    required this.currentPricePaise,
    required this.interestRateBps,
    required this.ownerMemberId,
    required this.visibility,
    required this.sharedWithCsv,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['workspace_id'] = Variable<String>(workspaceId);
    map['name'] = Variable<String>(name);
    map['type'] = Variable<String>(type);
    map['symbol_or_folio'] = Variable<String>(symbolOrFolio);
    map['quantity'] = Variable<double>(quantity);
    map['avg_buy_price_paise'] = Variable<int>(avgBuyPricePaise);
    map['current_price_paise'] = Variable<int>(currentPricePaise);
    map['interest_rate_bps'] = Variable<int>(interestRateBps);
    map['owner_member_id'] = Variable<String>(ownerMemberId);
    map['visibility'] = Variable<String>(visibility);
    map['shared_with_csv'] = Variable<String>(sharedWithCsv);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  InvestmentsCompanion toCompanion(bool nullToAbsent) {
    return InvestmentsCompanion(
      id: Value(id),
      workspaceId: Value(workspaceId),
      name: Value(name),
      type: Value(type),
      symbolOrFolio: Value(symbolOrFolio),
      quantity: Value(quantity),
      avgBuyPricePaise: Value(avgBuyPricePaise),
      currentPricePaise: Value(currentPricePaise),
      interestRateBps: Value(interestRateBps),
      ownerMemberId: Value(ownerMemberId),
      visibility: Value(visibility),
      sharedWithCsv: Value(sharedWithCsv),
      updatedAt: Value(updatedAt),
    );
  }

  factory Investment.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Investment(
      id: serializer.fromJson<String>(json['id']),
      workspaceId: serializer.fromJson<String>(json['workspaceId']),
      name: serializer.fromJson<String>(json['name']),
      type: serializer.fromJson<String>(json['type']),
      symbolOrFolio: serializer.fromJson<String>(json['symbolOrFolio']),
      quantity: serializer.fromJson<double>(json['quantity']),
      avgBuyPricePaise: serializer.fromJson<int>(json['avgBuyPricePaise']),
      currentPricePaise: serializer.fromJson<int>(json['currentPricePaise']),
      interestRateBps: serializer.fromJson<int>(json['interestRateBps']),
      ownerMemberId: serializer.fromJson<String>(json['ownerMemberId']),
      visibility: serializer.fromJson<String>(json['visibility']),
      sharedWithCsv: serializer.fromJson<String>(json['sharedWithCsv']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'workspaceId': serializer.toJson<String>(workspaceId),
      'name': serializer.toJson<String>(name),
      'type': serializer.toJson<String>(type),
      'symbolOrFolio': serializer.toJson<String>(symbolOrFolio),
      'quantity': serializer.toJson<double>(quantity),
      'avgBuyPricePaise': serializer.toJson<int>(avgBuyPricePaise),
      'currentPricePaise': serializer.toJson<int>(currentPricePaise),
      'interestRateBps': serializer.toJson<int>(interestRateBps),
      'ownerMemberId': serializer.toJson<String>(ownerMemberId),
      'visibility': serializer.toJson<String>(visibility),
      'sharedWithCsv': serializer.toJson<String>(sharedWithCsv),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  Investment copyWith({
    String? id,
    String? workspaceId,
    String? name,
    String? type,
    String? symbolOrFolio,
    double? quantity,
    int? avgBuyPricePaise,
    int? currentPricePaise,
    int? interestRateBps,
    String? ownerMemberId,
    String? visibility,
    String? sharedWithCsv,
    int? updatedAt,
  }) => Investment(
    id: id ?? this.id,
    workspaceId: workspaceId ?? this.workspaceId,
    name: name ?? this.name,
    type: type ?? this.type,
    symbolOrFolio: symbolOrFolio ?? this.symbolOrFolio,
    quantity: quantity ?? this.quantity,
    avgBuyPricePaise: avgBuyPricePaise ?? this.avgBuyPricePaise,
    currentPricePaise: currentPricePaise ?? this.currentPricePaise,
    interestRateBps: interestRateBps ?? this.interestRateBps,
    ownerMemberId: ownerMemberId ?? this.ownerMemberId,
    visibility: visibility ?? this.visibility,
    sharedWithCsv: sharedWithCsv ?? this.sharedWithCsv,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  Investment copyWithCompanion(InvestmentsCompanion data) {
    return Investment(
      id: data.id.present ? data.id.value : this.id,
      workspaceId: data.workspaceId.present
          ? data.workspaceId.value
          : this.workspaceId,
      name: data.name.present ? data.name.value : this.name,
      type: data.type.present ? data.type.value : this.type,
      symbolOrFolio: data.symbolOrFolio.present
          ? data.symbolOrFolio.value
          : this.symbolOrFolio,
      quantity: data.quantity.present ? data.quantity.value : this.quantity,
      avgBuyPricePaise: data.avgBuyPricePaise.present
          ? data.avgBuyPricePaise.value
          : this.avgBuyPricePaise,
      currentPricePaise: data.currentPricePaise.present
          ? data.currentPricePaise.value
          : this.currentPricePaise,
      interestRateBps: data.interestRateBps.present
          ? data.interestRateBps.value
          : this.interestRateBps,
      ownerMemberId: data.ownerMemberId.present
          ? data.ownerMemberId.value
          : this.ownerMemberId,
      visibility: data.visibility.present
          ? data.visibility.value
          : this.visibility,
      sharedWithCsv: data.sharedWithCsv.present
          ? data.sharedWithCsv.value
          : this.sharedWithCsv,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Investment(')
          ..write('id: $id, ')
          ..write('workspaceId: $workspaceId, ')
          ..write('name: $name, ')
          ..write('type: $type, ')
          ..write('symbolOrFolio: $symbolOrFolio, ')
          ..write('quantity: $quantity, ')
          ..write('avgBuyPricePaise: $avgBuyPricePaise, ')
          ..write('currentPricePaise: $currentPricePaise, ')
          ..write('interestRateBps: $interestRateBps, ')
          ..write('ownerMemberId: $ownerMemberId, ')
          ..write('visibility: $visibility, ')
          ..write('sharedWithCsv: $sharedWithCsv, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    workspaceId,
    name,
    type,
    symbolOrFolio,
    quantity,
    avgBuyPricePaise,
    currentPricePaise,
    interestRateBps,
    ownerMemberId,
    visibility,
    sharedWithCsv,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Investment &&
          other.id == this.id &&
          other.workspaceId == this.workspaceId &&
          other.name == this.name &&
          other.type == this.type &&
          other.symbolOrFolio == this.symbolOrFolio &&
          other.quantity == this.quantity &&
          other.avgBuyPricePaise == this.avgBuyPricePaise &&
          other.currentPricePaise == this.currentPricePaise &&
          other.interestRateBps == this.interestRateBps &&
          other.ownerMemberId == this.ownerMemberId &&
          other.visibility == this.visibility &&
          other.sharedWithCsv == this.sharedWithCsv &&
          other.updatedAt == this.updatedAt);
}

class InvestmentsCompanion extends UpdateCompanion<Investment> {
  final Value<String> id;
  final Value<String> workspaceId;
  final Value<String> name;
  final Value<String> type;
  final Value<String> symbolOrFolio;
  final Value<double> quantity;
  final Value<int> avgBuyPricePaise;
  final Value<int> currentPricePaise;
  final Value<int> interestRateBps;
  final Value<String> ownerMemberId;
  final Value<String> visibility;
  final Value<String> sharedWithCsv;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const InvestmentsCompanion({
    this.id = const Value.absent(),
    this.workspaceId = const Value.absent(),
    this.name = const Value.absent(),
    this.type = const Value.absent(),
    this.symbolOrFolio = const Value.absent(),
    this.quantity = const Value.absent(),
    this.avgBuyPricePaise = const Value.absent(),
    this.currentPricePaise = const Value.absent(),
    this.interestRateBps = const Value.absent(),
    this.ownerMemberId = const Value.absent(),
    this.visibility = const Value.absent(),
    this.sharedWithCsv = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  InvestmentsCompanion.insert({
    required String id,
    required String workspaceId,
    required String name,
    required String type,
    this.symbolOrFolio = const Value.absent(),
    required double quantity,
    required int avgBuyPricePaise,
    required int currentPricePaise,
    this.interestRateBps = const Value.absent(),
    this.ownerMemberId = const Value.absent(),
    this.visibility = const Value.absent(),
    this.sharedWithCsv = const Value.absent(),
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       workspaceId = Value(workspaceId),
       name = Value(name),
       type = Value(type),
       quantity = Value(quantity),
       avgBuyPricePaise = Value(avgBuyPricePaise),
       currentPricePaise = Value(currentPricePaise),
       updatedAt = Value(updatedAt);
  static Insertable<Investment> custom({
    Expression<String>? id,
    Expression<String>? workspaceId,
    Expression<String>? name,
    Expression<String>? type,
    Expression<String>? symbolOrFolio,
    Expression<double>? quantity,
    Expression<int>? avgBuyPricePaise,
    Expression<int>? currentPricePaise,
    Expression<int>? interestRateBps,
    Expression<String>? ownerMemberId,
    Expression<String>? visibility,
    Expression<String>? sharedWithCsv,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (workspaceId != null) 'workspace_id': workspaceId,
      if (name != null) 'name': name,
      if (type != null) 'type': type,
      if (symbolOrFolio != null) 'symbol_or_folio': symbolOrFolio,
      if (quantity != null) 'quantity': quantity,
      if (avgBuyPricePaise != null) 'avg_buy_price_paise': avgBuyPricePaise,
      if (currentPricePaise != null) 'current_price_paise': currentPricePaise,
      if (interestRateBps != null) 'interest_rate_bps': interestRateBps,
      if (ownerMemberId != null) 'owner_member_id': ownerMemberId,
      if (visibility != null) 'visibility': visibility,
      if (sharedWithCsv != null) 'shared_with_csv': sharedWithCsv,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  InvestmentsCompanion copyWith({
    Value<String>? id,
    Value<String>? workspaceId,
    Value<String>? name,
    Value<String>? type,
    Value<String>? symbolOrFolio,
    Value<double>? quantity,
    Value<int>? avgBuyPricePaise,
    Value<int>? currentPricePaise,
    Value<int>? interestRateBps,
    Value<String>? ownerMemberId,
    Value<String>? visibility,
    Value<String>? sharedWithCsv,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return InvestmentsCompanion(
      id: id ?? this.id,
      workspaceId: workspaceId ?? this.workspaceId,
      name: name ?? this.name,
      type: type ?? this.type,
      symbolOrFolio: symbolOrFolio ?? this.symbolOrFolio,
      quantity: quantity ?? this.quantity,
      avgBuyPricePaise: avgBuyPricePaise ?? this.avgBuyPricePaise,
      currentPricePaise: currentPricePaise ?? this.currentPricePaise,
      interestRateBps: interestRateBps ?? this.interestRateBps,
      ownerMemberId: ownerMemberId ?? this.ownerMemberId,
      visibility: visibility ?? this.visibility,
      sharedWithCsv: sharedWithCsv ?? this.sharedWithCsv,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (workspaceId.present) {
      map['workspace_id'] = Variable<String>(workspaceId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (symbolOrFolio.present) {
      map['symbol_or_folio'] = Variable<String>(symbolOrFolio.value);
    }
    if (quantity.present) {
      map['quantity'] = Variable<double>(quantity.value);
    }
    if (avgBuyPricePaise.present) {
      map['avg_buy_price_paise'] = Variable<int>(avgBuyPricePaise.value);
    }
    if (currentPricePaise.present) {
      map['current_price_paise'] = Variable<int>(currentPricePaise.value);
    }
    if (interestRateBps.present) {
      map['interest_rate_bps'] = Variable<int>(interestRateBps.value);
    }
    if (ownerMemberId.present) {
      map['owner_member_id'] = Variable<String>(ownerMemberId.value);
    }
    if (visibility.present) {
      map['visibility'] = Variable<String>(visibility.value);
    }
    if (sharedWithCsv.present) {
      map['shared_with_csv'] = Variable<String>(sharedWithCsv.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('InvestmentsCompanion(')
          ..write('id: $id, ')
          ..write('workspaceId: $workspaceId, ')
          ..write('name: $name, ')
          ..write('type: $type, ')
          ..write('symbolOrFolio: $symbolOrFolio, ')
          ..write('quantity: $quantity, ')
          ..write('avgBuyPricePaise: $avgBuyPricePaise, ')
          ..write('currentPricePaise: $currentPricePaise, ')
          ..write('interestRateBps: $interestRateBps, ')
          ..write('ownerMemberId: $ownerMemberId, ')
          ..write('visibility: $visibility, ')
          ..write('sharedWithCsv: $sharedWithCsv, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MerchantLearningsTable extends MerchantLearnings
    with TableInfo<$MerchantLearningsTable, MerchantLearning> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MerchantLearningsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _normalizedMerchantMeta =
      const VerificationMeta('normalizedMerchant');
  @override
  late final GeneratedColumn<String> normalizedMerchant =
      GeneratedColumn<String>(
        'normalized_merchant',
        aliasedName,
        false,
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
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    normalizedMerchant,
    category,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'merchant_learnings';
  @override
  VerificationContext validateIntegrity(
    Insertable<MerchantLearning> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('normalized_merchant')) {
      context.handle(
        _normalizedMerchantMeta,
        normalizedMerchant.isAcceptableOrUnknown(
          data['normalized_merchant']!,
          _normalizedMerchantMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_normalizedMerchantMeta);
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryMeta);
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
  Set<GeneratedColumn> get $primaryKey => {normalizedMerchant};
  @override
  MerchantLearning map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MerchantLearning(
      normalizedMerchant: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}normalized_merchant'],
      )!,
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $MerchantLearningsTable createAlias(String alias) {
    return $MerchantLearningsTable(attachedDatabase, alias);
  }
}

class MerchantLearning extends DataClass
    implements Insertable<MerchantLearning> {
  final String normalizedMerchant;
  final String category;
  final int updatedAt;
  const MerchantLearning({
    required this.normalizedMerchant,
    required this.category,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['normalized_merchant'] = Variable<String>(normalizedMerchant);
    map['category'] = Variable<String>(category);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  MerchantLearningsCompanion toCompanion(bool nullToAbsent) {
    return MerchantLearningsCompanion(
      normalizedMerchant: Value(normalizedMerchant),
      category: Value(category),
      updatedAt: Value(updatedAt),
    );
  }

  factory MerchantLearning.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MerchantLearning(
      normalizedMerchant: serializer.fromJson<String>(
        json['normalizedMerchant'],
      ),
      category: serializer.fromJson<String>(json['category']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'normalizedMerchant': serializer.toJson<String>(normalizedMerchant),
      'category': serializer.toJson<String>(category),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  MerchantLearning copyWith({
    String? normalizedMerchant,
    String? category,
    int? updatedAt,
  }) => MerchantLearning(
    normalizedMerchant: normalizedMerchant ?? this.normalizedMerchant,
    category: category ?? this.category,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  MerchantLearning copyWithCompanion(MerchantLearningsCompanion data) {
    return MerchantLearning(
      normalizedMerchant: data.normalizedMerchant.present
          ? data.normalizedMerchant.value
          : this.normalizedMerchant,
      category: data.category.present ? data.category.value : this.category,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MerchantLearning(')
          ..write('normalizedMerchant: $normalizedMerchant, ')
          ..write('category: $category, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(normalizedMerchant, category, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MerchantLearning &&
          other.normalizedMerchant == this.normalizedMerchant &&
          other.category == this.category &&
          other.updatedAt == this.updatedAt);
}

class MerchantLearningsCompanion extends UpdateCompanion<MerchantLearning> {
  final Value<String> normalizedMerchant;
  final Value<String> category;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const MerchantLearningsCompanion({
    this.normalizedMerchant = const Value.absent(),
    this.category = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MerchantLearningsCompanion.insert({
    required String normalizedMerchant,
    required String category,
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : normalizedMerchant = Value(normalizedMerchant),
       category = Value(category),
       updatedAt = Value(updatedAt);
  static Insertable<MerchantLearning> custom({
    Expression<String>? normalizedMerchant,
    Expression<String>? category,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (normalizedMerchant != null) 'normalized_merchant': normalizedMerchant,
      if (category != null) 'category': category,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MerchantLearningsCompanion copyWith({
    Value<String>? normalizedMerchant,
    Value<String>? category,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return MerchantLearningsCompanion(
      normalizedMerchant: normalizedMerchant ?? this.normalizedMerchant,
      category: category ?? this.category,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (normalizedMerchant.present) {
      map['normalized_merchant'] = Variable<String>(normalizedMerchant.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MerchantLearningsCompanion(')
          ..write('normalizedMerchant: $normalizedMerchant, ')
          ..write('category: $category, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ImportBatchesTable extends ImportBatches
    with TableInfo<$ImportBatchesTable, ImportBatche> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ImportBatchesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _workspaceIdMeta = const VerificationMeta(
    'workspaceId',
  );
  @override
  late final GeneratedColumn<String> workspaceId = GeneratedColumn<String>(
    'workspace_id',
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
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _importedCountMeta = const VerificationMeta(
    'importedCount',
  );
  @override
  late final GeneratedColumn<int> importedCount = GeneratedColumn<int>(
    'imported_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _duplicateCountMeta = const VerificationMeta(
    'duplicateCount',
  );
  @override
  late final GeneratedColumn<int> duplicateCount = GeneratedColumn<int>(
    'duplicate_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ownerMemberIdMeta = const VerificationMeta(
    'ownerMemberId',
  );
  @override
  late final GeneratedColumn<String> ownerMemberId = GeneratedColumn<String>(
    'owner_member_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _visibilityMeta = const VerificationMeta(
    'visibility',
  );
  @override
  late final GeneratedColumn<String> visibility = GeneratedColumn<String>(
    'visibility',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('FULLY_SHARED'),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    workspaceId,
    fileName,
    source,
    importedCount,
    duplicateCount,
    ownerMemberId,
    visibility,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'import_batches';
  @override
  VerificationContext validateIntegrity(
    Insertable<ImportBatche> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('workspace_id')) {
      context.handle(
        _workspaceIdMeta,
        workspaceId.isAcceptableOrUnknown(
          data['workspace_id']!,
          _workspaceIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_workspaceIdMeta);
    }
    if (data.containsKey('file_name')) {
      context.handle(
        _fileNameMeta,
        fileName.isAcceptableOrUnknown(data['file_name']!, _fileNameMeta),
      );
    } else if (isInserting) {
      context.missing(_fileNameMeta);
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceMeta);
    }
    if (data.containsKey('imported_count')) {
      context.handle(
        _importedCountMeta,
        importedCount.isAcceptableOrUnknown(
          data['imported_count']!,
          _importedCountMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_importedCountMeta);
    }
    if (data.containsKey('duplicate_count')) {
      context.handle(
        _duplicateCountMeta,
        duplicateCount.isAcceptableOrUnknown(
          data['duplicate_count']!,
          _duplicateCountMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_duplicateCountMeta);
    }
    if (data.containsKey('owner_member_id')) {
      context.handle(
        _ownerMemberIdMeta,
        ownerMemberId.isAcceptableOrUnknown(
          data['owner_member_id']!,
          _ownerMemberIdMeta,
        ),
      );
    }
    if (data.containsKey('visibility')) {
      context.handle(
        _visibilityMeta,
        visibility.isAcceptableOrUnknown(data['visibility']!, _visibilityMeta),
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
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ImportBatche map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ImportBatche(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      workspaceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}workspace_id'],
      )!,
      fileName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_name'],
      )!,
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      importedCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}imported_count'],
      )!,
      duplicateCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}duplicate_count'],
      )!,
      ownerMemberId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_member_id'],
      )!,
      visibility: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}visibility'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $ImportBatchesTable createAlias(String alias) {
    return $ImportBatchesTable(attachedDatabase, alias);
  }
}

class ImportBatche extends DataClass implements Insertable<ImportBatche> {
  final String id;
  final String workspaceId;
  final String fileName;
  final String source;
  final int importedCount;
  final int duplicateCount;
  final String ownerMemberId;
  final String visibility;
  final int createdAt;
  const ImportBatche({
    required this.id,
    required this.workspaceId,
    required this.fileName,
    required this.source,
    required this.importedCount,
    required this.duplicateCount,
    required this.ownerMemberId,
    required this.visibility,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['workspace_id'] = Variable<String>(workspaceId);
    map['file_name'] = Variable<String>(fileName);
    map['source'] = Variable<String>(source);
    map['imported_count'] = Variable<int>(importedCount);
    map['duplicate_count'] = Variable<int>(duplicateCount);
    map['owner_member_id'] = Variable<String>(ownerMemberId);
    map['visibility'] = Variable<String>(visibility);
    map['created_at'] = Variable<int>(createdAt);
    return map;
  }

  ImportBatchesCompanion toCompanion(bool nullToAbsent) {
    return ImportBatchesCompanion(
      id: Value(id),
      workspaceId: Value(workspaceId),
      fileName: Value(fileName),
      source: Value(source),
      importedCount: Value(importedCount),
      duplicateCount: Value(duplicateCount),
      ownerMemberId: Value(ownerMemberId),
      visibility: Value(visibility),
      createdAt: Value(createdAt),
    );
  }

  factory ImportBatche.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ImportBatche(
      id: serializer.fromJson<String>(json['id']),
      workspaceId: serializer.fromJson<String>(json['workspaceId']),
      fileName: serializer.fromJson<String>(json['fileName']),
      source: serializer.fromJson<String>(json['source']),
      importedCount: serializer.fromJson<int>(json['importedCount']),
      duplicateCount: serializer.fromJson<int>(json['duplicateCount']),
      ownerMemberId: serializer.fromJson<String>(json['ownerMemberId']),
      visibility: serializer.fromJson<String>(json['visibility']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'workspaceId': serializer.toJson<String>(workspaceId),
      'fileName': serializer.toJson<String>(fileName),
      'source': serializer.toJson<String>(source),
      'importedCount': serializer.toJson<int>(importedCount),
      'duplicateCount': serializer.toJson<int>(duplicateCount),
      'ownerMemberId': serializer.toJson<String>(ownerMemberId),
      'visibility': serializer.toJson<String>(visibility),
      'createdAt': serializer.toJson<int>(createdAt),
    };
  }

  ImportBatche copyWith({
    String? id,
    String? workspaceId,
    String? fileName,
    String? source,
    int? importedCount,
    int? duplicateCount,
    String? ownerMemberId,
    String? visibility,
    int? createdAt,
  }) => ImportBatche(
    id: id ?? this.id,
    workspaceId: workspaceId ?? this.workspaceId,
    fileName: fileName ?? this.fileName,
    source: source ?? this.source,
    importedCount: importedCount ?? this.importedCount,
    duplicateCount: duplicateCount ?? this.duplicateCount,
    ownerMemberId: ownerMemberId ?? this.ownerMemberId,
    visibility: visibility ?? this.visibility,
    createdAt: createdAt ?? this.createdAt,
  );
  ImportBatche copyWithCompanion(ImportBatchesCompanion data) {
    return ImportBatche(
      id: data.id.present ? data.id.value : this.id,
      workspaceId: data.workspaceId.present
          ? data.workspaceId.value
          : this.workspaceId,
      fileName: data.fileName.present ? data.fileName.value : this.fileName,
      source: data.source.present ? data.source.value : this.source,
      importedCount: data.importedCount.present
          ? data.importedCount.value
          : this.importedCount,
      duplicateCount: data.duplicateCount.present
          ? data.duplicateCount.value
          : this.duplicateCount,
      ownerMemberId: data.ownerMemberId.present
          ? data.ownerMemberId.value
          : this.ownerMemberId,
      visibility: data.visibility.present
          ? data.visibility.value
          : this.visibility,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ImportBatche(')
          ..write('id: $id, ')
          ..write('workspaceId: $workspaceId, ')
          ..write('fileName: $fileName, ')
          ..write('source: $source, ')
          ..write('importedCount: $importedCount, ')
          ..write('duplicateCount: $duplicateCount, ')
          ..write('ownerMemberId: $ownerMemberId, ')
          ..write('visibility: $visibility, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    workspaceId,
    fileName,
    source,
    importedCount,
    duplicateCount,
    ownerMemberId,
    visibility,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ImportBatche &&
          other.id == this.id &&
          other.workspaceId == this.workspaceId &&
          other.fileName == this.fileName &&
          other.source == this.source &&
          other.importedCount == this.importedCount &&
          other.duplicateCount == this.duplicateCount &&
          other.ownerMemberId == this.ownerMemberId &&
          other.visibility == this.visibility &&
          other.createdAt == this.createdAt);
}

class ImportBatchesCompanion extends UpdateCompanion<ImportBatche> {
  final Value<String> id;
  final Value<String> workspaceId;
  final Value<String> fileName;
  final Value<String> source;
  final Value<int> importedCount;
  final Value<int> duplicateCount;
  final Value<String> ownerMemberId;
  final Value<String> visibility;
  final Value<int> createdAt;
  final Value<int> rowid;
  const ImportBatchesCompanion({
    this.id = const Value.absent(),
    this.workspaceId = const Value.absent(),
    this.fileName = const Value.absent(),
    this.source = const Value.absent(),
    this.importedCount = const Value.absent(),
    this.duplicateCount = const Value.absent(),
    this.ownerMemberId = const Value.absent(),
    this.visibility = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ImportBatchesCompanion.insert({
    required String id,
    required String workspaceId,
    required String fileName,
    required String source,
    required int importedCount,
    required int duplicateCount,
    this.ownerMemberId = const Value.absent(),
    this.visibility = const Value.absent(),
    required int createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       workspaceId = Value(workspaceId),
       fileName = Value(fileName),
       source = Value(source),
       importedCount = Value(importedCount),
       duplicateCount = Value(duplicateCount),
       createdAt = Value(createdAt);
  static Insertable<ImportBatche> custom({
    Expression<String>? id,
    Expression<String>? workspaceId,
    Expression<String>? fileName,
    Expression<String>? source,
    Expression<int>? importedCount,
    Expression<int>? duplicateCount,
    Expression<String>? ownerMemberId,
    Expression<String>? visibility,
    Expression<int>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (workspaceId != null) 'workspace_id': workspaceId,
      if (fileName != null) 'file_name': fileName,
      if (source != null) 'source': source,
      if (importedCount != null) 'imported_count': importedCount,
      if (duplicateCount != null) 'duplicate_count': duplicateCount,
      if (ownerMemberId != null) 'owner_member_id': ownerMemberId,
      if (visibility != null) 'visibility': visibility,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ImportBatchesCompanion copyWith({
    Value<String>? id,
    Value<String>? workspaceId,
    Value<String>? fileName,
    Value<String>? source,
    Value<int>? importedCount,
    Value<int>? duplicateCount,
    Value<String>? ownerMemberId,
    Value<String>? visibility,
    Value<int>? createdAt,
    Value<int>? rowid,
  }) {
    return ImportBatchesCompanion(
      id: id ?? this.id,
      workspaceId: workspaceId ?? this.workspaceId,
      fileName: fileName ?? this.fileName,
      source: source ?? this.source,
      importedCount: importedCount ?? this.importedCount,
      duplicateCount: duplicateCount ?? this.duplicateCount,
      ownerMemberId: ownerMemberId ?? this.ownerMemberId,
      visibility: visibility ?? this.visibility,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (workspaceId.present) {
      map['workspace_id'] = Variable<String>(workspaceId.value);
    }
    if (fileName.present) {
      map['file_name'] = Variable<String>(fileName.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (importedCount.present) {
      map['imported_count'] = Variable<int>(importedCount.value);
    }
    if (duplicateCount.present) {
      map['duplicate_count'] = Variable<int>(duplicateCount.value);
    }
    if (ownerMemberId.present) {
      map['owner_member_id'] = Variable<String>(ownerMemberId.value);
    }
    if (visibility.present) {
      map['visibility'] = Variable<String>(visibility.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ImportBatchesCompanion(')
          ..write('id: $id, ')
          ..write('workspaceId: $workspaceId, ')
          ..write('fileName: $fileName, ')
          ..write('source: $source, ')
          ..write('importedCount: $importedCount, ')
          ..write('duplicateCount: $duplicateCount, ')
          ..write('ownerMemberId: $ownerMemberId, ')
          ..write('visibility: $visibility, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $WorkspaceInvitationsTable extends WorkspaceInvitations
    with TableInfo<$WorkspaceInvitationsTable, WorkspaceInvitation> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WorkspaceInvitationsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _workspaceIdMeta = const VerificationMeta(
    'workspaceId',
  );
  @override
  late final GeneratedColumn<String> workspaceId = GeneratedColumn<String>(
    'workspace_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES workspaces (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _invitedEmailOrLabelMeta =
      const VerificationMeta('invitedEmailOrLabel');
  @override
  late final GeneratedColumn<String> invitedEmailOrLabel =
      GeneratedColumn<String>(
        'invited_email_or_label',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _roleMeta = const VerificationMeta('role');
  @override
  late final GeneratedColumn<String> role = GeneratedColumn<String>(
    'role',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _tokenHashMeta = const VerificationMeta(
    'tokenHash',
  );
  @override
  late final GeneratedColumn<String> tokenHash = GeneratedColumn<String>(
    'token_hash',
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
    defaultValue: const Constant('PENDING'),
  );
  static const VerificationMeta _expiresAtMillisMeta = const VerificationMeta(
    'expiresAtMillis',
  );
  @override
  late final GeneratedColumn<int> expiresAtMillis = GeneratedColumn<int>(
    'expires_at_millis',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    workspaceId,
    invitedEmailOrLabel,
    role,
    tokenHash,
    status,
    expiresAtMillis,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'workspace_invitations';
  @override
  VerificationContext validateIntegrity(
    Insertable<WorkspaceInvitation> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('workspace_id')) {
      context.handle(
        _workspaceIdMeta,
        workspaceId.isAcceptableOrUnknown(
          data['workspace_id']!,
          _workspaceIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_workspaceIdMeta);
    }
    if (data.containsKey('invited_email_or_label')) {
      context.handle(
        _invitedEmailOrLabelMeta,
        invitedEmailOrLabel.isAcceptableOrUnknown(
          data['invited_email_or_label']!,
          _invitedEmailOrLabelMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_invitedEmailOrLabelMeta);
    }
    if (data.containsKey('role')) {
      context.handle(
        _roleMeta,
        role.isAcceptableOrUnknown(data['role']!, _roleMeta),
      );
    } else if (isInserting) {
      context.missing(_roleMeta);
    }
    if (data.containsKey('token_hash')) {
      context.handle(
        _tokenHashMeta,
        tokenHash.isAcceptableOrUnknown(data['token_hash']!, _tokenHashMeta),
      );
    } else if (isInserting) {
      context.missing(_tokenHashMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('expires_at_millis')) {
      context.handle(
        _expiresAtMillisMeta,
        expiresAtMillis.isAcceptableOrUnknown(
          data['expires_at_millis']!,
          _expiresAtMillisMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_expiresAtMillisMeta);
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
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  WorkspaceInvitation map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WorkspaceInvitation(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      workspaceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}workspace_id'],
      )!,
      invitedEmailOrLabel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}invited_email_or_label'],
      )!,
      role: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}role'],
      )!,
      tokenHash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}token_hash'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      expiresAtMillis: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}expires_at_millis'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $WorkspaceInvitationsTable createAlias(String alias) {
    return $WorkspaceInvitationsTable(attachedDatabase, alias);
  }
}

class WorkspaceInvitation extends DataClass
    implements Insertable<WorkspaceInvitation> {
  final String id;
  final String workspaceId;
  final String invitedEmailOrLabel;
  final String role;
  final String tokenHash;
  final String status;
  final int expiresAtMillis;
  final int createdAt;
  const WorkspaceInvitation({
    required this.id,
    required this.workspaceId,
    required this.invitedEmailOrLabel,
    required this.role,
    required this.tokenHash,
    required this.status,
    required this.expiresAtMillis,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['workspace_id'] = Variable<String>(workspaceId);
    map['invited_email_or_label'] = Variable<String>(invitedEmailOrLabel);
    map['role'] = Variable<String>(role);
    map['token_hash'] = Variable<String>(tokenHash);
    map['status'] = Variable<String>(status);
    map['expires_at_millis'] = Variable<int>(expiresAtMillis);
    map['created_at'] = Variable<int>(createdAt);
    return map;
  }

  WorkspaceInvitationsCompanion toCompanion(bool nullToAbsent) {
    return WorkspaceInvitationsCompanion(
      id: Value(id),
      workspaceId: Value(workspaceId),
      invitedEmailOrLabel: Value(invitedEmailOrLabel),
      role: Value(role),
      tokenHash: Value(tokenHash),
      status: Value(status),
      expiresAtMillis: Value(expiresAtMillis),
      createdAt: Value(createdAt),
    );
  }

  factory WorkspaceInvitation.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WorkspaceInvitation(
      id: serializer.fromJson<String>(json['id']),
      workspaceId: serializer.fromJson<String>(json['workspaceId']),
      invitedEmailOrLabel: serializer.fromJson<String>(
        json['invitedEmailOrLabel'],
      ),
      role: serializer.fromJson<String>(json['role']),
      tokenHash: serializer.fromJson<String>(json['tokenHash']),
      status: serializer.fromJson<String>(json['status']),
      expiresAtMillis: serializer.fromJson<int>(json['expiresAtMillis']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'workspaceId': serializer.toJson<String>(workspaceId),
      'invitedEmailOrLabel': serializer.toJson<String>(invitedEmailOrLabel),
      'role': serializer.toJson<String>(role),
      'tokenHash': serializer.toJson<String>(tokenHash),
      'status': serializer.toJson<String>(status),
      'expiresAtMillis': serializer.toJson<int>(expiresAtMillis),
      'createdAt': serializer.toJson<int>(createdAt),
    };
  }

  WorkspaceInvitation copyWith({
    String? id,
    String? workspaceId,
    String? invitedEmailOrLabel,
    String? role,
    String? tokenHash,
    String? status,
    int? expiresAtMillis,
    int? createdAt,
  }) => WorkspaceInvitation(
    id: id ?? this.id,
    workspaceId: workspaceId ?? this.workspaceId,
    invitedEmailOrLabel: invitedEmailOrLabel ?? this.invitedEmailOrLabel,
    role: role ?? this.role,
    tokenHash: tokenHash ?? this.tokenHash,
    status: status ?? this.status,
    expiresAtMillis: expiresAtMillis ?? this.expiresAtMillis,
    createdAt: createdAt ?? this.createdAt,
  );
  WorkspaceInvitation copyWithCompanion(WorkspaceInvitationsCompanion data) {
    return WorkspaceInvitation(
      id: data.id.present ? data.id.value : this.id,
      workspaceId: data.workspaceId.present
          ? data.workspaceId.value
          : this.workspaceId,
      invitedEmailOrLabel: data.invitedEmailOrLabel.present
          ? data.invitedEmailOrLabel.value
          : this.invitedEmailOrLabel,
      role: data.role.present ? data.role.value : this.role,
      tokenHash: data.tokenHash.present ? data.tokenHash.value : this.tokenHash,
      status: data.status.present ? data.status.value : this.status,
      expiresAtMillis: data.expiresAtMillis.present
          ? data.expiresAtMillis.value
          : this.expiresAtMillis,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WorkspaceInvitation(')
          ..write('id: $id, ')
          ..write('workspaceId: $workspaceId, ')
          ..write('invitedEmailOrLabel: $invitedEmailOrLabel, ')
          ..write('role: $role, ')
          ..write('tokenHash: $tokenHash, ')
          ..write('status: $status, ')
          ..write('expiresAtMillis: $expiresAtMillis, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    workspaceId,
    invitedEmailOrLabel,
    role,
    tokenHash,
    status,
    expiresAtMillis,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WorkspaceInvitation &&
          other.id == this.id &&
          other.workspaceId == this.workspaceId &&
          other.invitedEmailOrLabel == this.invitedEmailOrLabel &&
          other.role == this.role &&
          other.tokenHash == this.tokenHash &&
          other.status == this.status &&
          other.expiresAtMillis == this.expiresAtMillis &&
          other.createdAt == this.createdAt);
}

class WorkspaceInvitationsCompanion
    extends UpdateCompanion<WorkspaceInvitation> {
  final Value<String> id;
  final Value<String> workspaceId;
  final Value<String> invitedEmailOrLabel;
  final Value<String> role;
  final Value<String> tokenHash;
  final Value<String> status;
  final Value<int> expiresAtMillis;
  final Value<int> createdAt;
  final Value<int> rowid;
  const WorkspaceInvitationsCompanion({
    this.id = const Value.absent(),
    this.workspaceId = const Value.absent(),
    this.invitedEmailOrLabel = const Value.absent(),
    this.role = const Value.absent(),
    this.tokenHash = const Value.absent(),
    this.status = const Value.absent(),
    this.expiresAtMillis = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  WorkspaceInvitationsCompanion.insert({
    required String id,
    required String workspaceId,
    required String invitedEmailOrLabel,
    required String role,
    required String tokenHash,
    this.status = const Value.absent(),
    required int expiresAtMillis,
    required int createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       workspaceId = Value(workspaceId),
       invitedEmailOrLabel = Value(invitedEmailOrLabel),
       role = Value(role),
       tokenHash = Value(tokenHash),
       expiresAtMillis = Value(expiresAtMillis),
       createdAt = Value(createdAt);
  static Insertable<WorkspaceInvitation> custom({
    Expression<String>? id,
    Expression<String>? workspaceId,
    Expression<String>? invitedEmailOrLabel,
    Expression<String>? role,
    Expression<String>? tokenHash,
    Expression<String>? status,
    Expression<int>? expiresAtMillis,
    Expression<int>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (workspaceId != null) 'workspace_id': workspaceId,
      if (invitedEmailOrLabel != null)
        'invited_email_or_label': invitedEmailOrLabel,
      if (role != null) 'role': role,
      if (tokenHash != null) 'token_hash': tokenHash,
      if (status != null) 'status': status,
      if (expiresAtMillis != null) 'expires_at_millis': expiresAtMillis,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  WorkspaceInvitationsCompanion copyWith({
    Value<String>? id,
    Value<String>? workspaceId,
    Value<String>? invitedEmailOrLabel,
    Value<String>? role,
    Value<String>? tokenHash,
    Value<String>? status,
    Value<int>? expiresAtMillis,
    Value<int>? createdAt,
    Value<int>? rowid,
  }) {
    return WorkspaceInvitationsCompanion(
      id: id ?? this.id,
      workspaceId: workspaceId ?? this.workspaceId,
      invitedEmailOrLabel: invitedEmailOrLabel ?? this.invitedEmailOrLabel,
      role: role ?? this.role,
      tokenHash: tokenHash ?? this.tokenHash,
      status: status ?? this.status,
      expiresAtMillis: expiresAtMillis ?? this.expiresAtMillis,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (workspaceId.present) {
      map['workspace_id'] = Variable<String>(workspaceId.value);
    }
    if (invitedEmailOrLabel.present) {
      map['invited_email_or_label'] = Variable<String>(
        invitedEmailOrLabel.value,
      );
    }
    if (role.present) {
      map['role'] = Variable<String>(role.value);
    }
    if (tokenHash.present) {
      map['token_hash'] = Variable<String>(tokenHash.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (expiresAtMillis.present) {
      map['expires_at_millis'] = Variable<int>(expiresAtMillis.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WorkspaceInvitationsCompanion(')
          ..write('id: $id, ')
          ..write('workspaceId: $workspaceId, ')
          ..write('invitedEmailOrLabel: $invitedEmailOrLabel, ')
          ..write('role: $role, ')
          ..write('tokenHash: $tokenHash, ')
          ..write('status: $status, ')
          ..write('expiresAtMillis: $expiresAtMillis, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $VaultDocumentsTable extends VaultDocuments
    with TableInfo<$VaultDocumentsTable, VaultDocument> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $VaultDocumentsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _workspaceIdMeta = const VerificationMeta(
    'workspaceId',
  );
  @override
  late final GeneratedColumn<String> workspaceId = GeneratedColumn<String>(
    'workspace_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES workspaces (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _originalFileNameMeta = const VerificationMeta(
    'originalFileName',
  );
  @override
  late final GeneratedColumn<String> originalFileName = GeneratedColumn<String>(
    'original_file_name',
    aliasedName,
    false,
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
    requiredDuringInsert: true,
  );
  static const VerificationMeta _mimeTypeMeta = const VerificationMeta(
    'mimeType',
  );
  @override
  late final GeneratedColumn<String> mimeType = GeneratedColumn<String>(
    'mime_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _encryptedFilePathMeta = const VerificationMeta(
    'encryptedFilePath',
  );
  @override
  late final GeneratedColumn<String> encryptedFilePath =
      GeneratedColumn<String>(
        'encrypted_file_path',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _fileSizeBytesMeta = const VerificationMeta(
    'fileSizeBytes',
  );
  @override
  late final GeneratedColumn<int> fileSizeBytes = GeneratedColumn<int>(
    'file_size_bytes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sha256DigestMeta = const VerificationMeta(
    'sha256Digest',
  );
  @override
  late final GeneratedColumn<String> sha256Digest = GeneratedColumn<String>(
    'sha256_digest',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _linkedEntryIdMeta = const VerificationMeta(
    'linkedEntryId',
  );
  @override
  late final GeneratedColumn<String> linkedEntryId = GeneratedColumn<String>(
    'linked_entry_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _expiryDateMillisMeta = const VerificationMeta(
    'expiryDateMillis',
  );
  @override
  late final GeneratedColumn<int> expiryDateMillis = GeneratedColumn<int>(
    'expiry_date_millis',
    aliasedName,
    true,
    type: DriftSqlType.int,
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
  static const VerificationMeta _ownerMemberIdMeta = const VerificationMeta(
    'ownerMemberId',
  );
  @override
  late final GeneratedColumn<String> ownerMemberId = GeneratedColumn<String>(
    'owner_member_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _visibilityMeta = const VerificationMeta(
    'visibility',
  );
  @override
  late final GeneratedColumn<String> visibility = GeneratedColumn<String>(
    'visibility',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('PRIVATE'),
  );
  static const VerificationMeta _sharedWithCsvMeta = const VerificationMeta(
    'sharedWithCsv',
  );
  @override
  late final GeneratedColumn<String> sharedWithCsv = GeneratedColumn<String>(
    'shared_with_csv',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    workspaceId,
    title,
    originalFileName,
    category,
    mimeType,
    encryptedFilePath,
    fileSizeBytes,
    sha256Digest,
    linkedEntryId,
    expiryDateMillis,
    notes,
    ownerMemberId,
    visibility,
    sharedWithCsv,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'vault_documents';
  @override
  VerificationContext validateIntegrity(
    Insertable<VaultDocument> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('workspace_id')) {
      context.handle(
        _workspaceIdMeta,
        workspaceId.isAcceptableOrUnknown(
          data['workspace_id']!,
          _workspaceIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_workspaceIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('original_file_name')) {
      context.handle(
        _originalFileNameMeta,
        originalFileName.isAcceptableOrUnknown(
          data['original_file_name']!,
          _originalFileNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_originalFileNameMeta);
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryMeta);
    }
    if (data.containsKey('mime_type')) {
      context.handle(
        _mimeTypeMeta,
        mimeType.isAcceptableOrUnknown(data['mime_type']!, _mimeTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_mimeTypeMeta);
    }
    if (data.containsKey('encrypted_file_path')) {
      context.handle(
        _encryptedFilePathMeta,
        encryptedFilePath.isAcceptableOrUnknown(
          data['encrypted_file_path']!,
          _encryptedFilePathMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_encryptedFilePathMeta);
    }
    if (data.containsKey('file_size_bytes')) {
      context.handle(
        _fileSizeBytesMeta,
        fileSizeBytes.isAcceptableOrUnknown(
          data['file_size_bytes']!,
          _fileSizeBytesMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_fileSizeBytesMeta);
    }
    if (data.containsKey('sha256_digest')) {
      context.handle(
        _sha256DigestMeta,
        sha256Digest.isAcceptableOrUnknown(
          data['sha256_digest']!,
          _sha256DigestMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_sha256DigestMeta);
    }
    if (data.containsKey('linked_entry_id')) {
      context.handle(
        _linkedEntryIdMeta,
        linkedEntryId.isAcceptableOrUnknown(
          data['linked_entry_id']!,
          _linkedEntryIdMeta,
        ),
      );
    }
    if (data.containsKey('expiry_date_millis')) {
      context.handle(
        _expiryDateMillisMeta,
        expiryDateMillis.isAcceptableOrUnknown(
          data['expiry_date_millis']!,
          _expiryDateMillisMeta,
        ),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('owner_member_id')) {
      context.handle(
        _ownerMemberIdMeta,
        ownerMemberId.isAcceptableOrUnknown(
          data['owner_member_id']!,
          _ownerMemberIdMeta,
        ),
      );
    }
    if (data.containsKey('visibility')) {
      context.handle(
        _visibilityMeta,
        visibility.isAcceptableOrUnknown(data['visibility']!, _visibilityMeta),
      );
    }
    if (data.containsKey('shared_with_csv')) {
      context.handle(
        _sharedWithCsvMeta,
        sharedWithCsv.isAcceptableOrUnknown(
          data['shared_with_csv']!,
          _sharedWithCsvMeta,
        ),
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
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  VaultDocument map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return VaultDocument(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      workspaceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}workspace_id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      originalFileName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}original_file_name'],
      )!,
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      )!,
      mimeType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mime_type'],
      )!,
      encryptedFilePath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}encrypted_file_path'],
      )!,
      fileSizeBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}file_size_bytes'],
      )!,
      sha256Digest: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sha256_digest'],
      )!,
      linkedEntryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}linked_entry_id'],
      ),
      expiryDateMillis: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}expiry_date_millis'],
      ),
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      )!,
      ownerMemberId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_member_id'],
      )!,
      visibility: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}visibility'],
      )!,
      sharedWithCsv: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}shared_with_csv'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $VaultDocumentsTable createAlias(String alias) {
    return $VaultDocumentsTable(attachedDatabase, alias);
  }
}

class VaultDocument extends DataClass implements Insertable<VaultDocument> {
  final String id;
  final String workspaceId;
  final String title;
  final String originalFileName;
  final String category;
  final String mimeType;
  final String encryptedFilePath;
  final int fileSizeBytes;
  final String sha256Digest;
  final String? linkedEntryId;
  final int? expiryDateMillis;
  final String notes;
  final String ownerMemberId;
  final String visibility;
  final String sharedWithCsv;
  final int createdAt;
  final int updatedAt;
  const VaultDocument({
    required this.id,
    required this.workspaceId,
    required this.title,
    required this.originalFileName,
    required this.category,
    required this.mimeType,
    required this.encryptedFilePath,
    required this.fileSizeBytes,
    required this.sha256Digest,
    this.linkedEntryId,
    this.expiryDateMillis,
    required this.notes,
    required this.ownerMemberId,
    required this.visibility,
    required this.sharedWithCsv,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['workspace_id'] = Variable<String>(workspaceId);
    map['title'] = Variable<String>(title);
    map['original_file_name'] = Variable<String>(originalFileName);
    map['category'] = Variable<String>(category);
    map['mime_type'] = Variable<String>(mimeType);
    map['encrypted_file_path'] = Variable<String>(encryptedFilePath);
    map['file_size_bytes'] = Variable<int>(fileSizeBytes);
    map['sha256_digest'] = Variable<String>(sha256Digest);
    if (!nullToAbsent || linkedEntryId != null) {
      map['linked_entry_id'] = Variable<String>(linkedEntryId);
    }
    if (!nullToAbsent || expiryDateMillis != null) {
      map['expiry_date_millis'] = Variable<int>(expiryDateMillis);
    }
    map['notes'] = Variable<String>(notes);
    map['owner_member_id'] = Variable<String>(ownerMemberId);
    map['visibility'] = Variable<String>(visibility);
    map['shared_with_csv'] = Variable<String>(sharedWithCsv);
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  VaultDocumentsCompanion toCompanion(bool nullToAbsent) {
    return VaultDocumentsCompanion(
      id: Value(id),
      workspaceId: Value(workspaceId),
      title: Value(title),
      originalFileName: Value(originalFileName),
      category: Value(category),
      mimeType: Value(mimeType),
      encryptedFilePath: Value(encryptedFilePath),
      fileSizeBytes: Value(fileSizeBytes),
      sha256Digest: Value(sha256Digest),
      linkedEntryId: linkedEntryId == null && nullToAbsent
          ? const Value.absent()
          : Value(linkedEntryId),
      expiryDateMillis: expiryDateMillis == null && nullToAbsent
          ? const Value.absent()
          : Value(expiryDateMillis),
      notes: Value(notes),
      ownerMemberId: Value(ownerMemberId),
      visibility: Value(visibility),
      sharedWithCsv: Value(sharedWithCsv),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory VaultDocument.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return VaultDocument(
      id: serializer.fromJson<String>(json['id']),
      workspaceId: serializer.fromJson<String>(json['workspaceId']),
      title: serializer.fromJson<String>(json['title']),
      originalFileName: serializer.fromJson<String>(json['originalFileName']),
      category: serializer.fromJson<String>(json['category']),
      mimeType: serializer.fromJson<String>(json['mimeType']),
      encryptedFilePath: serializer.fromJson<String>(json['encryptedFilePath']),
      fileSizeBytes: serializer.fromJson<int>(json['fileSizeBytes']),
      sha256Digest: serializer.fromJson<String>(json['sha256Digest']),
      linkedEntryId: serializer.fromJson<String?>(json['linkedEntryId']),
      expiryDateMillis: serializer.fromJson<int?>(json['expiryDateMillis']),
      notes: serializer.fromJson<String>(json['notes']),
      ownerMemberId: serializer.fromJson<String>(json['ownerMemberId']),
      visibility: serializer.fromJson<String>(json['visibility']),
      sharedWithCsv: serializer.fromJson<String>(json['sharedWithCsv']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'workspaceId': serializer.toJson<String>(workspaceId),
      'title': serializer.toJson<String>(title),
      'originalFileName': serializer.toJson<String>(originalFileName),
      'category': serializer.toJson<String>(category),
      'mimeType': serializer.toJson<String>(mimeType),
      'encryptedFilePath': serializer.toJson<String>(encryptedFilePath),
      'fileSizeBytes': serializer.toJson<int>(fileSizeBytes),
      'sha256Digest': serializer.toJson<String>(sha256Digest),
      'linkedEntryId': serializer.toJson<String?>(linkedEntryId),
      'expiryDateMillis': serializer.toJson<int?>(expiryDateMillis),
      'notes': serializer.toJson<String>(notes),
      'ownerMemberId': serializer.toJson<String>(ownerMemberId),
      'visibility': serializer.toJson<String>(visibility),
      'sharedWithCsv': serializer.toJson<String>(sharedWithCsv),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  VaultDocument copyWith({
    String? id,
    String? workspaceId,
    String? title,
    String? originalFileName,
    String? category,
    String? mimeType,
    String? encryptedFilePath,
    int? fileSizeBytes,
    String? sha256Digest,
    Value<String?> linkedEntryId = const Value.absent(),
    Value<int?> expiryDateMillis = const Value.absent(),
    String? notes,
    String? ownerMemberId,
    String? visibility,
    String? sharedWithCsv,
    int? createdAt,
    int? updatedAt,
  }) => VaultDocument(
    id: id ?? this.id,
    workspaceId: workspaceId ?? this.workspaceId,
    title: title ?? this.title,
    originalFileName: originalFileName ?? this.originalFileName,
    category: category ?? this.category,
    mimeType: mimeType ?? this.mimeType,
    encryptedFilePath: encryptedFilePath ?? this.encryptedFilePath,
    fileSizeBytes: fileSizeBytes ?? this.fileSizeBytes,
    sha256Digest: sha256Digest ?? this.sha256Digest,
    linkedEntryId: linkedEntryId.present
        ? linkedEntryId.value
        : this.linkedEntryId,
    expiryDateMillis: expiryDateMillis.present
        ? expiryDateMillis.value
        : this.expiryDateMillis,
    notes: notes ?? this.notes,
    ownerMemberId: ownerMemberId ?? this.ownerMemberId,
    visibility: visibility ?? this.visibility,
    sharedWithCsv: sharedWithCsv ?? this.sharedWithCsv,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  VaultDocument copyWithCompanion(VaultDocumentsCompanion data) {
    return VaultDocument(
      id: data.id.present ? data.id.value : this.id,
      workspaceId: data.workspaceId.present
          ? data.workspaceId.value
          : this.workspaceId,
      title: data.title.present ? data.title.value : this.title,
      originalFileName: data.originalFileName.present
          ? data.originalFileName.value
          : this.originalFileName,
      category: data.category.present ? data.category.value : this.category,
      mimeType: data.mimeType.present ? data.mimeType.value : this.mimeType,
      encryptedFilePath: data.encryptedFilePath.present
          ? data.encryptedFilePath.value
          : this.encryptedFilePath,
      fileSizeBytes: data.fileSizeBytes.present
          ? data.fileSizeBytes.value
          : this.fileSizeBytes,
      sha256Digest: data.sha256Digest.present
          ? data.sha256Digest.value
          : this.sha256Digest,
      linkedEntryId: data.linkedEntryId.present
          ? data.linkedEntryId.value
          : this.linkedEntryId,
      expiryDateMillis: data.expiryDateMillis.present
          ? data.expiryDateMillis.value
          : this.expiryDateMillis,
      notes: data.notes.present ? data.notes.value : this.notes,
      ownerMemberId: data.ownerMemberId.present
          ? data.ownerMemberId.value
          : this.ownerMemberId,
      visibility: data.visibility.present
          ? data.visibility.value
          : this.visibility,
      sharedWithCsv: data.sharedWithCsv.present
          ? data.sharedWithCsv.value
          : this.sharedWithCsv,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('VaultDocument(')
          ..write('id: $id, ')
          ..write('workspaceId: $workspaceId, ')
          ..write('title: $title, ')
          ..write('originalFileName: $originalFileName, ')
          ..write('category: $category, ')
          ..write('mimeType: $mimeType, ')
          ..write('encryptedFilePath: $encryptedFilePath, ')
          ..write('fileSizeBytes: $fileSizeBytes, ')
          ..write('sha256Digest: $sha256Digest, ')
          ..write('linkedEntryId: $linkedEntryId, ')
          ..write('expiryDateMillis: $expiryDateMillis, ')
          ..write('notes: $notes, ')
          ..write('ownerMemberId: $ownerMemberId, ')
          ..write('visibility: $visibility, ')
          ..write('sharedWithCsv: $sharedWithCsv, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    workspaceId,
    title,
    originalFileName,
    category,
    mimeType,
    encryptedFilePath,
    fileSizeBytes,
    sha256Digest,
    linkedEntryId,
    expiryDateMillis,
    notes,
    ownerMemberId,
    visibility,
    sharedWithCsv,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is VaultDocument &&
          other.id == this.id &&
          other.workspaceId == this.workspaceId &&
          other.title == this.title &&
          other.originalFileName == this.originalFileName &&
          other.category == this.category &&
          other.mimeType == this.mimeType &&
          other.encryptedFilePath == this.encryptedFilePath &&
          other.fileSizeBytes == this.fileSizeBytes &&
          other.sha256Digest == this.sha256Digest &&
          other.linkedEntryId == this.linkedEntryId &&
          other.expiryDateMillis == this.expiryDateMillis &&
          other.notes == this.notes &&
          other.ownerMemberId == this.ownerMemberId &&
          other.visibility == this.visibility &&
          other.sharedWithCsv == this.sharedWithCsv &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class VaultDocumentsCompanion extends UpdateCompanion<VaultDocument> {
  final Value<String> id;
  final Value<String> workspaceId;
  final Value<String> title;
  final Value<String> originalFileName;
  final Value<String> category;
  final Value<String> mimeType;
  final Value<String> encryptedFilePath;
  final Value<int> fileSizeBytes;
  final Value<String> sha256Digest;
  final Value<String?> linkedEntryId;
  final Value<int?> expiryDateMillis;
  final Value<String> notes;
  final Value<String> ownerMemberId;
  final Value<String> visibility;
  final Value<String> sharedWithCsv;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const VaultDocumentsCompanion({
    this.id = const Value.absent(),
    this.workspaceId = const Value.absent(),
    this.title = const Value.absent(),
    this.originalFileName = const Value.absent(),
    this.category = const Value.absent(),
    this.mimeType = const Value.absent(),
    this.encryptedFilePath = const Value.absent(),
    this.fileSizeBytes = const Value.absent(),
    this.sha256Digest = const Value.absent(),
    this.linkedEntryId = const Value.absent(),
    this.expiryDateMillis = const Value.absent(),
    this.notes = const Value.absent(),
    this.ownerMemberId = const Value.absent(),
    this.visibility = const Value.absent(),
    this.sharedWithCsv = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  VaultDocumentsCompanion.insert({
    required String id,
    required String workspaceId,
    required String title,
    required String originalFileName,
    required String category,
    required String mimeType,
    required String encryptedFilePath,
    required int fileSizeBytes,
    required String sha256Digest,
    this.linkedEntryId = const Value.absent(),
    this.expiryDateMillis = const Value.absent(),
    this.notes = const Value.absent(),
    this.ownerMemberId = const Value.absent(),
    this.visibility = const Value.absent(),
    this.sharedWithCsv = const Value.absent(),
    required int createdAt,
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       workspaceId = Value(workspaceId),
       title = Value(title),
       originalFileName = Value(originalFileName),
       category = Value(category),
       mimeType = Value(mimeType),
       encryptedFilePath = Value(encryptedFilePath),
       fileSizeBytes = Value(fileSizeBytes),
       sha256Digest = Value(sha256Digest),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<VaultDocument> custom({
    Expression<String>? id,
    Expression<String>? workspaceId,
    Expression<String>? title,
    Expression<String>? originalFileName,
    Expression<String>? category,
    Expression<String>? mimeType,
    Expression<String>? encryptedFilePath,
    Expression<int>? fileSizeBytes,
    Expression<String>? sha256Digest,
    Expression<String>? linkedEntryId,
    Expression<int>? expiryDateMillis,
    Expression<String>? notes,
    Expression<String>? ownerMemberId,
    Expression<String>? visibility,
    Expression<String>? sharedWithCsv,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (workspaceId != null) 'workspace_id': workspaceId,
      if (title != null) 'title': title,
      if (originalFileName != null) 'original_file_name': originalFileName,
      if (category != null) 'category': category,
      if (mimeType != null) 'mime_type': mimeType,
      if (encryptedFilePath != null) 'encrypted_file_path': encryptedFilePath,
      if (fileSizeBytes != null) 'file_size_bytes': fileSizeBytes,
      if (sha256Digest != null) 'sha256_digest': sha256Digest,
      if (linkedEntryId != null) 'linked_entry_id': linkedEntryId,
      if (expiryDateMillis != null) 'expiry_date_millis': expiryDateMillis,
      if (notes != null) 'notes': notes,
      if (ownerMemberId != null) 'owner_member_id': ownerMemberId,
      if (visibility != null) 'visibility': visibility,
      if (sharedWithCsv != null) 'shared_with_csv': sharedWithCsv,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  VaultDocumentsCompanion copyWith({
    Value<String>? id,
    Value<String>? workspaceId,
    Value<String>? title,
    Value<String>? originalFileName,
    Value<String>? category,
    Value<String>? mimeType,
    Value<String>? encryptedFilePath,
    Value<int>? fileSizeBytes,
    Value<String>? sha256Digest,
    Value<String?>? linkedEntryId,
    Value<int?>? expiryDateMillis,
    Value<String>? notes,
    Value<String>? ownerMemberId,
    Value<String>? visibility,
    Value<String>? sharedWithCsv,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return VaultDocumentsCompanion(
      id: id ?? this.id,
      workspaceId: workspaceId ?? this.workspaceId,
      title: title ?? this.title,
      originalFileName: originalFileName ?? this.originalFileName,
      category: category ?? this.category,
      mimeType: mimeType ?? this.mimeType,
      encryptedFilePath: encryptedFilePath ?? this.encryptedFilePath,
      fileSizeBytes: fileSizeBytes ?? this.fileSizeBytes,
      sha256Digest: sha256Digest ?? this.sha256Digest,
      linkedEntryId: linkedEntryId ?? this.linkedEntryId,
      expiryDateMillis: expiryDateMillis ?? this.expiryDateMillis,
      notes: notes ?? this.notes,
      ownerMemberId: ownerMemberId ?? this.ownerMemberId,
      visibility: visibility ?? this.visibility,
      sharedWithCsv: sharedWithCsv ?? this.sharedWithCsv,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (workspaceId.present) {
      map['workspace_id'] = Variable<String>(workspaceId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (originalFileName.present) {
      map['original_file_name'] = Variable<String>(originalFileName.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (mimeType.present) {
      map['mime_type'] = Variable<String>(mimeType.value);
    }
    if (encryptedFilePath.present) {
      map['encrypted_file_path'] = Variable<String>(encryptedFilePath.value);
    }
    if (fileSizeBytes.present) {
      map['file_size_bytes'] = Variable<int>(fileSizeBytes.value);
    }
    if (sha256Digest.present) {
      map['sha256_digest'] = Variable<String>(sha256Digest.value);
    }
    if (linkedEntryId.present) {
      map['linked_entry_id'] = Variable<String>(linkedEntryId.value);
    }
    if (expiryDateMillis.present) {
      map['expiry_date_millis'] = Variable<int>(expiryDateMillis.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (ownerMemberId.present) {
      map['owner_member_id'] = Variable<String>(ownerMemberId.value);
    }
    if (visibility.present) {
      map['visibility'] = Variable<String>(visibility.value);
    }
    if (sharedWithCsv.present) {
      map['shared_with_csv'] = Variable<String>(sharedWithCsv.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('VaultDocumentsCompanion(')
          ..write('id: $id, ')
          ..write('workspaceId: $workspaceId, ')
          ..write('title: $title, ')
          ..write('originalFileName: $originalFileName, ')
          ..write('category: $category, ')
          ..write('mimeType: $mimeType, ')
          ..write('encryptedFilePath: $encryptedFilePath, ')
          ..write('fileSizeBytes: $fileSizeBytes, ')
          ..write('sha256Digest: $sha256Digest, ')
          ..write('linkedEntryId: $linkedEntryId, ')
          ..write('expiryDateMillis: $expiryDateMillis, ')
          ..write('notes: $notes, ')
          ..write('ownerMemberId: $ownerMemberId, ')
          ..write('visibility: $visibility, ')
          ..write('sharedWithCsv: $sharedWithCsv, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ReceiptBreakdownsTable extends ReceiptBreakdowns
    with TableInfo<$ReceiptBreakdownsTable, ReceiptBreakdown> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReceiptBreakdownsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _entryIdMeta = const VerificationMeta(
    'entryId',
  );
  @override
  late final GeneratedColumn<String> entryId = GeneratedColumn<String>(
    'entry_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES journal_entries (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _billTypeMeta = const VerificationMeta(
    'billType',
  );
  @override
  late final GeneratedColumn<String> billType = GeneratedColumn<String>(
    'bill_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _invoiceNumberMeta = const VerificationMeta(
    'invoiceNumber',
  );
  @override
  late final GeneratedColumn<String> invoiceNumber = GeneratedColumn<String>(
    'invoice_number',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _subtotalPaiseMeta = const VerificationMeta(
    'subtotalPaise',
  );
  @override
  late final GeneratedColumn<int> subtotalPaise = GeneratedColumn<int>(
    'subtotal_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _taxPaiseMeta = const VerificationMeta(
    'taxPaise',
  );
  @override
  late final GeneratedColumn<int> taxPaise = GeneratedColumn<int>(
    'tax_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _chargesPaiseMeta = const VerificationMeta(
    'chargesPaise',
  );
  @override
  late final GeneratedColumn<int> chargesPaise = GeneratedColumn<int>(
    'charges_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _discountPaiseMeta = const VerificationMeta(
    'discountPaise',
  );
  @override
  late final GeneratedColumn<int> discountPaise = GeneratedColumn<int>(
    'discount_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _roundOffPaiseMeta = const VerificationMeta(
    'roundOffPaise',
  );
  @override
  late final GeneratedColumn<int> roundOffPaise = GeneratedColumn<int>(
    'round_off_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _grandTotalPaiseMeta = const VerificationMeta(
    'grandTotalPaise',
  );
  @override
  late final GeneratedColumn<int> grandTotalPaise = GeneratedColumn<int>(
    'grand_total_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _componentsJsonMeta = const VerificationMeta(
    'componentsJson',
  );
  @override
  late final GeneratedColumn<String> componentsJson = GeneratedColumn<String>(
    'components_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _metaJsonMeta = const VerificationMeta(
    'metaJson',
  );
  @override
  late final GeneratedColumn<String> metaJson = GeneratedColumn<String>(
    'meta_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('{}'),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    entryId,
    billType,
    invoiceNumber,
    subtotalPaise,
    taxPaise,
    chargesPaise,
    discountPaise,
    roundOffPaise,
    grandTotalPaise,
    componentsJson,
    metaJson,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'receipt_breakdowns';
  @override
  VerificationContext validateIntegrity(
    Insertable<ReceiptBreakdown> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('entry_id')) {
      context.handle(
        _entryIdMeta,
        entryId.isAcceptableOrUnknown(data['entry_id']!, _entryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_entryIdMeta);
    }
    if (data.containsKey('bill_type')) {
      context.handle(
        _billTypeMeta,
        billType.isAcceptableOrUnknown(data['bill_type']!, _billTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_billTypeMeta);
    }
    if (data.containsKey('invoice_number')) {
      context.handle(
        _invoiceNumberMeta,
        invoiceNumber.isAcceptableOrUnknown(
          data['invoice_number']!,
          _invoiceNumberMeta,
        ),
      );
    }
    if (data.containsKey('subtotal_paise')) {
      context.handle(
        _subtotalPaiseMeta,
        subtotalPaise.isAcceptableOrUnknown(
          data['subtotal_paise']!,
          _subtotalPaiseMeta,
        ),
      );
    }
    if (data.containsKey('tax_paise')) {
      context.handle(
        _taxPaiseMeta,
        taxPaise.isAcceptableOrUnknown(data['tax_paise']!, _taxPaiseMeta),
      );
    }
    if (data.containsKey('charges_paise')) {
      context.handle(
        _chargesPaiseMeta,
        chargesPaise.isAcceptableOrUnknown(
          data['charges_paise']!,
          _chargesPaiseMeta,
        ),
      );
    }
    if (data.containsKey('discount_paise')) {
      context.handle(
        _discountPaiseMeta,
        discountPaise.isAcceptableOrUnknown(
          data['discount_paise']!,
          _discountPaiseMeta,
        ),
      );
    }
    if (data.containsKey('round_off_paise')) {
      context.handle(
        _roundOffPaiseMeta,
        roundOffPaise.isAcceptableOrUnknown(
          data['round_off_paise']!,
          _roundOffPaiseMeta,
        ),
      );
    }
    if (data.containsKey('grand_total_paise')) {
      context.handle(
        _grandTotalPaiseMeta,
        grandTotalPaise.isAcceptableOrUnknown(
          data['grand_total_paise']!,
          _grandTotalPaiseMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_grandTotalPaiseMeta);
    }
    if (data.containsKey('components_json')) {
      context.handle(
        _componentsJsonMeta,
        componentsJson.isAcceptableOrUnknown(
          data['components_json']!,
          _componentsJsonMeta,
        ),
      );
    }
    if (data.containsKey('meta_json')) {
      context.handle(
        _metaJsonMeta,
        metaJson.isAcceptableOrUnknown(data['meta_json']!, _metaJsonMeta),
      );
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
  Set<GeneratedColumn> get $primaryKey => {entryId};
  @override
  ReceiptBreakdown map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReceiptBreakdown(
      entryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entry_id'],
      )!,
      billType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bill_type'],
      )!,
      invoiceNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}invoice_number'],
      )!,
      subtotalPaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}subtotal_paise'],
      )!,
      taxPaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}tax_paise'],
      )!,
      chargesPaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}charges_paise'],
      )!,
      discountPaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}discount_paise'],
      )!,
      roundOffPaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}round_off_paise'],
      )!,
      grandTotalPaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}grand_total_paise'],
      )!,
      componentsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}components_json'],
      )!,
      metaJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}meta_json'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $ReceiptBreakdownsTable createAlias(String alias) {
    return $ReceiptBreakdownsTable(attachedDatabase, alias);
  }
}

class ReceiptBreakdown extends DataClass
    implements Insertable<ReceiptBreakdown> {
  final String entryId;
  final String billType;
  final String invoiceNumber;
  final int subtotalPaise;
  final int taxPaise;
  final int chargesPaise;
  final int discountPaise;
  final int roundOffPaise;
  final int grandTotalPaise;
  final String componentsJson;
  final String metaJson;
  final int updatedAt;
  const ReceiptBreakdown({
    required this.entryId,
    required this.billType,
    required this.invoiceNumber,
    required this.subtotalPaise,
    required this.taxPaise,
    required this.chargesPaise,
    required this.discountPaise,
    required this.roundOffPaise,
    required this.grandTotalPaise,
    required this.componentsJson,
    required this.metaJson,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['entry_id'] = Variable<String>(entryId);
    map['bill_type'] = Variable<String>(billType);
    map['invoice_number'] = Variable<String>(invoiceNumber);
    map['subtotal_paise'] = Variable<int>(subtotalPaise);
    map['tax_paise'] = Variable<int>(taxPaise);
    map['charges_paise'] = Variable<int>(chargesPaise);
    map['discount_paise'] = Variable<int>(discountPaise);
    map['round_off_paise'] = Variable<int>(roundOffPaise);
    map['grand_total_paise'] = Variable<int>(grandTotalPaise);
    map['components_json'] = Variable<String>(componentsJson);
    map['meta_json'] = Variable<String>(metaJson);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  ReceiptBreakdownsCompanion toCompanion(bool nullToAbsent) {
    return ReceiptBreakdownsCompanion(
      entryId: Value(entryId),
      billType: Value(billType),
      invoiceNumber: Value(invoiceNumber),
      subtotalPaise: Value(subtotalPaise),
      taxPaise: Value(taxPaise),
      chargesPaise: Value(chargesPaise),
      discountPaise: Value(discountPaise),
      roundOffPaise: Value(roundOffPaise),
      grandTotalPaise: Value(grandTotalPaise),
      componentsJson: Value(componentsJson),
      metaJson: Value(metaJson),
      updatedAt: Value(updatedAt),
    );
  }

  factory ReceiptBreakdown.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReceiptBreakdown(
      entryId: serializer.fromJson<String>(json['entryId']),
      billType: serializer.fromJson<String>(json['billType']),
      invoiceNumber: serializer.fromJson<String>(json['invoiceNumber']),
      subtotalPaise: serializer.fromJson<int>(json['subtotalPaise']),
      taxPaise: serializer.fromJson<int>(json['taxPaise']),
      chargesPaise: serializer.fromJson<int>(json['chargesPaise']),
      discountPaise: serializer.fromJson<int>(json['discountPaise']),
      roundOffPaise: serializer.fromJson<int>(json['roundOffPaise']),
      grandTotalPaise: serializer.fromJson<int>(json['grandTotalPaise']),
      componentsJson: serializer.fromJson<String>(json['componentsJson']),
      metaJson: serializer.fromJson<String>(json['metaJson']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'entryId': serializer.toJson<String>(entryId),
      'billType': serializer.toJson<String>(billType),
      'invoiceNumber': serializer.toJson<String>(invoiceNumber),
      'subtotalPaise': serializer.toJson<int>(subtotalPaise),
      'taxPaise': serializer.toJson<int>(taxPaise),
      'chargesPaise': serializer.toJson<int>(chargesPaise),
      'discountPaise': serializer.toJson<int>(discountPaise),
      'roundOffPaise': serializer.toJson<int>(roundOffPaise),
      'grandTotalPaise': serializer.toJson<int>(grandTotalPaise),
      'componentsJson': serializer.toJson<String>(componentsJson),
      'metaJson': serializer.toJson<String>(metaJson),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  ReceiptBreakdown copyWith({
    String? entryId,
    String? billType,
    String? invoiceNumber,
    int? subtotalPaise,
    int? taxPaise,
    int? chargesPaise,
    int? discountPaise,
    int? roundOffPaise,
    int? grandTotalPaise,
    String? componentsJson,
    String? metaJson,
    int? updatedAt,
  }) => ReceiptBreakdown(
    entryId: entryId ?? this.entryId,
    billType: billType ?? this.billType,
    invoiceNumber: invoiceNumber ?? this.invoiceNumber,
    subtotalPaise: subtotalPaise ?? this.subtotalPaise,
    taxPaise: taxPaise ?? this.taxPaise,
    chargesPaise: chargesPaise ?? this.chargesPaise,
    discountPaise: discountPaise ?? this.discountPaise,
    roundOffPaise: roundOffPaise ?? this.roundOffPaise,
    grandTotalPaise: grandTotalPaise ?? this.grandTotalPaise,
    componentsJson: componentsJson ?? this.componentsJson,
    metaJson: metaJson ?? this.metaJson,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  ReceiptBreakdown copyWithCompanion(ReceiptBreakdownsCompanion data) {
    return ReceiptBreakdown(
      entryId: data.entryId.present ? data.entryId.value : this.entryId,
      billType: data.billType.present ? data.billType.value : this.billType,
      invoiceNumber: data.invoiceNumber.present
          ? data.invoiceNumber.value
          : this.invoiceNumber,
      subtotalPaise: data.subtotalPaise.present
          ? data.subtotalPaise.value
          : this.subtotalPaise,
      taxPaise: data.taxPaise.present ? data.taxPaise.value : this.taxPaise,
      chargesPaise: data.chargesPaise.present
          ? data.chargesPaise.value
          : this.chargesPaise,
      discountPaise: data.discountPaise.present
          ? data.discountPaise.value
          : this.discountPaise,
      roundOffPaise: data.roundOffPaise.present
          ? data.roundOffPaise.value
          : this.roundOffPaise,
      grandTotalPaise: data.grandTotalPaise.present
          ? data.grandTotalPaise.value
          : this.grandTotalPaise,
      componentsJson: data.componentsJson.present
          ? data.componentsJson.value
          : this.componentsJson,
      metaJson: data.metaJson.present ? data.metaJson.value : this.metaJson,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReceiptBreakdown(')
          ..write('entryId: $entryId, ')
          ..write('billType: $billType, ')
          ..write('invoiceNumber: $invoiceNumber, ')
          ..write('subtotalPaise: $subtotalPaise, ')
          ..write('taxPaise: $taxPaise, ')
          ..write('chargesPaise: $chargesPaise, ')
          ..write('discountPaise: $discountPaise, ')
          ..write('roundOffPaise: $roundOffPaise, ')
          ..write('grandTotalPaise: $grandTotalPaise, ')
          ..write('componentsJson: $componentsJson, ')
          ..write('metaJson: $metaJson, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    entryId,
    billType,
    invoiceNumber,
    subtotalPaise,
    taxPaise,
    chargesPaise,
    discountPaise,
    roundOffPaise,
    grandTotalPaise,
    componentsJson,
    metaJson,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReceiptBreakdown &&
          other.entryId == this.entryId &&
          other.billType == this.billType &&
          other.invoiceNumber == this.invoiceNumber &&
          other.subtotalPaise == this.subtotalPaise &&
          other.taxPaise == this.taxPaise &&
          other.chargesPaise == this.chargesPaise &&
          other.discountPaise == this.discountPaise &&
          other.roundOffPaise == this.roundOffPaise &&
          other.grandTotalPaise == this.grandTotalPaise &&
          other.componentsJson == this.componentsJson &&
          other.metaJson == this.metaJson &&
          other.updatedAt == this.updatedAt);
}

class ReceiptBreakdownsCompanion extends UpdateCompanion<ReceiptBreakdown> {
  final Value<String> entryId;
  final Value<String> billType;
  final Value<String> invoiceNumber;
  final Value<int> subtotalPaise;
  final Value<int> taxPaise;
  final Value<int> chargesPaise;
  final Value<int> discountPaise;
  final Value<int> roundOffPaise;
  final Value<int> grandTotalPaise;
  final Value<String> componentsJson;
  final Value<String> metaJson;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const ReceiptBreakdownsCompanion({
    this.entryId = const Value.absent(),
    this.billType = const Value.absent(),
    this.invoiceNumber = const Value.absent(),
    this.subtotalPaise = const Value.absent(),
    this.taxPaise = const Value.absent(),
    this.chargesPaise = const Value.absent(),
    this.discountPaise = const Value.absent(),
    this.roundOffPaise = const Value.absent(),
    this.grandTotalPaise = const Value.absent(),
    this.componentsJson = const Value.absent(),
    this.metaJson = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ReceiptBreakdownsCompanion.insert({
    required String entryId,
    required String billType,
    this.invoiceNumber = const Value.absent(),
    this.subtotalPaise = const Value.absent(),
    this.taxPaise = const Value.absent(),
    this.chargesPaise = const Value.absent(),
    this.discountPaise = const Value.absent(),
    this.roundOffPaise = const Value.absent(),
    required int grandTotalPaise,
    this.componentsJson = const Value.absent(),
    this.metaJson = const Value.absent(),
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : entryId = Value(entryId),
       billType = Value(billType),
       grandTotalPaise = Value(grandTotalPaise),
       updatedAt = Value(updatedAt);
  static Insertable<ReceiptBreakdown> custom({
    Expression<String>? entryId,
    Expression<String>? billType,
    Expression<String>? invoiceNumber,
    Expression<int>? subtotalPaise,
    Expression<int>? taxPaise,
    Expression<int>? chargesPaise,
    Expression<int>? discountPaise,
    Expression<int>? roundOffPaise,
    Expression<int>? grandTotalPaise,
    Expression<String>? componentsJson,
    Expression<String>? metaJson,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (entryId != null) 'entry_id': entryId,
      if (billType != null) 'bill_type': billType,
      if (invoiceNumber != null) 'invoice_number': invoiceNumber,
      if (subtotalPaise != null) 'subtotal_paise': subtotalPaise,
      if (taxPaise != null) 'tax_paise': taxPaise,
      if (chargesPaise != null) 'charges_paise': chargesPaise,
      if (discountPaise != null) 'discount_paise': discountPaise,
      if (roundOffPaise != null) 'round_off_paise': roundOffPaise,
      if (grandTotalPaise != null) 'grand_total_paise': grandTotalPaise,
      if (componentsJson != null) 'components_json': componentsJson,
      if (metaJson != null) 'meta_json': metaJson,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ReceiptBreakdownsCompanion copyWith({
    Value<String>? entryId,
    Value<String>? billType,
    Value<String>? invoiceNumber,
    Value<int>? subtotalPaise,
    Value<int>? taxPaise,
    Value<int>? chargesPaise,
    Value<int>? discountPaise,
    Value<int>? roundOffPaise,
    Value<int>? grandTotalPaise,
    Value<String>? componentsJson,
    Value<String>? metaJson,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return ReceiptBreakdownsCompanion(
      entryId: entryId ?? this.entryId,
      billType: billType ?? this.billType,
      invoiceNumber: invoiceNumber ?? this.invoiceNumber,
      subtotalPaise: subtotalPaise ?? this.subtotalPaise,
      taxPaise: taxPaise ?? this.taxPaise,
      chargesPaise: chargesPaise ?? this.chargesPaise,
      discountPaise: discountPaise ?? this.discountPaise,
      roundOffPaise: roundOffPaise ?? this.roundOffPaise,
      grandTotalPaise: grandTotalPaise ?? this.grandTotalPaise,
      componentsJson: componentsJson ?? this.componentsJson,
      metaJson: metaJson ?? this.metaJson,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (entryId.present) {
      map['entry_id'] = Variable<String>(entryId.value);
    }
    if (billType.present) {
      map['bill_type'] = Variable<String>(billType.value);
    }
    if (invoiceNumber.present) {
      map['invoice_number'] = Variable<String>(invoiceNumber.value);
    }
    if (subtotalPaise.present) {
      map['subtotal_paise'] = Variable<int>(subtotalPaise.value);
    }
    if (taxPaise.present) {
      map['tax_paise'] = Variable<int>(taxPaise.value);
    }
    if (chargesPaise.present) {
      map['charges_paise'] = Variable<int>(chargesPaise.value);
    }
    if (discountPaise.present) {
      map['discount_paise'] = Variable<int>(discountPaise.value);
    }
    if (roundOffPaise.present) {
      map['round_off_paise'] = Variable<int>(roundOffPaise.value);
    }
    if (grandTotalPaise.present) {
      map['grand_total_paise'] = Variable<int>(grandTotalPaise.value);
    }
    if (componentsJson.present) {
      map['components_json'] = Variable<String>(componentsJson.value);
    }
    if (metaJson.present) {
      map['meta_json'] = Variable<String>(metaJson.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReceiptBreakdownsCompanion(')
          ..write('entryId: $entryId, ')
          ..write('billType: $billType, ')
          ..write('invoiceNumber: $invoiceNumber, ')
          ..write('subtotalPaise: $subtotalPaise, ')
          ..write('taxPaise: $taxPaise, ')
          ..write('chargesPaise: $chargesPaise, ')
          ..write('discountPaise: $discountPaise, ')
          ..write('roundOffPaise: $roundOffPaise, ')
          ..write('grandTotalPaise: $grandTotalPaise, ')
          ..write('componentsJson: $componentsJson, ')
          ..write('metaJson: $metaJson, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $WorkspacesTable workspaces = $WorkspacesTable(this);
  late final $FamilyMembersTable familyMembers = $FamilyMembersTable(this);
  late final $AccountsTable accounts = $AccountsTable(this);
  late final $JournalEntriesTable journalEntries = $JournalEntriesTable(this);
  late final $JournalLinesTable journalLines = $JournalLinesTable(this);
  late final $AuditLogsTable auditLogs = $AuditLogsTable(this);
  late final $BudgetsTable budgets = $BudgetsTable(this);
  late final $SavingsGoalsTable savingsGoals = $SavingsGoalsTable(this);
  late final $BillsDebtsTable billsDebts = $BillsDebtsTable(this);
  late final $InvestmentsTable investments = $InvestmentsTable(this);
  late final $MerchantLearningsTable merchantLearnings =
      $MerchantLearningsTable(this);
  late final $ImportBatchesTable importBatches = $ImportBatchesTable(this);
  late final $WorkspaceInvitationsTable workspaceInvitations =
      $WorkspaceInvitationsTable(this);
  late final $VaultDocumentsTable vaultDocuments = $VaultDocumentsTable(this);
  late final $ReceiptBreakdownsTable receiptBreakdowns =
      $ReceiptBreakdownsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    workspaces,
    familyMembers,
    accounts,
    journalEntries,
    journalLines,
    auditLogs,
    budgets,
    savingsGoals,
    billsDebts,
    investments,
    merchantLearnings,
    importBatches,
    workspaceInvitations,
    vaultDocuments,
    receiptBreakdowns,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'workspaces',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('family_members', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'workspaces',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('accounts', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'workspaces',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('journal_entries', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'journal_entries',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('journal_lines', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'workspaces',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('budgets', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'workspaces',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('savings_goals', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'workspaces',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('bills_debts', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'workspaces',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('investments', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'workspaces',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('workspace_invitations', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'workspaces',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('vault_documents', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'journal_entries',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('receipt_breakdowns', kind: UpdateKind.delete)],
    ),
  ]);
}

typedef $$WorkspacesTableCreateCompanionBuilder = WorkspacesCompanion Function({
  required String id,
  required String name,
  required String type,
  Value<String> currency,
  Value<int> fyStartMonth,
  required int createdAt,
  required int updatedAt,
  Value<String> syncState,
  Value<int> rowid,
});
typedef $$WorkspacesTableUpdateCompanionBuilder = WorkspacesCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<String> type,
  Value<String> currency,
  Value<int> fyStartMonth,
  Value<int> createdAt,
  Value<int> updatedAt,
  Value<String> syncState,
  Value<int> rowid,
});

final class $$WorkspacesTableReferences
    extends BaseReferences<_$AppDatabase, $WorkspacesTable, Workspace> {
  $$WorkspacesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$FamilyMembersTable, List<FamilyMember>>
  _familyMembersRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.familyMembers,
    aliasName: 'workspaces__id__family_members__workspace_id',
  );

  $$FamilyMembersTableProcessedTableManager get familyMembersRefs {
    final manager = $$FamilyMembersTableTableManager(
      $_db,
      $_db.familyMembers,
    ).filter((f) => f.workspaceId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_familyMembersRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$AccountsTable, List<Account>> _accountsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.accounts,
    aliasName: 'workspaces__id__accounts__workspace_id',
  );

  $$AccountsTableProcessedTableManager get accountsRefs {
    final manager = $$AccountsTableTableManager(
      $_db,
      $_db.accounts,
    ).filter((f) => f.workspaceId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_accountsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$JournalEntriesTable, List<JournalEntry>>
  _journalEntriesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.journalEntries,
    aliasName: 'workspaces__id__journal_entries__workspace_id',
  );

  $$JournalEntriesTableProcessedTableManager get journalEntriesRefs {
    final manager = $$JournalEntriesTableTableManager(
      $_db,
      $_db.journalEntries,
    ).filter((f) => f.workspaceId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_journalEntriesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$BudgetsTable, List<Budget>> _budgetsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.budgets,
    aliasName: 'workspaces__id__budgets__workspace_id',
  );

  $$BudgetsTableProcessedTableManager get budgetsRefs {
    final manager = $$BudgetsTableTableManager(
      $_db,
      $_db.budgets,
    ).filter((f) => f.workspaceId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_budgetsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$SavingsGoalsTable, List<SavingsGoal>>
  _savingsGoalsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.savingsGoals,
    aliasName: 'workspaces__id__savings_goals__workspace_id',
  );

  $$SavingsGoalsTableProcessedTableManager get savingsGoalsRefs {
    final manager = $$SavingsGoalsTableTableManager(
      $_db,
      $_db.savingsGoals,
    ).filter((f) => f.workspaceId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_savingsGoalsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$BillsDebtsTable, List<BillsDebt>>
  _billsDebtsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.billsDebts,
    aliasName: 'workspaces__id__bills_debts__workspace_id',
  );

  $$BillsDebtsTableProcessedTableManager get billsDebtsRefs {
    final manager = $$BillsDebtsTableTableManager(
      $_db,
      $_db.billsDebts,
    ).filter((f) => f.workspaceId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_billsDebtsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$InvestmentsTable, List<Investment>>
  _investmentsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.investments,
    aliasName: 'workspaces__id__investments__workspace_id',
  );

  $$InvestmentsTableProcessedTableManager get investmentsRefs {
    final manager = $$InvestmentsTableTableManager(
      $_db,
      $_db.investments,
    ).filter((f) => f.workspaceId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_investmentsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<
    $WorkspaceInvitationsTable,
    List<WorkspaceInvitation>
  >
  _workspaceInvitationsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.workspaceInvitations,
        aliasName: 'workspaces__id__workspace_invitations__workspace_id',
      );

  $$WorkspaceInvitationsTableProcessedTableManager
  get workspaceInvitationsRefs {
    final manager = $$WorkspaceInvitationsTableTableManager(
      $_db,
      $_db.workspaceInvitations,
    ).filter((f) => f.workspaceId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _workspaceInvitationsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$VaultDocumentsTable, List<VaultDocument>>
  _vaultDocumentsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.vaultDocuments,
    aliasName: 'workspaces__id__vault_documents__workspace_id',
  );

  $$VaultDocumentsTableProcessedTableManager get vaultDocumentsRefs {
    final manager = $$VaultDocumentsTableTableManager(
      $_db,
      $_db.vaultDocuments,
    ).filter((f) => f.workspaceId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_vaultDocumentsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$WorkspacesTableFilterComposer
    extends Composer<_$AppDatabase, $WorkspacesTable> {
  $$WorkspacesTableFilterComposer({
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

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get fyStartMonth => $composableBuilder(
    column: $table.fyStartMonth,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncState => $composableBuilder(
    column: $table.syncState,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> familyMembersRefs(
    Expression<bool> Function($$FamilyMembersTableFilterComposer f) f,
  ) {
    final $$FamilyMembersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.familyMembers,
      getReferencedColumn: (t) => t.workspaceId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FamilyMembersTableFilterComposer(
            $db: $db,
            $table: $db.familyMembers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> accountsRefs(
    Expression<bool> Function($$AccountsTableFilterComposer f) f,
  ) {
    final $$AccountsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.workspaceId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableFilterComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> journalEntriesRefs(
    Expression<bool> Function($$JournalEntriesTableFilterComposer f) f,
  ) {
    final $$JournalEntriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.journalEntries,
      getReferencedColumn: (t) => t.workspaceId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$JournalEntriesTableFilterComposer(
            $db: $db,
            $table: $db.journalEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> budgetsRefs(
    Expression<bool> Function($$BudgetsTableFilterComposer f) f,
  ) {
    final $$BudgetsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.budgets,
      getReferencedColumn: (t) => t.workspaceId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BudgetsTableFilterComposer(
            $db: $db,
            $table: $db.budgets,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> savingsGoalsRefs(
    Expression<bool> Function($$SavingsGoalsTableFilterComposer f) f,
  ) {
    final $$SavingsGoalsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.savingsGoals,
      getReferencedColumn: (t) => t.workspaceId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SavingsGoalsTableFilterComposer(
            $db: $db,
            $table: $db.savingsGoals,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> billsDebtsRefs(
    Expression<bool> Function($$BillsDebtsTableFilterComposer f) f,
  ) {
    final $$BillsDebtsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.billsDebts,
      getReferencedColumn: (t) => t.workspaceId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BillsDebtsTableFilterComposer(
            $db: $db,
            $table: $db.billsDebts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> investmentsRefs(
    Expression<bool> Function($$InvestmentsTableFilterComposer f) f,
  ) {
    final $$InvestmentsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.investments,
      getReferencedColumn: (t) => t.workspaceId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$InvestmentsTableFilterComposer(
            $db: $db,
            $table: $db.investments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> workspaceInvitationsRefs(
    Expression<bool> Function($$WorkspaceInvitationsTableFilterComposer f) f,
  ) {
    final $$WorkspaceInvitationsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.workspaceInvitations,
      getReferencedColumn: (t) => t.workspaceId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspaceInvitationsTableFilterComposer(
            $db: $db,
            $table: $db.workspaceInvitations,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> vaultDocumentsRefs(
    Expression<bool> Function($$VaultDocumentsTableFilterComposer f) f,
  ) {
    final $$VaultDocumentsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.vaultDocuments,
      getReferencedColumn: (t) => t.workspaceId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$VaultDocumentsTableFilterComposer(
            $db: $db,
            $table: $db.vaultDocuments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$WorkspacesTableOrderingComposer
    extends Composer<_$AppDatabase, $WorkspacesTable> {
  $$WorkspacesTableOrderingComposer({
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

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get fyStartMonth => $composableBuilder(
    column: $table.fyStartMonth,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncState => $composableBuilder(
    column: $table.syncState,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$WorkspacesTableAnnotationComposer
    extends Composer<_$AppDatabase, $WorkspacesTable> {
  $$WorkspacesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get currency =>
      $composableBuilder(column: $table.currency, builder: (column) => column);

  GeneratedColumn<int> get fyStartMonth => $composableBuilder(
    column: $table.fyStartMonth,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<String> get syncState =>
      $composableBuilder(column: $table.syncState, builder: (column) => column);

  Expression<T> familyMembersRefs<T extends Object>(
    Expression<T> Function($$FamilyMembersTableAnnotationComposer a) f,
  ) {
    final $$FamilyMembersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.familyMembers,
      getReferencedColumn: (t) => t.workspaceId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FamilyMembersTableAnnotationComposer(
            $db: $db,
            $table: $db.familyMembers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> accountsRefs<T extends Object>(
    Expression<T> Function($$AccountsTableAnnotationComposer a) f,
  ) {
    final $$AccountsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.workspaceId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableAnnotationComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> journalEntriesRefs<T extends Object>(
    Expression<T> Function($$JournalEntriesTableAnnotationComposer a) f,
  ) {
    final $$JournalEntriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.journalEntries,
      getReferencedColumn: (t) => t.workspaceId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$JournalEntriesTableAnnotationComposer(
            $db: $db,
            $table: $db.journalEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> budgetsRefs<T extends Object>(
    Expression<T> Function($$BudgetsTableAnnotationComposer a) f,
  ) {
    final $$BudgetsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.budgets,
      getReferencedColumn: (t) => t.workspaceId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BudgetsTableAnnotationComposer(
            $db: $db,
            $table: $db.budgets,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> savingsGoalsRefs<T extends Object>(
    Expression<T> Function($$SavingsGoalsTableAnnotationComposer a) f,
  ) {
    final $$SavingsGoalsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.savingsGoals,
      getReferencedColumn: (t) => t.workspaceId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SavingsGoalsTableAnnotationComposer(
            $db: $db,
            $table: $db.savingsGoals,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> billsDebtsRefs<T extends Object>(
    Expression<T> Function($$BillsDebtsTableAnnotationComposer a) f,
  ) {
    final $$BillsDebtsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.billsDebts,
      getReferencedColumn: (t) => t.workspaceId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BillsDebtsTableAnnotationComposer(
            $db: $db,
            $table: $db.billsDebts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> investmentsRefs<T extends Object>(
    Expression<T> Function($$InvestmentsTableAnnotationComposer a) f,
  ) {
    final $$InvestmentsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.investments,
      getReferencedColumn: (t) => t.workspaceId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$InvestmentsTableAnnotationComposer(
            $db: $db,
            $table: $db.investments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> workspaceInvitationsRefs<T extends Object>(
    Expression<T> Function($$WorkspaceInvitationsTableAnnotationComposer a) f,
  ) {
    final $$WorkspaceInvitationsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.workspaceInvitations,
          getReferencedColumn: (t) => t.workspaceId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$WorkspaceInvitationsTableAnnotationComposer(
                $db: $db,
                $table: $db.workspaceInvitations,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<T> vaultDocumentsRefs<T extends Object>(
    Expression<T> Function($$VaultDocumentsTableAnnotationComposer a) f,
  ) {
    final $$VaultDocumentsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.vaultDocuments,
      getReferencedColumn: (t) => t.workspaceId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$VaultDocumentsTableAnnotationComposer(
            $db: $db,
            $table: $db.vaultDocuments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$WorkspacesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $WorkspacesTable,
          Workspace,
          $$WorkspacesTableFilterComposer,
          $$WorkspacesTableOrderingComposer,
          $$WorkspacesTableAnnotationComposer,
          $$WorkspacesTableCreateCompanionBuilder,
          $$WorkspacesTableUpdateCompanionBuilder,
          (Workspace, $$WorkspacesTableReferences),
          Workspace,
          PrefetchHooks Function({
            bool familyMembersRefs,
            bool accountsRefs,
            bool journalEntriesRefs,
            bool budgetsRefs,
            bool savingsGoalsRefs,
            bool billsDebtsRefs,
            bool investmentsRefs,
            bool workspaceInvitationsRefs,
            bool vaultDocumentsRefs,
          })
        > {
  $$WorkspacesTableTableManager(_$AppDatabase db, $WorkspacesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$WorkspacesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$WorkspacesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$WorkspacesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<String> currency = const Value.absent(),
                Value<int> fyStartMonth = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<String> syncState = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WorkspacesCompanion(
                id: id,
                name: name,
                type: type,
                currency: currency,
                fyStartMonth: fyStartMonth,
                createdAt: createdAt,
                updatedAt: updatedAt,
                syncState: syncState,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required String type,
                Value<String> currency = const Value.absent(),
                Value<int> fyStartMonth = const Value.absent(),
                required int createdAt,
                required int updatedAt,
                Value<String> syncState = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WorkspacesCompanion.insert(
                id: id,
                name: name,
                type: type,
                currency: currency,
                fyStartMonth: fyStartMonth,
                createdAt: createdAt,
                updatedAt: updatedAt,
                syncState: syncState,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$WorkspacesTable, Workspace>(table),
                  $$WorkspacesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                familyMembersRefs = false,
                accountsRefs = false,
                journalEntriesRefs = false,
                budgetsRefs = false,
                savingsGoalsRefs = false,
                billsDebtsRefs = false,
                investmentsRefs = false,
                workspaceInvitationsRefs = false,
                vaultDocumentsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (familyMembersRefs) db.familyMembers,
                    if (accountsRefs) db.accounts,
                    if (journalEntriesRefs) db.journalEntries,
                    if (budgetsRefs) db.budgets,
                    if (savingsGoalsRefs) db.savingsGoals,
                    if (billsDebtsRefs) db.billsDebts,
                    if (investmentsRefs) db.investments,
                    if (workspaceInvitationsRefs) db.workspaceInvitations,
                    if (vaultDocumentsRefs) db.vaultDocuments,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (familyMembersRefs)
                        await $_getPrefetchedDataByColumns<
                          Workspace,
                          $WorkspacesTable,
                          FamilyMember,
                          $FamilyMembersTable
                        >(
                          currentTable: table,
                          referencedTable: $$WorkspacesTableReferences
                              ._familyMembersRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$WorkspacesTableReferences(
                                db,
                                table,
                                p0,
                              ).familyMembersRefs,
                          currentColumn: 'id',
                          referencedColumn: 'workspace_id',
                          typedResults: items,
                        ),
                      if (accountsRefs)
                        await $_getPrefetchedDataByColumns<
                          Workspace,
                          $WorkspacesTable,
                          Account,
                          $AccountsTable
                        >(
                          currentTable: table,
                          referencedTable: $$WorkspacesTableReferences
                              ._accountsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$WorkspacesTableReferences(
                                db,
                                table,
                                p0,
                              ).accountsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'workspace_id',
                          typedResults: items,
                        ),
                      if (journalEntriesRefs)
                        await $_getPrefetchedDataByColumns<
                          Workspace,
                          $WorkspacesTable,
                          JournalEntry,
                          $JournalEntriesTable
                        >(
                          currentTable: table,
                          referencedTable: $$WorkspacesTableReferences
                              ._journalEntriesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$WorkspacesTableReferences(
                                db,
                                table,
                                p0,
                              ).journalEntriesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'workspace_id',
                          typedResults: items,
                        ),
                      if (budgetsRefs)
                        await $_getPrefetchedDataByColumns<
                          Workspace,
                          $WorkspacesTable,
                          Budget,
                          $BudgetsTable
                        >(
                          currentTable: table,
                          referencedTable: $$WorkspacesTableReferences
                              ._budgetsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$WorkspacesTableReferences(
                                db,
                                table,
                                p0,
                              ).budgetsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'workspace_id',
                          typedResults: items,
                        ),
                      if (savingsGoalsRefs)
                        await $_getPrefetchedDataByColumns<
                          Workspace,
                          $WorkspacesTable,
                          SavingsGoal,
                          $SavingsGoalsTable
                        >(
                          currentTable: table,
                          referencedTable: $$WorkspacesTableReferences
                              ._savingsGoalsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$WorkspacesTableReferences(
                                db,
                                table,
                                p0,
                              ).savingsGoalsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'workspace_id',
                          typedResults: items,
                        ),
                      if (billsDebtsRefs)
                        await $_getPrefetchedDataByColumns<
                          Workspace,
                          $WorkspacesTable,
                          BillsDebt,
                          $BillsDebtsTable
                        >(
                          currentTable: table,
                          referencedTable: $$WorkspacesTableReferences
                              ._billsDebtsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$WorkspacesTableReferences(
                                db,
                                table,
                                p0,
                              ).billsDebtsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'workspace_id',
                          typedResults: items,
                        ),
                      if (investmentsRefs)
                        await $_getPrefetchedDataByColumns<
                          Workspace,
                          $WorkspacesTable,
                          Investment,
                          $InvestmentsTable
                        >(
                          currentTable: table,
                          referencedTable: $$WorkspacesTableReferences
                              ._investmentsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$WorkspacesTableReferences(
                                db,
                                table,
                                p0,
                              ).investmentsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'workspace_id',
                          typedResults: items,
                        ),
                      if (workspaceInvitationsRefs)
                        await $_getPrefetchedDataByColumns<
                          Workspace,
                          $WorkspacesTable,
                          WorkspaceInvitation,
                          $WorkspaceInvitationsTable
                        >(
                          currentTable: table,
                          referencedTable: $$WorkspacesTableReferences
                              ._workspaceInvitationsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$WorkspacesTableReferences(
                                db,
                                table,
                                p0,
                              ).workspaceInvitationsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'workspace_id',
                          typedResults: items,
                        ),
                      if (vaultDocumentsRefs)
                        await $_getPrefetchedDataByColumns<
                          Workspace,
                          $WorkspacesTable,
                          VaultDocument,
                          $VaultDocumentsTable
                        >(
                          currentTable: table,
                          referencedTable: $$WorkspacesTableReferences
                              ._vaultDocumentsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$WorkspacesTableReferences(
                                db,
                                table,
                                p0,
                              ).vaultDocumentsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'workspace_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$WorkspacesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $WorkspacesTable,
      Workspace,
      $$WorkspacesTableFilterComposer,
      $$WorkspacesTableOrderingComposer,
      $$WorkspacesTableAnnotationComposer,
      $$WorkspacesTableCreateCompanionBuilder,
      $$WorkspacesTableUpdateCompanionBuilder,
      (Workspace, $$WorkspacesTableReferences),
      Workspace,
      PrefetchHooks Function({
        bool familyMembersRefs,
        bool accountsRefs,
        bool journalEntriesRefs,
        bool budgetsRefs,
        bool savingsGoalsRefs,
        bool billsDebtsRefs,
        bool investmentsRefs,
        bool workspaceInvitationsRefs,
        bool vaultDocumentsRefs,
      })
    >;
typedef $$FamilyMembersTableCreateCompanionBuilder =
    FamilyMembersCompanion Function({
      required String id,
      required String workspaceId,
      required String name,
      required String role,
      Value<String> authUserId,
      Value<String> relationship,
      Value<String> colorHex,
      Value<int> monthlyAllowancePaise,
      Value<bool> isActive,
      required int updatedAt,
      Value<String> syncState,
      Value<int> rowid,
    });
typedef $$FamilyMembersTableUpdateCompanionBuilder =
    FamilyMembersCompanion Function({
      Value<String> id,
      Value<String> workspaceId,
      Value<String> name,
      Value<String> role,
      Value<String> authUserId,
      Value<String> relationship,
      Value<String> colorHex,
      Value<int> monthlyAllowancePaise,
      Value<bool> isActive,
      Value<int> updatedAt,
      Value<String> syncState,
      Value<int> rowid,
    });

final class $$FamilyMembersTableReferences
    extends BaseReferences<_$AppDatabase, $FamilyMembersTable, FamilyMember> {
  $$FamilyMembersTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $WorkspacesTable _workspaceIdTable(_$AppDatabase db) =>
      db.workspaces.createAlias('family_members__workspace_id__workspaces__id');

  $$WorkspacesTableProcessedTableManager get workspaceId {
    final $_column = $_itemColumn<String>('workspace_id')!;

    final manager = $$WorkspacesTableTableManager(
      $_db,
      $_db.workspaces,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_workspaceIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$FamilyMembersTableFilterComposer
    extends Composer<_$AppDatabase, $FamilyMembersTable> {
  $$FamilyMembersTableFilterComposer({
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

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get role => $composableBuilder(
    column: $table.role,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get authUserId => $composableBuilder(
    column: $table.authUserId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get relationship => $composableBuilder(
    column: $table.relationship,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get colorHex => $composableBuilder(
    column: $table.colorHex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get monthlyAllowancePaise => $composableBuilder(
    column: $table.monthlyAllowancePaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncState => $composableBuilder(
    column: $table.syncState,
    builder: (column) => ColumnFilters(column),
  );

  $$WorkspacesTableFilterComposer get workspaceId {
    final $$WorkspacesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspaces,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableFilterComposer(
            $db: $db,
            $table: $db.workspaces,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FamilyMembersTableOrderingComposer
    extends Composer<_$AppDatabase, $FamilyMembersTable> {
  $$FamilyMembersTableOrderingComposer({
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

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get role => $composableBuilder(
    column: $table.role,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get authUserId => $composableBuilder(
    column: $table.authUserId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get relationship => $composableBuilder(
    column: $table.relationship,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get colorHex => $composableBuilder(
    column: $table.colorHex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get monthlyAllowancePaise => $composableBuilder(
    column: $table.monthlyAllowancePaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncState => $composableBuilder(
    column: $table.syncState,
    builder: (column) => ColumnOrderings(column),
  );

  $$WorkspacesTableOrderingComposer get workspaceId {
    final $$WorkspacesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspaces,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableOrderingComposer(
            $db: $db,
            $table: $db.workspaces,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FamilyMembersTableAnnotationComposer
    extends Composer<_$AppDatabase, $FamilyMembersTable> {
  $$FamilyMembersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get role =>
      $composableBuilder(column: $table.role, builder: (column) => column);

  GeneratedColumn<String> get authUserId => $composableBuilder(
    column: $table.authUserId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get relationship => $composableBuilder(
    column: $table.relationship,
    builder: (column) => column,
  );

  GeneratedColumn<String> get colorHex =>
      $composableBuilder(column: $table.colorHex, builder: (column) => column);

  GeneratedColumn<int> get monthlyAllowancePaise => $composableBuilder(
    column: $table.monthlyAllowancePaise,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<String> get syncState =>
      $composableBuilder(column: $table.syncState, builder: (column) => column);

  $$WorkspacesTableAnnotationComposer get workspaceId {
    final $$WorkspacesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspaces,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableAnnotationComposer(
            $db: $db,
            $table: $db.workspaces,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FamilyMembersTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $FamilyMembersTable,
          FamilyMember,
          $$FamilyMembersTableFilterComposer,
          $$FamilyMembersTableOrderingComposer,
          $$FamilyMembersTableAnnotationComposer,
          $$FamilyMembersTableCreateCompanionBuilder,
          $$FamilyMembersTableUpdateCompanionBuilder,
          (FamilyMember, $$FamilyMembersTableReferences),
          FamilyMember,
          PrefetchHooks Function({bool workspaceId})
        > {
  $$FamilyMembersTableTableManager(_$AppDatabase db, $FamilyMembersTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FamilyMembersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FamilyMembersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FamilyMembersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> workspaceId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> role = const Value.absent(),
                Value<String> authUserId = const Value.absent(),
                Value<String> relationship = const Value.absent(),
                Value<String> colorHex = const Value.absent(),
                Value<int> monthlyAllowancePaise = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<String> syncState = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FamilyMembersCompanion(
                id: id,
                workspaceId: workspaceId,
                name: name,
                role: role,
                authUserId: authUserId,
                relationship: relationship,
                colorHex: colorHex,
                monthlyAllowancePaise: monthlyAllowancePaise,
                isActive: isActive,
                updatedAt: updatedAt,
                syncState: syncState,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String workspaceId,
                required String name,
                required String role,
                Value<String> authUserId = const Value.absent(),
                Value<String> relationship = const Value.absent(),
                Value<String> colorHex = const Value.absent(),
                Value<int> monthlyAllowancePaise = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                required int updatedAt,
                Value<String> syncState = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FamilyMembersCompanion.insert(
                id: id,
                workspaceId: workspaceId,
                name: name,
                role: role,
                authUserId: authUserId,
                relationship: relationship,
                colorHex: colorHex,
                monthlyAllowancePaise: monthlyAllowancePaise,
                isActive: isActive,
                updatedAt: updatedAt,
                syncState: syncState,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$FamilyMembersTable, FamilyMember>(table),
                  $$FamilyMembersTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({workspaceId = false}) {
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
                    if (workspaceId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.workspaceId,
                        referencedTable: $$FamilyMembersTableReferences
                            ._workspaceIdTable(db),
                        referencedColumn: $$FamilyMembersTableReferences
                            ._workspaceIdTable(db)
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

typedef $$FamilyMembersTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $FamilyMembersTable,
      FamilyMember,
      $$FamilyMembersTableFilterComposer,
      $$FamilyMembersTableOrderingComposer,
      $$FamilyMembersTableAnnotationComposer,
      $$FamilyMembersTableCreateCompanionBuilder,
      $$FamilyMembersTableUpdateCompanionBuilder,
      (FamilyMember, $$FamilyMembersTableReferences),
      FamilyMember,
      PrefetchHooks Function({bool workspaceId})
    >;
typedef $$AccountsTableCreateCompanionBuilder = AccountsCompanion Function({
  required String id,
  required String workspaceId,
  required String name,
  required String type,
  Value<String> institution,
  Value<String> lastFourDigits,
  Value<int> creditLimitPaise,
  Value<bool> isDefaultCash,
  Value<bool> isActive,
  Value<String> ownerMemberId,
  Value<String> visibility,
  Value<String> sharedWithCsv,
  required int updatedAt,
  Value<String> syncState,
  Value<int> rowid,
});
typedef $$AccountsTableUpdateCompanionBuilder = AccountsCompanion Function({
  Value<String> id,
  Value<String> workspaceId,
  Value<String> name,
  Value<String> type,
  Value<String> institution,
  Value<String> lastFourDigits,
  Value<int> creditLimitPaise,
  Value<bool> isDefaultCash,
  Value<bool> isActive,
  Value<String> ownerMemberId,
  Value<String> visibility,
  Value<String> sharedWithCsv,
  Value<int> updatedAt,
  Value<String> syncState,
  Value<int> rowid,
});

final class $$AccountsTableReferences
    extends BaseReferences<_$AppDatabase, $AccountsTable, Account> {
  $$AccountsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $WorkspacesTable _workspaceIdTable(_$AppDatabase db) =>
      db.workspaces.createAlias('accounts__workspace_id__workspaces__id');

  $$WorkspacesTableProcessedTableManager get workspaceId {
    final $_column = $_itemColumn<String>('workspace_id')!;

    final manager = $$WorkspacesTableTableManager(
      $_db,
      $_db.workspaces,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_workspaceIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$JournalLinesTable, List<JournalLine>>
  _journalLinesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.journalLines,
    aliasName: 'accounts__id__journal_lines__account_id',
  );

  $$JournalLinesTableProcessedTableManager get journalLinesRefs {
    final manager = $$JournalLinesTableTableManager(
      $_db,
      $_db.journalLines,
    ).filter((f) => f.accountId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_journalLinesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$AccountsTableFilterComposer
    extends Composer<_$AppDatabase, $AccountsTable> {
  $$AccountsTableFilterComposer({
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

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get institution => $composableBuilder(
    column: $table.institution,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastFourDigits => $composableBuilder(
    column: $table.lastFourDigits,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get creditLimitPaise => $composableBuilder(
    column: $table.creditLimitPaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isDefaultCash => $composableBuilder(
    column: $table.isDefaultCash,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerMemberId => $composableBuilder(
    column: $table.ownerMemberId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get visibility => $composableBuilder(
    column: $table.visibility,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sharedWithCsv => $composableBuilder(
    column: $table.sharedWithCsv,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncState => $composableBuilder(
    column: $table.syncState,
    builder: (column) => ColumnFilters(column),
  );

  $$WorkspacesTableFilterComposer get workspaceId {
    final $$WorkspacesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspaces,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableFilterComposer(
            $db: $db,
            $table: $db.workspaces,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> journalLinesRefs(
    Expression<bool> Function($$JournalLinesTableFilterComposer f) f,
  ) {
    final $$JournalLinesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.journalLines,
      getReferencedColumn: (t) => t.accountId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$JournalLinesTableFilterComposer(
            $db: $db,
            $table: $db.journalLines,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$AccountsTableOrderingComposer
    extends Composer<_$AppDatabase, $AccountsTable> {
  $$AccountsTableOrderingComposer({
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

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get institution => $composableBuilder(
    column: $table.institution,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastFourDigits => $composableBuilder(
    column: $table.lastFourDigits,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get creditLimitPaise => $composableBuilder(
    column: $table.creditLimitPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isDefaultCash => $composableBuilder(
    column: $table.isDefaultCash,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerMemberId => $composableBuilder(
    column: $table.ownerMemberId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get visibility => $composableBuilder(
    column: $table.visibility,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sharedWithCsv => $composableBuilder(
    column: $table.sharedWithCsv,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncState => $composableBuilder(
    column: $table.syncState,
    builder: (column) => ColumnOrderings(column),
  );

  $$WorkspacesTableOrderingComposer get workspaceId {
    final $$WorkspacesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspaces,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableOrderingComposer(
            $db: $db,
            $table: $db.workspaces,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$AccountsTableAnnotationComposer
    extends Composer<_$AppDatabase, $AccountsTable> {
  $$AccountsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get institution => $composableBuilder(
    column: $table.institution,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastFourDigits => $composableBuilder(
    column: $table.lastFourDigits,
    builder: (column) => column,
  );

  GeneratedColumn<int> get creditLimitPaise => $composableBuilder(
    column: $table.creditLimitPaise,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isDefaultCash => $composableBuilder(
    column: $table.isDefaultCash,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  GeneratedColumn<String> get ownerMemberId => $composableBuilder(
    column: $table.ownerMemberId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get visibility => $composableBuilder(
    column: $table.visibility,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sharedWithCsv => $composableBuilder(
    column: $table.sharedWithCsv,
    builder: (column) => column,
  );

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<String> get syncState =>
      $composableBuilder(column: $table.syncState, builder: (column) => column);

  $$WorkspacesTableAnnotationComposer get workspaceId {
    final $$WorkspacesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspaces,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableAnnotationComposer(
            $db: $db,
            $table: $db.workspaces,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> journalLinesRefs<T extends Object>(
    Expression<T> Function($$JournalLinesTableAnnotationComposer a) f,
  ) {
    final $$JournalLinesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.journalLines,
      getReferencedColumn: (t) => t.accountId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$JournalLinesTableAnnotationComposer(
            $db: $db,
            $table: $db.journalLines,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$AccountsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AccountsTable,
          Account,
          $$AccountsTableFilterComposer,
          $$AccountsTableOrderingComposer,
          $$AccountsTableAnnotationComposer,
          $$AccountsTableCreateCompanionBuilder,
          $$AccountsTableUpdateCompanionBuilder,
          (Account, $$AccountsTableReferences),
          Account,
          PrefetchHooks Function({bool workspaceId, bool journalLinesRefs})
        > {
  $$AccountsTableTableManager(_$AppDatabase db, $AccountsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AccountsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AccountsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AccountsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> workspaceId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<String> institution = const Value.absent(),
                Value<String> lastFourDigits = const Value.absent(),
                Value<int> creditLimitPaise = const Value.absent(),
                Value<bool> isDefaultCash = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<String> ownerMemberId = const Value.absent(),
                Value<String> visibility = const Value.absent(),
                Value<String> sharedWithCsv = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<String> syncState = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AccountsCompanion(
                id: id,
                workspaceId: workspaceId,
                name: name,
                type: type,
                institution: institution,
                lastFourDigits: lastFourDigits,
                creditLimitPaise: creditLimitPaise,
                isDefaultCash: isDefaultCash,
                isActive: isActive,
                ownerMemberId: ownerMemberId,
                visibility: visibility,
                sharedWithCsv: sharedWithCsv,
                updatedAt: updatedAt,
                syncState: syncState,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String workspaceId,
                required String name,
                required String type,
                Value<String> institution = const Value.absent(),
                Value<String> lastFourDigits = const Value.absent(),
                Value<int> creditLimitPaise = const Value.absent(),
                Value<bool> isDefaultCash = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<String> ownerMemberId = const Value.absent(),
                Value<String> visibility = const Value.absent(),
                Value<String> sharedWithCsv = const Value.absent(),
                required int updatedAt,
                Value<String> syncState = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AccountsCompanion.insert(
                id: id,
                workspaceId: workspaceId,
                name: name,
                type: type,
                institution: institution,
                lastFourDigits: lastFourDigits,
                creditLimitPaise: creditLimitPaise,
                isDefaultCash: isDefaultCash,
                isActive: isActive,
                ownerMemberId: ownerMemberId,
                visibility: visibility,
                sharedWithCsv: sharedWithCsv,
                updatedAt: updatedAt,
                syncState: syncState,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AccountsTable, Account>(table),
                  $$AccountsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({workspaceId = false, journalLinesRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (journalLinesRefs) db.journalLines,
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
                        if (workspaceId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.workspaceId,
                            referencedTable: $$AccountsTableReferences
                                ._workspaceIdTable(db),
                            referencedColumn: $$AccountsTableReferences
                                ._workspaceIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (journalLinesRefs)
                        await $_getPrefetchedDataByColumns<
                          Account,
                          $AccountsTable,
                          JournalLine,
                          $JournalLinesTable
                        >(
                          currentTable: table,
                          referencedTable: $$AccountsTableReferences
                              ._journalLinesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$AccountsTableReferences(
                                db,
                                table,
                                p0,
                              ).journalLinesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'account_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$AccountsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AccountsTable,
      Account,
      $$AccountsTableFilterComposer,
      $$AccountsTableOrderingComposer,
      $$AccountsTableAnnotationComposer,
      $$AccountsTableCreateCompanionBuilder,
      $$AccountsTableUpdateCompanionBuilder,
      (Account, $$AccountsTableReferences),
      Account,
      PrefetchHooks Function({bool workspaceId, bool journalLinesRefs})
    >;
typedef $$JournalEntriesTableCreateCompanionBuilder =
    JournalEntriesCompanion Function({
      required String id,
      required String workspaceId,
      required int timestampMillis,
      required String kind,
      required String title,
      Value<String> merchant,
      Value<String> paymentMethod,
      Value<String> referenceId,
      Value<String> notes,
      Value<String> tagsCsv,
      Value<String?> memberId,
      Value<String> ownerMemberId,
      Value<String> visibility,
      Value<String> sharedWithCsv,
      Value<String> importSource,
      Value<String> reconciliationStatus,
      Value<double> confidenceScore,
      Value<String?> linkedEntryId,
      Value<String> contentFingerprint,
      Value<bool> isDeleted,
      required int updatedAt,
      Value<String> syncState,
      Value<int> rowid,
    });
typedef $$JournalEntriesTableUpdateCompanionBuilder =
    JournalEntriesCompanion Function({
      Value<String> id,
      Value<String> workspaceId,
      Value<int> timestampMillis,
      Value<String> kind,
      Value<String> title,
      Value<String> merchant,
      Value<String> paymentMethod,
      Value<String> referenceId,
      Value<String> notes,
      Value<String> tagsCsv,
      Value<String?> memberId,
      Value<String> ownerMemberId,
      Value<String> visibility,
      Value<String> sharedWithCsv,
      Value<String> importSource,
      Value<String> reconciliationStatus,
      Value<double> confidenceScore,
      Value<String?> linkedEntryId,
      Value<String> contentFingerprint,
      Value<bool> isDeleted,
      Value<int> updatedAt,
      Value<String> syncState,
      Value<int> rowid,
    });

final class $$JournalEntriesTableReferences
    extends BaseReferences<_$AppDatabase, $JournalEntriesTable, JournalEntry> {
  $$JournalEntriesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $WorkspacesTable _workspaceIdTable(_$AppDatabase db) => db.workspaces
      .createAlias('journal_entries__workspace_id__workspaces__id');

  $$WorkspacesTableProcessedTableManager get workspaceId {
    final $_column = $_itemColumn<String>('workspace_id')!;

    final manager = $$WorkspacesTableTableManager(
      $_db,
      $_db.workspaces,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_workspaceIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$JournalLinesTable, List<JournalLine>>
  _journalLinesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.journalLines,
    aliasName: 'journal_entries__id__journal_lines__entry_id',
  );

  $$JournalLinesTableProcessedTableManager get journalLinesRefs {
    final manager = $$JournalLinesTableTableManager(
      $_db,
      $_db.journalLines,
    ).filter((f) => f.entryId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_journalLinesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$ReceiptBreakdownsTable, List<ReceiptBreakdown>>
  _receiptBreakdownsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.receiptBreakdowns,
        aliasName: 'journal_entries__id__receipt_breakdowns__entry_id',
      );

  $$ReceiptBreakdownsTableProcessedTableManager get receiptBreakdownsRefs {
    final manager = $$ReceiptBreakdownsTableTableManager(
      $_db,
      $_db.receiptBreakdowns,
    ).filter((f) => f.entryId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _receiptBreakdownsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$JournalEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $JournalEntriesTable> {
  $$JournalEntriesTableFilterComposer({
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

  ColumnFilters<int> get timestampMillis => $composableBuilder(
    column: $table.timestampMillis,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get merchant => $composableBuilder(
    column: $table.merchant,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get paymentMethod => $composableBuilder(
    column: $table.paymentMethod,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get referenceId => $composableBuilder(
    column: $table.referenceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tagsCsv => $composableBuilder(
    column: $table.tagsCsv,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get memberId => $composableBuilder(
    column: $table.memberId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerMemberId => $composableBuilder(
    column: $table.ownerMemberId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get visibility => $composableBuilder(
    column: $table.visibility,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sharedWithCsv => $composableBuilder(
    column: $table.sharedWithCsv,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get importSource => $composableBuilder(
    column: $table.importSource,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reconciliationStatus => $composableBuilder(
    column: $table.reconciliationStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get confidenceScore => $composableBuilder(
    column: $table.confidenceScore,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get linkedEntryId => $composableBuilder(
    column: $table.linkedEntryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get contentFingerprint => $composableBuilder(
    column: $table.contentFingerprint,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isDeleted => $composableBuilder(
    column: $table.isDeleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncState => $composableBuilder(
    column: $table.syncState,
    builder: (column) => ColumnFilters(column),
  );

  $$WorkspacesTableFilterComposer get workspaceId {
    final $$WorkspacesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspaces,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableFilterComposer(
            $db: $db,
            $table: $db.workspaces,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> journalLinesRefs(
    Expression<bool> Function($$JournalLinesTableFilterComposer f) f,
  ) {
    final $$JournalLinesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.journalLines,
      getReferencedColumn: (t) => t.entryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$JournalLinesTableFilterComposer(
            $db: $db,
            $table: $db.journalLines,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> receiptBreakdownsRefs(
    Expression<bool> Function($$ReceiptBreakdownsTableFilterComposer f) f,
  ) {
    final $$ReceiptBreakdownsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.receiptBreakdowns,
      getReferencedColumn: (t) => t.entryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReceiptBreakdownsTableFilterComposer(
            $db: $db,
            $table: $db.receiptBreakdowns,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$JournalEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $JournalEntriesTable> {
  $$JournalEntriesTableOrderingComposer({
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

  ColumnOrderings<int> get timestampMillis => $composableBuilder(
    column: $table.timestampMillis,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get merchant => $composableBuilder(
    column: $table.merchant,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get paymentMethod => $composableBuilder(
    column: $table.paymentMethod,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get referenceId => $composableBuilder(
    column: $table.referenceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tagsCsv => $composableBuilder(
    column: $table.tagsCsv,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get memberId => $composableBuilder(
    column: $table.memberId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerMemberId => $composableBuilder(
    column: $table.ownerMemberId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get visibility => $composableBuilder(
    column: $table.visibility,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sharedWithCsv => $composableBuilder(
    column: $table.sharedWithCsv,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get importSource => $composableBuilder(
    column: $table.importSource,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reconciliationStatus => $composableBuilder(
    column: $table.reconciliationStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get confidenceScore => $composableBuilder(
    column: $table.confidenceScore,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get linkedEntryId => $composableBuilder(
    column: $table.linkedEntryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get contentFingerprint => $composableBuilder(
    column: $table.contentFingerprint,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isDeleted => $composableBuilder(
    column: $table.isDeleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncState => $composableBuilder(
    column: $table.syncState,
    builder: (column) => ColumnOrderings(column),
  );

  $$WorkspacesTableOrderingComposer get workspaceId {
    final $$WorkspacesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspaces,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableOrderingComposer(
            $db: $db,
            $table: $db.workspaces,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$JournalEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $JournalEntriesTable> {
  $$JournalEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get timestampMillis => $composableBuilder(
    column: $table.timestampMillis,
    builder: (column) => column,
  );

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get merchant =>
      $composableBuilder(column: $table.merchant, builder: (column) => column);

  GeneratedColumn<String> get paymentMethod => $composableBuilder(
    column: $table.paymentMethod,
    builder: (column) => column,
  );

  GeneratedColumn<String> get referenceId => $composableBuilder(
    column: $table.referenceId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<String> get tagsCsv =>
      $composableBuilder(column: $table.tagsCsv, builder: (column) => column);

  GeneratedColumn<String> get memberId =>
      $composableBuilder(column: $table.memberId, builder: (column) => column);

  GeneratedColumn<String> get ownerMemberId => $composableBuilder(
    column: $table.ownerMemberId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get visibility => $composableBuilder(
    column: $table.visibility,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sharedWithCsv => $composableBuilder(
    column: $table.sharedWithCsv,
    builder: (column) => column,
  );

  GeneratedColumn<String> get importSource => $composableBuilder(
    column: $table.importSource,
    builder: (column) => column,
  );

  GeneratedColumn<String> get reconciliationStatus => $composableBuilder(
    column: $table.reconciliationStatus,
    builder: (column) => column,
  );

  GeneratedColumn<double> get confidenceScore => $composableBuilder(
    column: $table.confidenceScore,
    builder: (column) => column,
  );

  GeneratedColumn<String> get linkedEntryId => $composableBuilder(
    column: $table.linkedEntryId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get contentFingerprint => $composableBuilder(
    column: $table.contentFingerprint,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isDeleted =>
      $composableBuilder(column: $table.isDeleted, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<String> get syncState =>
      $composableBuilder(column: $table.syncState, builder: (column) => column);

  $$WorkspacesTableAnnotationComposer get workspaceId {
    final $$WorkspacesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspaces,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableAnnotationComposer(
            $db: $db,
            $table: $db.workspaces,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> journalLinesRefs<T extends Object>(
    Expression<T> Function($$JournalLinesTableAnnotationComposer a) f,
  ) {
    final $$JournalLinesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.journalLines,
      getReferencedColumn: (t) => t.entryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$JournalLinesTableAnnotationComposer(
            $db: $db,
            $table: $db.journalLines,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> receiptBreakdownsRefs<T extends Object>(
    Expression<T> Function($$ReceiptBreakdownsTableAnnotationComposer a) f,
  ) {
    final $$ReceiptBreakdownsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.receiptBreakdowns,
          getReferencedColumn: (t) => t.entryId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$ReceiptBreakdownsTableAnnotationComposer(
                $db: $db,
                $table: $db.receiptBreakdowns,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$JournalEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $JournalEntriesTable,
          JournalEntry,
          $$JournalEntriesTableFilterComposer,
          $$JournalEntriesTableOrderingComposer,
          $$JournalEntriesTableAnnotationComposer,
          $$JournalEntriesTableCreateCompanionBuilder,
          $$JournalEntriesTableUpdateCompanionBuilder,
          (JournalEntry, $$JournalEntriesTableReferences),
          JournalEntry,
          PrefetchHooks Function({
            bool workspaceId,
            bool journalLinesRefs,
            bool receiptBreakdownsRefs,
          })
        > {
  $$JournalEntriesTableTableManager(
    _$AppDatabase db,
    $JournalEntriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$JournalEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$JournalEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$JournalEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> workspaceId = const Value.absent(),
                Value<int> timestampMillis = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> merchant = const Value.absent(),
                Value<String> paymentMethod = const Value.absent(),
                Value<String> referenceId = const Value.absent(),
                Value<String> notes = const Value.absent(),
                Value<String> tagsCsv = const Value.absent(),
                Value<String?> memberId = const Value.absent(),
                Value<String> ownerMemberId = const Value.absent(),
                Value<String> visibility = const Value.absent(),
                Value<String> sharedWithCsv = const Value.absent(),
                Value<String> importSource = const Value.absent(),
                Value<String> reconciliationStatus = const Value.absent(),
                Value<double> confidenceScore = const Value.absent(),
                Value<String?> linkedEntryId = const Value.absent(),
                Value<String> contentFingerprint = const Value.absent(),
                Value<bool> isDeleted = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<String> syncState = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => JournalEntriesCompanion(
                id: id,
                workspaceId: workspaceId,
                timestampMillis: timestampMillis,
                kind: kind,
                title: title,
                merchant: merchant,
                paymentMethod: paymentMethod,
                referenceId: referenceId,
                notes: notes,
                tagsCsv: tagsCsv,
                memberId: memberId,
                ownerMemberId: ownerMemberId,
                visibility: visibility,
                sharedWithCsv: sharedWithCsv,
                importSource: importSource,
                reconciliationStatus: reconciliationStatus,
                confidenceScore: confidenceScore,
                linkedEntryId: linkedEntryId,
                contentFingerprint: contentFingerprint,
                isDeleted: isDeleted,
                updatedAt: updatedAt,
                syncState: syncState,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String workspaceId,
                required int timestampMillis,
                required String kind,
                required String title,
                Value<String> merchant = const Value.absent(),
                Value<String> paymentMethod = const Value.absent(),
                Value<String> referenceId = const Value.absent(),
                Value<String> notes = const Value.absent(),
                Value<String> tagsCsv = const Value.absent(),
                Value<String?> memberId = const Value.absent(),
                Value<String> ownerMemberId = const Value.absent(),
                Value<String> visibility = const Value.absent(),
                Value<String> sharedWithCsv = const Value.absent(),
                Value<String> importSource = const Value.absent(),
                Value<String> reconciliationStatus = const Value.absent(),
                Value<double> confidenceScore = const Value.absent(),
                Value<String?> linkedEntryId = const Value.absent(),
                Value<String> contentFingerprint = const Value.absent(),
                Value<bool> isDeleted = const Value.absent(),
                required int updatedAt,
                Value<String> syncState = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => JournalEntriesCompanion.insert(
                id: id,
                workspaceId: workspaceId,
                timestampMillis: timestampMillis,
                kind: kind,
                title: title,
                merchant: merchant,
                paymentMethod: paymentMethod,
                referenceId: referenceId,
                notes: notes,
                tagsCsv: tagsCsv,
                memberId: memberId,
                ownerMemberId: ownerMemberId,
                visibility: visibility,
                sharedWithCsv: sharedWithCsv,
                importSource: importSource,
                reconciliationStatus: reconciliationStatus,
                confidenceScore: confidenceScore,
                linkedEntryId: linkedEntryId,
                contentFingerprint: contentFingerprint,
                isDeleted: isDeleted,
                updatedAt: updatedAt,
                syncState: syncState,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$JournalEntriesTable, JournalEntry>(table),
                  $$JournalEntriesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                workspaceId = false,
                journalLinesRefs = false,
                receiptBreakdownsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (journalLinesRefs) db.journalLines,
                    if (receiptBreakdownsRefs) db.receiptBreakdowns,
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
                        if (workspaceId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.workspaceId,
                            referencedTable: $$JournalEntriesTableReferences
                                ._workspaceIdTable(db),
                            referencedColumn: $$JournalEntriesTableReferences
                                ._workspaceIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (journalLinesRefs)
                        await $_getPrefetchedDataByColumns<
                          JournalEntry,
                          $JournalEntriesTable,
                          JournalLine,
                          $JournalLinesTable
                        >(
                          currentTable: table,
                          referencedTable: $$JournalEntriesTableReferences
                              ._journalLinesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$JournalEntriesTableReferences(
                                db,
                                table,
                                p0,
                              ).journalLinesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'entry_id',
                          typedResults: items,
                        ),
                      if (receiptBreakdownsRefs)
                        await $_getPrefetchedDataByColumns<
                          JournalEntry,
                          $JournalEntriesTable,
                          ReceiptBreakdown,
                          $ReceiptBreakdownsTable
                        >(
                          currentTable: table,
                          referencedTable: $$JournalEntriesTableReferences
                              ._receiptBreakdownsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$JournalEntriesTableReferences(
                                db,
                                table,
                                p0,
                              ).receiptBreakdownsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'entry_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$JournalEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $JournalEntriesTable,
      JournalEntry,
      $$JournalEntriesTableFilterComposer,
      $$JournalEntriesTableOrderingComposer,
      $$JournalEntriesTableAnnotationComposer,
      $$JournalEntriesTableCreateCompanionBuilder,
      $$JournalEntriesTableUpdateCompanionBuilder,
      (JournalEntry, $$JournalEntriesTableReferences),
      JournalEntry,
      PrefetchHooks Function({
        bool workspaceId,
        bool journalLinesRefs,
        bool receiptBreakdownsRefs,
      })
    >;
typedef $$JournalLinesTableCreateCompanionBuilder =
    JournalLinesCompanion Function({
      required String id,
      required String entryId,
      required String accountId,
      Value<int> debitPaise,
      Value<int> creditPaise,
      Value<String> category,
      Value<String> memo,
      Value<String?> memberId,
      Value<int> rowid,
    });
typedef $$JournalLinesTableUpdateCompanionBuilder =
    JournalLinesCompanion Function({
      Value<String> id,
      Value<String> entryId,
      Value<String> accountId,
      Value<int> debitPaise,
      Value<int> creditPaise,
      Value<String> category,
      Value<String> memo,
      Value<String?> memberId,
      Value<int> rowid,
    });

final class $$JournalLinesTableReferences
    extends BaseReferences<_$AppDatabase, $JournalLinesTable, JournalLine> {
  $$JournalLinesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $JournalEntriesTable _entryIdTable(_$AppDatabase db) => db
      .journalEntries
      .createAlias('journal_lines__entry_id__journal_entries__id');

  $$JournalEntriesTableProcessedTableManager get entryId {
    final $_column = $_itemColumn<String>('entry_id')!;

    final manager = $$JournalEntriesTableTableManager(
      $_db,
      $_db.journalEntries,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_entryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $AccountsTable _accountIdTable(_$AppDatabase db) =>
      db.accounts.createAlias('journal_lines__account_id__accounts__id');

  $$AccountsTableProcessedTableManager get accountId {
    final $_column = $_itemColumn<String>('account_id')!;

    final manager = $$AccountsTableTableManager(
      $_db,
      $_db.accounts,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_accountIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$JournalLinesTableFilterComposer
    extends Composer<_$AppDatabase, $JournalLinesTable> {
  $$JournalLinesTableFilterComposer({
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

  ColumnFilters<int> get debitPaise => $composableBuilder(
    column: $table.debitPaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get creditPaise => $composableBuilder(
    column: $table.creditPaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get memo => $composableBuilder(
    column: $table.memo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get memberId => $composableBuilder(
    column: $table.memberId,
    builder: (column) => ColumnFilters(column),
  );

  $$JournalEntriesTableFilterComposer get entryId {
    final $$JournalEntriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.entryId,
      referencedTable: $db.journalEntries,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$JournalEntriesTableFilterComposer(
            $db: $db,
            $table: $db.journalEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$AccountsTableFilterComposer get accountId {
    final $$AccountsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableFilterComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$JournalLinesTableOrderingComposer
    extends Composer<_$AppDatabase, $JournalLinesTable> {
  $$JournalLinesTableOrderingComposer({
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

  ColumnOrderings<int> get debitPaise => $composableBuilder(
    column: $table.debitPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get creditPaise => $composableBuilder(
    column: $table.creditPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get memo => $composableBuilder(
    column: $table.memo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get memberId => $composableBuilder(
    column: $table.memberId,
    builder: (column) => ColumnOrderings(column),
  );

  $$JournalEntriesTableOrderingComposer get entryId {
    final $$JournalEntriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.entryId,
      referencedTable: $db.journalEntries,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$JournalEntriesTableOrderingComposer(
            $db: $db,
            $table: $db.journalEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$AccountsTableOrderingComposer get accountId {
    final $$AccountsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableOrderingComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$JournalLinesTableAnnotationComposer
    extends Composer<_$AppDatabase, $JournalLinesTable> {
  $$JournalLinesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get debitPaise => $composableBuilder(
    column: $table.debitPaise,
    builder: (column) => column,
  );

  GeneratedColumn<int> get creditPaise => $composableBuilder(
    column: $table.creditPaise,
    builder: (column) => column,
  );

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<String> get memo =>
      $composableBuilder(column: $table.memo, builder: (column) => column);

  GeneratedColumn<String> get memberId =>
      $composableBuilder(column: $table.memberId, builder: (column) => column);

  $$JournalEntriesTableAnnotationComposer get entryId {
    final $$JournalEntriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.entryId,
      referencedTable: $db.journalEntries,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$JournalEntriesTableAnnotationComposer(
            $db: $db,
            $table: $db.journalEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$AccountsTableAnnotationComposer get accountId {
    final $$AccountsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableAnnotationComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$JournalLinesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $JournalLinesTable,
          JournalLine,
          $$JournalLinesTableFilterComposer,
          $$JournalLinesTableOrderingComposer,
          $$JournalLinesTableAnnotationComposer,
          $$JournalLinesTableCreateCompanionBuilder,
          $$JournalLinesTableUpdateCompanionBuilder,
          (JournalLine, $$JournalLinesTableReferences),
          JournalLine,
          PrefetchHooks Function({bool entryId, bool accountId})
        > {
  $$JournalLinesTableTableManager(_$AppDatabase db, $JournalLinesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$JournalLinesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$JournalLinesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$JournalLinesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> entryId = const Value.absent(),
                Value<String> accountId = const Value.absent(),
                Value<int> debitPaise = const Value.absent(),
                Value<int> creditPaise = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<String> memo = const Value.absent(),
                Value<String?> memberId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => JournalLinesCompanion(
                id: id,
                entryId: entryId,
                accountId: accountId,
                debitPaise: debitPaise,
                creditPaise: creditPaise,
                category: category,
                memo: memo,
                memberId: memberId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String entryId,
                required String accountId,
                Value<int> debitPaise = const Value.absent(),
                Value<int> creditPaise = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<String> memo = const Value.absent(),
                Value<String?> memberId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => JournalLinesCompanion.insert(
                id: id,
                entryId: entryId,
                accountId: accountId,
                debitPaise: debitPaise,
                creditPaise: creditPaise,
                category: category,
                memo: memo,
                memberId: memberId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$JournalLinesTable, JournalLine>(table),
                  $$JournalLinesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({entryId = false, accountId = false}) {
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
                    if (entryId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.entryId,
                        referencedTable: $$JournalLinesTableReferences
                            ._entryIdTable(db),
                        referencedColumn: $$JournalLinesTableReferences
                            ._entryIdTable(db)
                            .id,
                      ) as T;
                    }
                    if (accountId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.accountId,
                        referencedTable: $$JournalLinesTableReferences
                            ._accountIdTable(db),
                        referencedColumn: $$JournalLinesTableReferences
                            ._accountIdTable(db)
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

typedef $$JournalLinesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $JournalLinesTable,
      JournalLine,
      $$JournalLinesTableFilterComposer,
      $$JournalLinesTableOrderingComposer,
      $$JournalLinesTableAnnotationComposer,
      $$JournalLinesTableCreateCompanionBuilder,
      $$JournalLinesTableUpdateCompanionBuilder,
      (JournalLine, $$JournalLinesTableReferences),
      JournalLine,
      PrefetchHooks Function({bool entryId, bool accountId})
    >;
typedef $$AuditLogsTableCreateCompanionBuilder = AuditLogsCompanion Function({
  required String id,
  required String workspaceId,
  required String entryId,
  required String action,
  required String actorMemberId,
  required String summary,
  required int timestampMillis,
  required String previousHash,
  required String recordHash,
  Value<int> rowid,
});
typedef $$AuditLogsTableUpdateCompanionBuilder = AuditLogsCompanion Function({
  Value<String> id,
  Value<String> workspaceId,
  Value<String> entryId,
  Value<String> action,
  Value<String> actorMemberId,
  Value<String> summary,
  Value<int> timestampMillis,
  Value<String> previousHash,
  Value<String> recordHash,
  Value<int> rowid,
});

class $$AuditLogsTableFilterComposer
    extends Composer<_$AppDatabase, $AuditLogsTable> {
  $$AuditLogsTableFilterComposer({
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

  ColumnFilters<String> get workspaceId => $composableBuilder(
    column: $table.workspaceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entryId => $composableBuilder(
    column: $table.entryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get action => $composableBuilder(
    column: $table.action,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get actorMemberId => $composableBuilder(
    column: $table.actorMemberId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get summary => $composableBuilder(
    column: $table.summary,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get timestampMillis => $composableBuilder(
    column: $table.timestampMillis,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get previousHash => $composableBuilder(
    column: $table.previousHash,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get recordHash => $composableBuilder(
    column: $table.recordHash,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AuditLogsTableOrderingComposer
    extends Composer<_$AppDatabase, $AuditLogsTable> {
  $$AuditLogsTableOrderingComposer({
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

  ColumnOrderings<String> get workspaceId => $composableBuilder(
    column: $table.workspaceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entryId => $composableBuilder(
    column: $table.entryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get action => $composableBuilder(
    column: $table.action,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get actorMemberId => $composableBuilder(
    column: $table.actorMemberId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get summary => $composableBuilder(
    column: $table.summary,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get timestampMillis => $composableBuilder(
    column: $table.timestampMillis,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get previousHash => $composableBuilder(
    column: $table.previousHash,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get recordHash => $composableBuilder(
    column: $table.recordHash,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AuditLogsTableAnnotationComposer
    extends Composer<_$AppDatabase, $AuditLogsTable> {
  $$AuditLogsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get workspaceId => $composableBuilder(
    column: $table.workspaceId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get entryId =>
      $composableBuilder(column: $table.entryId, builder: (column) => column);

  GeneratedColumn<String> get action =>
      $composableBuilder(column: $table.action, builder: (column) => column);

  GeneratedColumn<String> get actorMemberId => $composableBuilder(
    column: $table.actorMemberId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get summary =>
      $composableBuilder(column: $table.summary, builder: (column) => column);

  GeneratedColumn<int> get timestampMillis => $composableBuilder(
    column: $table.timestampMillis,
    builder: (column) => column,
  );

  GeneratedColumn<String> get previousHash => $composableBuilder(
    column: $table.previousHash,
    builder: (column) => column,
  );

  GeneratedColumn<String> get recordHash => $composableBuilder(
    column: $table.recordHash,
    builder: (column) => column,
  );
}

class $$AuditLogsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AuditLogsTable,
          AuditLog,
          $$AuditLogsTableFilterComposer,
          $$AuditLogsTableOrderingComposer,
          $$AuditLogsTableAnnotationComposer,
          $$AuditLogsTableCreateCompanionBuilder,
          $$AuditLogsTableUpdateCompanionBuilder,
          (AuditLog, BaseReferences<_$AppDatabase, $AuditLogsTable, AuditLog>),
          AuditLog,
          PrefetchHooks Function()
        > {
  $$AuditLogsTableTableManager(_$AppDatabase db, $AuditLogsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AuditLogsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AuditLogsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AuditLogsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> workspaceId = const Value.absent(),
                Value<String> entryId = const Value.absent(),
                Value<String> action = const Value.absent(),
                Value<String> actorMemberId = const Value.absent(),
                Value<String> summary = const Value.absent(),
                Value<int> timestampMillis = const Value.absent(),
                Value<String> previousHash = const Value.absent(),
                Value<String> recordHash = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AuditLogsCompanion(
                id: id,
                workspaceId: workspaceId,
                entryId: entryId,
                action: action,
                actorMemberId: actorMemberId,
                summary: summary,
                timestampMillis: timestampMillis,
                previousHash: previousHash,
                recordHash: recordHash,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String workspaceId,
                required String entryId,
                required String action,
                required String actorMemberId,
                required String summary,
                required int timestampMillis,
                required String previousHash,
                required String recordHash,
                Value<int> rowid = const Value.absent(),
              }) => AuditLogsCompanion.insert(
                id: id,
                workspaceId: workspaceId,
                entryId: entryId,
                action: action,
                actorMemberId: actorMemberId,
                summary: summary,
                timestampMillis: timestampMillis,
                previousHash: previousHash,
                recordHash: recordHash,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AuditLogsTable, AuditLog>(table),
                  BaseReferences<_$AppDatabase, $AuditLogsTable, AuditLog>(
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

typedef $$AuditLogsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AuditLogsTable,
      AuditLog,
      $$AuditLogsTableFilterComposer,
      $$AuditLogsTableOrderingComposer,
      $$AuditLogsTableAnnotationComposer,
      $$AuditLogsTableCreateCompanionBuilder,
      $$AuditLogsTableUpdateCompanionBuilder,
      (AuditLog, BaseReferences<_$AppDatabase, $AuditLogsTable, AuditLog>),
      AuditLog,
      PrefetchHooks Function()
    >;
typedef $$BudgetsTableCreateCompanionBuilder = BudgetsCompanion Function({
  required String id,
  required String workspaceId,
  required String category,
  required String period,
  required int limitPaise,
  required int updatedAt,
  Value<int> rowid,
});
typedef $$BudgetsTableUpdateCompanionBuilder = BudgetsCompanion Function({
  Value<String> id,
  Value<String> workspaceId,
  Value<String> category,
  Value<String> period,
  Value<int> limitPaise,
  Value<int> updatedAt,
  Value<int> rowid,
});

final class $$BudgetsTableReferences
    extends BaseReferences<_$AppDatabase, $BudgetsTable, Budget> {
  $$BudgetsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $WorkspacesTable _workspaceIdTable(_$AppDatabase db) =>
      db.workspaces.createAlias('budgets__workspace_id__workspaces__id');

  $$WorkspacesTableProcessedTableManager get workspaceId {
    final $_column = $_itemColumn<String>('workspace_id')!;

    final manager = $$WorkspacesTableTableManager(
      $_db,
      $_db.workspaces,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_workspaceIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$BudgetsTableFilterComposer
    extends Composer<_$AppDatabase, $BudgetsTable> {
  $$BudgetsTableFilterComposer({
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

  ColumnFilters<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get period => $composableBuilder(
    column: $table.period,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get limitPaise => $composableBuilder(
    column: $table.limitPaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$WorkspacesTableFilterComposer get workspaceId {
    final $$WorkspacesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspaces,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableFilterComposer(
            $db: $db,
            $table: $db.workspaces,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$BudgetsTableOrderingComposer
    extends Composer<_$AppDatabase, $BudgetsTable> {
  $$BudgetsTableOrderingComposer({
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

  ColumnOrderings<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get period => $composableBuilder(
    column: $table.period,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get limitPaise => $composableBuilder(
    column: $table.limitPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$WorkspacesTableOrderingComposer get workspaceId {
    final $$WorkspacesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspaces,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableOrderingComposer(
            $db: $db,
            $table: $db.workspaces,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$BudgetsTableAnnotationComposer
    extends Composer<_$AppDatabase, $BudgetsTable> {
  $$BudgetsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<String> get period =>
      $composableBuilder(column: $table.period, builder: (column) => column);

  GeneratedColumn<int> get limitPaise => $composableBuilder(
    column: $table.limitPaise,
    builder: (column) => column,
  );

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$WorkspacesTableAnnotationComposer get workspaceId {
    final $$WorkspacesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspaces,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableAnnotationComposer(
            $db: $db,
            $table: $db.workspaces,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$BudgetsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BudgetsTable,
          Budget,
          $$BudgetsTableFilterComposer,
          $$BudgetsTableOrderingComposer,
          $$BudgetsTableAnnotationComposer,
          $$BudgetsTableCreateCompanionBuilder,
          $$BudgetsTableUpdateCompanionBuilder,
          (Budget, $$BudgetsTableReferences),
          Budget,
          PrefetchHooks Function({bool workspaceId})
        > {
  $$BudgetsTableTableManager(_$AppDatabase db, $BudgetsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BudgetsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BudgetsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BudgetsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> workspaceId = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<String> period = const Value.absent(),
                Value<int> limitPaise = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BudgetsCompanion(
                id: id,
                workspaceId: workspaceId,
                category: category,
                period: period,
                limitPaise: limitPaise,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String workspaceId,
                required String category,
                required String period,
                required int limitPaise,
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => BudgetsCompanion.insert(
                id: id,
                workspaceId: workspaceId,
                category: category,
                period: period,
                limitPaise: limitPaise,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$BudgetsTable, Budget>(table),
                  $$BudgetsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({workspaceId = false}) {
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
                    if (workspaceId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.workspaceId,
                        referencedTable: $$BudgetsTableReferences
                            ._workspaceIdTable(db),
                        referencedColumn: $$BudgetsTableReferences
                            ._workspaceIdTable(db)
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

typedef $$BudgetsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BudgetsTable,
      Budget,
      $$BudgetsTableFilterComposer,
      $$BudgetsTableOrderingComposer,
      $$BudgetsTableAnnotationComposer,
      $$BudgetsTableCreateCompanionBuilder,
      $$BudgetsTableUpdateCompanionBuilder,
      (Budget, $$BudgetsTableReferences),
      Budget,
      PrefetchHooks Function({bool workspaceId})
    >;
typedef $$SavingsGoalsTableCreateCompanionBuilder =
    SavingsGoalsCompanion Function({
      required String id,
      required String workspaceId,
      required String name,
      required int targetPaise,
      Value<int> savedPaise,
      required int targetDateMillis,
      required int updatedAt,
      Value<int> rowid,
    });
typedef $$SavingsGoalsTableUpdateCompanionBuilder =
    SavingsGoalsCompanion Function({
      Value<String> id,
      Value<String> workspaceId,
      Value<String> name,
      Value<int> targetPaise,
      Value<int> savedPaise,
      Value<int> targetDateMillis,
      Value<int> updatedAt,
      Value<int> rowid,
    });

final class $$SavingsGoalsTableReferences
    extends BaseReferences<_$AppDatabase, $SavingsGoalsTable, SavingsGoal> {
  $$SavingsGoalsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $WorkspacesTable _workspaceIdTable(_$AppDatabase db) =>
      db.workspaces.createAlias('savings_goals__workspace_id__workspaces__id');

  $$WorkspacesTableProcessedTableManager get workspaceId {
    final $_column = $_itemColumn<String>('workspace_id')!;

    final manager = $$WorkspacesTableTableManager(
      $_db,
      $_db.workspaces,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_workspaceIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$SavingsGoalsTableFilterComposer
    extends Composer<_$AppDatabase, $SavingsGoalsTable> {
  $$SavingsGoalsTableFilterComposer({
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

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get targetPaise => $composableBuilder(
    column: $table.targetPaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get savedPaise => $composableBuilder(
    column: $table.savedPaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get targetDateMillis => $composableBuilder(
    column: $table.targetDateMillis,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$WorkspacesTableFilterComposer get workspaceId {
    final $$WorkspacesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspaces,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableFilterComposer(
            $db: $db,
            $table: $db.workspaces,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SavingsGoalsTableOrderingComposer
    extends Composer<_$AppDatabase, $SavingsGoalsTable> {
  $$SavingsGoalsTableOrderingComposer({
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

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get targetPaise => $composableBuilder(
    column: $table.targetPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get savedPaise => $composableBuilder(
    column: $table.savedPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get targetDateMillis => $composableBuilder(
    column: $table.targetDateMillis,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$WorkspacesTableOrderingComposer get workspaceId {
    final $$WorkspacesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspaces,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableOrderingComposer(
            $db: $db,
            $table: $db.workspaces,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SavingsGoalsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SavingsGoalsTable> {
  $$SavingsGoalsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get targetPaise => $composableBuilder(
    column: $table.targetPaise,
    builder: (column) => column,
  );

  GeneratedColumn<int> get savedPaise => $composableBuilder(
    column: $table.savedPaise,
    builder: (column) => column,
  );

  GeneratedColumn<int> get targetDateMillis => $composableBuilder(
    column: $table.targetDateMillis,
    builder: (column) => column,
  );

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$WorkspacesTableAnnotationComposer get workspaceId {
    final $$WorkspacesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspaces,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableAnnotationComposer(
            $db: $db,
            $table: $db.workspaces,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SavingsGoalsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SavingsGoalsTable,
          SavingsGoal,
          $$SavingsGoalsTableFilterComposer,
          $$SavingsGoalsTableOrderingComposer,
          $$SavingsGoalsTableAnnotationComposer,
          $$SavingsGoalsTableCreateCompanionBuilder,
          $$SavingsGoalsTableUpdateCompanionBuilder,
          (SavingsGoal, $$SavingsGoalsTableReferences),
          SavingsGoal,
          PrefetchHooks Function({bool workspaceId})
        > {
  $$SavingsGoalsTableTableManager(_$AppDatabase db, $SavingsGoalsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SavingsGoalsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SavingsGoalsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SavingsGoalsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> workspaceId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<int> targetPaise = const Value.absent(),
                Value<int> savedPaise = const Value.absent(),
                Value<int> targetDateMillis = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SavingsGoalsCompanion(
                id: id,
                workspaceId: workspaceId,
                name: name,
                targetPaise: targetPaise,
                savedPaise: savedPaise,
                targetDateMillis: targetDateMillis,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String workspaceId,
                required String name,
                required int targetPaise,
                Value<int> savedPaise = const Value.absent(),
                required int targetDateMillis,
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => SavingsGoalsCompanion.insert(
                id: id,
                workspaceId: workspaceId,
                name: name,
                targetPaise: targetPaise,
                savedPaise: savedPaise,
                targetDateMillis: targetDateMillis,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SavingsGoalsTable, SavingsGoal>(table),
                  $$SavingsGoalsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({workspaceId = false}) {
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
                    if (workspaceId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.workspaceId,
                        referencedTable: $$SavingsGoalsTableReferences
                            ._workspaceIdTable(db),
                        referencedColumn: $$SavingsGoalsTableReferences
                            ._workspaceIdTable(db)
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

typedef $$SavingsGoalsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SavingsGoalsTable,
      SavingsGoal,
      $$SavingsGoalsTableFilterComposer,
      $$SavingsGoalsTableOrderingComposer,
      $$SavingsGoalsTableAnnotationComposer,
      $$SavingsGoalsTableCreateCompanionBuilder,
      $$SavingsGoalsTableUpdateCompanionBuilder,
      (SavingsGoal, $$SavingsGoalsTableReferences),
      SavingsGoal,
      PrefetchHooks Function({bool workspaceId})
    >;
typedef $$BillsDebtsTableCreateCompanionBuilder = BillsDebtsCompanion Function({
  required String id,
  required String workspaceId,
  required String name,
  required String category,
  required int amountPaise,
  required int dueDateMillis,
  required String frequency,
  Value<String> counterparty,
  Value<bool> isPaid,
  required int updatedAt,
  Value<int> rowid,
});
typedef $$BillsDebtsTableUpdateCompanionBuilder = BillsDebtsCompanion Function({
  Value<String> id,
  Value<String> workspaceId,
  Value<String> name,
  Value<String> category,
  Value<int> amountPaise,
  Value<int> dueDateMillis,
  Value<String> frequency,
  Value<String> counterparty,
  Value<bool> isPaid,
  Value<int> updatedAt,
  Value<int> rowid,
});

final class $$BillsDebtsTableReferences
    extends BaseReferences<_$AppDatabase, $BillsDebtsTable, BillsDebt> {
  $$BillsDebtsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $WorkspacesTable _workspaceIdTable(_$AppDatabase db) =>
      db.workspaces.createAlias('bills_debts__workspace_id__workspaces__id');

  $$WorkspacesTableProcessedTableManager get workspaceId {
    final $_column = $_itemColumn<String>('workspace_id')!;

    final manager = $$WorkspacesTableTableManager(
      $_db,
      $_db.workspaces,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_workspaceIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$BillsDebtsTableFilterComposer
    extends Composer<_$AppDatabase, $BillsDebtsTable> {
  $$BillsDebtsTableFilterComposer({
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

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amountPaise => $composableBuilder(
    column: $table.amountPaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get dueDateMillis => $composableBuilder(
    column: $table.dueDateMillis,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get frequency => $composableBuilder(
    column: $table.frequency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get counterparty => $composableBuilder(
    column: $table.counterparty,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isPaid => $composableBuilder(
    column: $table.isPaid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$WorkspacesTableFilterComposer get workspaceId {
    final $$WorkspacesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspaces,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableFilterComposer(
            $db: $db,
            $table: $db.workspaces,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$BillsDebtsTableOrderingComposer
    extends Composer<_$AppDatabase, $BillsDebtsTable> {
  $$BillsDebtsTableOrderingComposer({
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

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amountPaise => $composableBuilder(
    column: $table.amountPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get dueDateMillis => $composableBuilder(
    column: $table.dueDateMillis,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get frequency => $composableBuilder(
    column: $table.frequency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get counterparty => $composableBuilder(
    column: $table.counterparty,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isPaid => $composableBuilder(
    column: $table.isPaid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$WorkspacesTableOrderingComposer get workspaceId {
    final $$WorkspacesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspaces,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableOrderingComposer(
            $db: $db,
            $table: $db.workspaces,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$BillsDebtsTableAnnotationComposer
    extends Composer<_$AppDatabase, $BillsDebtsTable> {
  $$BillsDebtsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<int> get amountPaise => $composableBuilder(
    column: $table.amountPaise,
    builder: (column) => column,
  );

  GeneratedColumn<int> get dueDateMillis => $composableBuilder(
    column: $table.dueDateMillis,
    builder: (column) => column,
  );

  GeneratedColumn<String> get frequency =>
      $composableBuilder(column: $table.frequency, builder: (column) => column);

  GeneratedColumn<String> get counterparty => $composableBuilder(
    column: $table.counterparty,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isPaid =>
      $composableBuilder(column: $table.isPaid, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$WorkspacesTableAnnotationComposer get workspaceId {
    final $$WorkspacesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspaces,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableAnnotationComposer(
            $db: $db,
            $table: $db.workspaces,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$BillsDebtsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BillsDebtsTable,
          BillsDebt,
          $$BillsDebtsTableFilterComposer,
          $$BillsDebtsTableOrderingComposer,
          $$BillsDebtsTableAnnotationComposer,
          $$BillsDebtsTableCreateCompanionBuilder,
          $$BillsDebtsTableUpdateCompanionBuilder,
          (BillsDebt, $$BillsDebtsTableReferences),
          BillsDebt,
          PrefetchHooks Function({bool workspaceId})
        > {
  $$BillsDebtsTableTableManager(_$AppDatabase db, $BillsDebtsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BillsDebtsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BillsDebtsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BillsDebtsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> workspaceId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<int> amountPaise = const Value.absent(),
                Value<int> dueDateMillis = const Value.absent(),
                Value<String> frequency = const Value.absent(),
                Value<String> counterparty = const Value.absent(),
                Value<bool> isPaid = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BillsDebtsCompanion(
                id: id,
                workspaceId: workspaceId,
                name: name,
                category: category,
                amountPaise: amountPaise,
                dueDateMillis: dueDateMillis,
                frequency: frequency,
                counterparty: counterparty,
                isPaid: isPaid,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String workspaceId,
                required String name,
                required String category,
                required int amountPaise,
                required int dueDateMillis,
                required String frequency,
                Value<String> counterparty = const Value.absent(),
                Value<bool> isPaid = const Value.absent(),
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => BillsDebtsCompanion.insert(
                id: id,
                workspaceId: workspaceId,
                name: name,
                category: category,
                amountPaise: amountPaise,
                dueDateMillis: dueDateMillis,
                frequency: frequency,
                counterparty: counterparty,
                isPaid: isPaid,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$BillsDebtsTable, BillsDebt>(table),
                  $$BillsDebtsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({workspaceId = false}) {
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
                    if (workspaceId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.workspaceId,
                        referencedTable: $$BillsDebtsTableReferences
                            ._workspaceIdTable(db),
                        referencedColumn: $$BillsDebtsTableReferences
                            ._workspaceIdTable(db)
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

typedef $$BillsDebtsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BillsDebtsTable,
      BillsDebt,
      $$BillsDebtsTableFilterComposer,
      $$BillsDebtsTableOrderingComposer,
      $$BillsDebtsTableAnnotationComposer,
      $$BillsDebtsTableCreateCompanionBuilder,
      $$BillsDebtsTableUpdateCompanionBuilder,
      (BillsDebt, $$BillsDebtsTableReferences),
      BillsDebt,
      PrefetchHooks Function({bool workspaceId})
    >;
typedef $$InvestmentsTableCreateCompanionBuilder =
    InvestmentsCompanion Function({
      required String id,
      required String workspaceId,
      required String name,
      required String type,
      Value<String> symbolOrFolio,
      required double quantity,
      required int avgBuyPricePaise,
      required int currentPricePaise,
      Value<int> interestRateBps,
      Value<String> ownerMemberId,
      Value<String> visibility,
      Value<String> sharedWithCsv,
      required int updatedAt,
      Value<int> rowid,
    });
typedef $$InvestmentsTableUpdateCompanionBuilder =
    InvestmentsCompanion Function({
      Value<String> id,
      Value<String> workspaceId,
      Value<String> name,
      Value<String> type,
      Value<String> symbolOrFolio,
      Value<double> quantity,
      Value<int> avgBuyPricePaise,
      Value<int> currentPricePaise,
      Value<int> interestRateBps,
      Value<String> ownerMemberId,
      Value<String> visibility,
      Value<String> sharedWithCsv,
      Value<int> updatedAt,
      Value<int> rowid,
    });

final class $$InvestmentsTableReferences
    extends BaseReferences<_$AppDatabase, $InvestmentsTable, Investment> {
  $$InvestmentsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $WorkspacesTable _workspaceIdTable(_$AppDatabase db) =>
      db.workspaces.createAlias('investments__workspace_id__workspaces__id');

  $$WorkspacesTableProcessedTableManager get workspaceId {
    final $_column = $_itemColumn<String>('workspace_id')!;

    final manager = $$WorkspacesTableTableManager(
      $_db,
      $_db.workspaces,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_workspaceIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$InvestmentsTableFilterComposer
    extends Composer<_$AppDatabase, $InvestmentsTable> {
  $$InvestmentsTableFilterComposer({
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

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get symbolOrFolio => $composableBuilder(
    column: $table.symbolOrFolio,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get quantity => $composableBuilder(
    column: $table.quantity,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get avgBuyPricePaise => $composableBuilder(
    column: $table.avgBuyPricePaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get currentPricePaise => $composableBuilder(
    column: $table.currentPricePaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get interestRateBps => $composableBuilder(
    column: $table.interestRateBps,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerMemberId => $composableBuilder(
    column: $table.ownerMemberId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get visibility => $composableBuilder(
    column: $table.visibility,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sharedWithCsv => $composableBuilder(
    column: $table.sharedWithCsv,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$WorkspacesTableFilterComposer get workspaceId {
    final $$WorkspacesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspaces,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableFilterComposer(
            $db: $db,
            $table: $db.workspaces,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$InvestmentsTableOrderingComposer
    extends Composer<_$AppDatabase, $InvestmentsTable> {
  $$InvestmentsTableOrderingComposer({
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

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get symbolOrFolio => $composableBuilder(
    column: $table.symbolOrFolio,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get quantity => $composableBuilder(
    column: $table.quantity,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get avgBuyPricePaise => $composableBuilder(
    column: $table.avgBuyPricePaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get currentPricePaise => $composableBuilder(
    column: $table.currentPricePaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get interestRateBps => $composableBuilder(
    column: $table.interestRateBps,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerMemberId => $composableBuilder(
    column: $table.ownerMemberId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get visibility => $composableBuilder(
    column: $table.visibility,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sharedWithCsv => $composableBuilder(
    column: $table.sharedWithCsv,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$WorkspacesTableOrderingComposer get workspaceId {
    final $$WorkspacesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspaces,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableOrderingComposer(
            $db: $db,
            $table: $db.workspaces,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$InvestmentsTableAnnotationComposer
    extends Composer<_$AppDatabase, $InvestmentsTable> {
  $$InvestmentsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get symbolOrFolio => $composableBuilder(
    column: $table.symbolOrFolio,
    builder: (column) => column,
  );

  GeneratedColumn<double> get quantity =>
      $composableBuilder(column: $table.quantity, builder: (column) => column);

  GeneratedColumn<int> get avgBuyPricePaise => $composableBuilder(
    column: $table.avgBuyPricePaise,
    builder: (column) => column,
  );

  GeneratedColumn<int> get currentPricePaise => $composableBuilder(
    column: $table.currentPricePaise,
    builder: (column) => column,
  );

  GeneratedColumn<int> get interestRateBps => $composableBuilder(
    column: $table.interestRateBps,
    builder: (column) => column,
  );

  GeneratedColumn<String> get ownerMemberId => $composableBuilder(
    column: $table.ownerMemberId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get visibility => $composableBuilder(
    column: $table.visibility,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sharedWithCsv => $composableBuilder(
    column: $table.sharedWithCsv,
    builder: (column) => column,
  );

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$WorkspacesTableAnnotationComposer get workspaceId {
    final $$WorkspacesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspaces,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableAnnotationComposer(
            $db: $db,
            $table: $db.workspaces,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$InvestmentsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $InvestmentsTable,
          Investment,
          $$InvestmentsTableFilterComposer,
          $$InvestmentsTableOrderingComposer,
          $$InvestmentsTableAnnotationComposer,
          $$InvestmentsTableCreateCompanionBuilder,
          $$InvestmentsTableUpdateCompanionBuilder,
          (Investment, $$InvestmentsTableReferences),
          Investment,
          PrefetchHooks Function({bool workspaceId})
        > {
  $$InvestmentsTableTableManager(_$AppDatabase db, $InvestmentsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$InvestmentsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$InvestmentsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$InvestmentsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> workspaceId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<String> symbolOrFolio = const Value.absent(),
                Value<double> quantity = const Value.absent(),
                Value<int> avgBuyPricePaise = const Value.absent(),
                Value<int> currentPricePaise = const Value.absent(),
                Value<int> interestRateBps = const Value.absent(),
                Value<String> ownerMemberId = const Value.absent(),
                Value<String> visibility = const Value.absent(),
                Value<String> sharedWithCsv = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => InvestmentsCompanion(
                id: id,
                workspaceId: workspaceId,
                name: name,
                type: type,
                symbolOrFolio: symbolOrFolio,
                quantity: quantity,
                avgBuyPricePaise: avgBuyPricePaise,
                currentPricePaise: currentPricePaise,
                interestRateBps: interestRateBps,
                ownerMemberId: ownerMemberId,
                visibility: visibility,
                sharedWithCsv: sharedWithCsv,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String workspaceId,
                required String name,
                required String type,
                Value<String> symbolOrFolio = const Value.absent(),
                required double quantity,
                required int avgBuyPricePaise,
                required int currentPricePaise,
                Value<int> interestRateBps = const Value.absent(),
                Value<String> ownerMemberId = const Value.absent(),
                Value<String> visibility = const Value.absent(),
                Value<String> sharedWithCsv = const Value.absent(),
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => InvestmentsCompanion.insert(
                id: id,
                workspaceId: workspaceId,
                name: name,
                type: type,
                symbolOrFolio: symbolOrFolio,
                quantity: quantity,
                avgBuyPricePaise: avgBuyPricePaise,
                currentPricePaise: currentPricePaise,
                interestRateBps: interestRateBps,
                ownerMemberId: ownerMemberId,
                visibility: visibility,
                sharedWithCsv: sharedWithCsv,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$InvestmentsTable, Investment>(table),
                  $$InvestmentsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({workspaceId = false}) {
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
                    if (workspaceId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.workspaceId,
                        referencedTable: $$InvestmentsTableReferences
                            ._workspaceIdTable(db),
                        referencedColumn: $$InvestmentsTableReferences
                            ._workspaceIdTable(db)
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

typedef $$InvestmentsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $InvestmentsTable,
      Investment,
      $$InvestmentsTableFilterComposer,
      $$InvestmentsTableOrderingComposer,
      $$InvestmentsTableAnnotationComposer,
      $$InvestmentsTableCreateCompanionBuilder,
      $$InvestmentsTableUpdateCompanionBuilder,
      (Investment, $$InvestmentsTableReferences),
      Investment,
      PrefetchHooks Function({bool workspaceId})
    >;
typedef $$MerchantLearningsTableCreateCompanionBuilder =
    MerchantLearningsCompanion Function({
      required String normalizedMerchant,
      required String category,
      required int updatedAt,
      Value<int> rowid,
    });
typedef $$MerchantLearningsTableUpdateCompanionBuilder =
    MerchantLearningsCompanion Function({
      Value<String> normalizedMerchant,
      Value<String> category,
      Value<int> updatedAt,
      Value<int> rowid,
    });

class $$MerchantLearningsTableFilterComposer
    extends Composer<_$AppDatabase, $MerchantLearningsTable> {
  $$MerchantLearningsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get normalizedMerchant => $composableBuilder(
    column: $table.normalizedMerchant,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MerchantLearningsTableOrderingComposer
    extends Composer<_$AppDatabase, $MerchantLearningsTable> {
  $$MerchantLearningsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get normalizedMerchant => $composableBuilder(
    column: $table.normalizedMerchant,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MerchantLearningsTableAnnotationComposer
    extends Composer<_$AppDatabase, $MerchantLearningsTable> {
  $$MerchantLearningsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get normalizedMerchant => $composableBuilder(
    column: $table.normalizedMerchant,
    builder: (column) => column,
  );

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$MerchantLearningsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MerchantLearningsTable,
          MerchantLearning,
          $$MerchantLearningsTableFilterComposer,
          $$MerchantLearningsTableOrderingComposer,
          $$MerchantLearningsTableAnnotationComposer,
          $$MerchantLearningsTableCreateCompanionBuilder,
          $$MerchantLearningsTableUpdateCompanionBuilder,
          (
            MerchantLearning,
            BaseReferences<
              _$AppDatabase,
              $MerchantLearningsTable,
              MerchantLearning
            >,
          ),
          MerchantLearning,
          PrefetchHooks Function()
        > {
  $$MerchantLearningsTableTableManager(
    _$AppDatabase db,
    $MerchantLearningsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MerchantLearningsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MerchantLearningsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MerchantLearningsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> normalizedMerchant = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MerchantLearningsCompanion(
                normalizedMerchant: normalizedMerchant,
                category: category,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String normalizedMerchant,
                required String category,
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => MerchantLearningsCompanion.insert(
                normalizedMerchant: normalizedMerchant,
                category: category,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MerchantLearningsTable, MerchantLearning>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $MerchantLearningsTable,
                    MerchantLearning
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MerchantLearningsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MerchantLearningsTable,
      MerchantLearning,
      $$MerchantLearningsTableFilterComposer,
      $$MerchantLearningsTableOrderingComposer,
      $$MerchantLearningsTableAnnotationComposer,
      $$MerchantLearningsTableCreateCompanionBuilder,
      $$MerchantLearningsTableUpdateCompanionBuilder,
      (
        MerchantLearning,
        BaseReferences<
          _$AppDatabase,
          $MerchantLearningsTable,
          MerchantLearning
        >,
      ),
      MerchantLearning,
      PrefetchHooks Function()
    >;
typedef $$ImportBatchesTableCreateCompanionBuilder =
    ImportBatchesCompanion Function({
      required String id,
      required String workspaceId,
      required String fileName,
      required String source,
      required int importedCount,
      required int duplicateCount,
      Value<String> ownerMemberId,
      Value<String> visibility,
      required int createdAt,
      Value<int> rowid,
    });
typedef $$ImportBatchesTableUpdateCompanionBuilder =
    ImportBatchesCompanion Function({
      Value<String> id,
      Value<String> workspaceId,
      Value<String> fileName,
      Value<String> source,
      Value<int> importedCount,
      Value<int> duplicateCount,
      Value<String> ownerMemberId,
      Value<String> visibility,
      Value<int> createdAt,
      Value<int> rowid,
    });

class $$ImportBatchesTableFilterComposer
    extends Composer<_$AppDatabase, $ImportBatchesTable> {
  $$ImportBatchesTableFilterComposer({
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

  ColumnFilters<String> get workspaceId => $composableBuilder(
    column: $table.workspaceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fileName => $composableBuilder(
    column: $table.fileName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get importedCount => $composableBuilder(
    column: $table.importedCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get duplicateCount => $composableBuilder(
    column: $table.duplicateCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerMemberId => $composableBuilder(
    column: $table.ownerMemberId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get visibility => $composableBuilder(
    column: $table.visibility,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ImportBatchesTableOrderingComposer
    extends Composer<_$AppDatabase, $ImportBatchesTable> {
  $$ImportBatchesTableOrderingComposer({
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

  ColumnOrderings<String> get workspaceId => $composableBuilder(
    column: $table.workspaceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fileName => $composableBuilder(
    column: $table.fileName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get importedCount => $composableBuilder(
    column: $table.importedCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get duplicateCount => $composableBuilder(
    column: $table.duplicateCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerMemberId => $composableBuilder(
    column: $table.ownerMemberId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get visibility => $composableBuilder(
    column: $table.visibility,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ImportBatchesTableAnnotationComposer
    extends Composer<_$AppDatabase, $ImportBatchesTable> {
  $$ImportBatchesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get workspaceId => $composableBuilder(
    column: $table.workspaceId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get fileName =>
      $composableBuilder(column: $table.fileName, builder: (column) => column);

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<int> get importedCount => $composableBuilder(
    column: $table.importedCount,
    builder: (column) => column,
  );

  GeneratedColumn<int> get duplicateCount => $composableBuilder(
    column: $table.duplicateCount,
    builder: (column) => column,
  );

  GeneratedColumn<String> get ownerMemberId => $composableBuilder(
    column: $table.ownerMemberId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get visibility => $composableBuilder(
    column: $table.visibility,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$ImportBatchesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ImportBatchesTable,
          ImportBatche,
          $$ImportBatchesTableFilterComposer,
          $$ImportBatchesTableOrderingComposer,
          $$ImportBatchesTableAnnotationComposer,
          $$ImportBatchesTableCreateCompanionBuilder,
          $$ImportBatchesTableUpdateCompanionBuilder,
          (
            ImportBatche,
            BaseReferences<_$AppDatabase, $ImportBatchesTable, ImportBatche>,
          ),
          ImportBatche,
          PrefetchHooks Function()
        > {
  $$ImportBatchesTableTableManager(_$AppDatabase db, $ImportBatchesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ImportBatchesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ImportBatchesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ImportBatchesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> workspaceId = const Value.absent(),
                Value<String> fileName = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<int> importedCount = const Value.absent(),
                Value<int> duplicateCount = const Value.absent(),
                Value<String> ownerMemberId = const Value.absent(),
                Value<String> visibility = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ImportBatchesCompanion(
                id: id,
                workspaceId: workspaceId,
                fileName: fileName,
                source: source,
                importedCount: importedCount,
                duplicateCount: duplicateCount,
                ownerMemberId: ownerMemberId,
                visibility: visibility,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String workspaceId,
                required String fileName,
                required String source,
                required int importedCount,
                required int duplicateCount,
                Value<String> ownerMemberId = const Value.absent(),
                Value<String> visibility = const Value.absent(),
                required int createdAt,
                Value<int> rowid = const Value.absent(),
              }) => ImportBatchesCompanion.insert(
                id: id,
                workspaceId: workspaceId,
                fileName: fileName,
                source: source,
                importedCount: importedCount,
                duplicateCount: duplicateCount,
                ownerMemberId: ownerMemberId,
                visibility: visibility,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ImportBatchesTable, ImportBatche>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $ImportBatchesTable,
                    ImportBatche
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ImportBatchesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ImportBatchesTable,
      ImportBatche,
      $$ImportBatchesTableFilterComposer,
      $$ImportBatchesTableOrderingComposer,
      $$ImportBatchesTableAnnotationComposer,
      $$ImportBatchesTableCreateCompanionBuilder,
      $$ImportBatchesTableUpdateCompanionBuilder,
      (
        ImportBatche,
        BaseReferences<_$AppDatabase, $ImportBatchesTable, ImportBatche>,
      ),
      ImportBatche,
      PrefetchHooks Function()
    >;
typedef $$WorkspaceInvitationsTableCreateCompanionBuilder =
    WorkspaceInvitationsCompanion Function({
      required String id,
      required String workspaceId,
      required String invitedEmailOrLabel,
      required String role,
      required String tokenHash,
      Value<String> status,
      required int expiresAtMillis,
      required int createdAt,
      Value<int> rowid,
    });
typedef $$WorkspaceInvitationsTableUpdateCompanionBuilder =
    WorkspaceInvitationsCompanion Function({
      Value<String> id,
      Value<String> workspaceId,
      Value<String> invitedEmailOrLabel,
      Value<String> role,
      Value<String> tokenHash,
      Value<String> status,
      Value<int> expiresAtMillis,
      Value<int> createdAt,
      Value<int> rowid,
    });

final class $$WorkspaceInvitationsTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $WorkspaceInvitationsTable,
          WorkspaceInvitation
        > {
  $$WorkspaceInvitationsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $WorkspacesTable _workspaceIdTable(_$AppDatabase db) => db.workspaces
      .createAlias('workspace_invitations__workspace_id__workspaces__id');

  $$WorkspacesTableProcessedTableManager get workspaceId {
    final $_column = $_itemColumn<String>('workspace_id')!;

    final manager = $$WorkspacesTableTableManager(
      $_db,
      $_db.workspaces,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_workspaceIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$WorkspaceInvitationsTableFilterComposer
    extends Composer<_$AppDatabase, $WorkspaceInvitationsTable> {
  $$WorkspaceInvitationsTableFilterComposer({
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

  ColumnFilters<String> get invitedEmailOrLabel => $composableBuilder(
    column: $table.invitedEmailOrLabel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get role => $composableBuilder(
    column: $table.role,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tokenHash => $composableBuilder(
    column: $table.tokenHash,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get expiresAtMillis => $composableBuilder(
    column: $table.expiresAtMillis,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$WorkspacesTableFilterComposer get workspaceId {
    final $$WorkspacesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspaces,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableFilterComposer(
            $db: $db,
            $table: $db.workspaces,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$WorkspaceInvitationsTableOrderingComposer
    extends Composer<_$AppDatabase, $WorkspaceInvitationsTable> {
  $$WorkspaceInvitationsTableOrderingComposer({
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

  ColumnOrderings<String> get invitedEmailOrLabel => $composableBuilder(
    column: $table.invitedEmailOrLabel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get role => $composableBuilder(
    column: $table.role,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tokenHash => $composableBuilder(
    column: $table.tokenHash,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get expiresAtMillis => $composableBuilder(
    column: $table.expiresAtMillis,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$WorkspacesTableOrderingComposer get workspaceId {
    final $$WorkspacesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspaces,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableOrderingComposer(
            $db: $db,
            $table: $db.workspaces,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$WorkspaceInvitationsTableAnnotationComposer
    extends Composer<_$AppDatabase, $WorkspaceInvitationsTable> {
  $$WorkspaceInvitationsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get invitedEmailOrLabel => $composableBuilder(
    column: $table.invitedEmailOrLabel,
    builder: (column) => column,
  );

  GeneratedColumn<String> get role =>
      $composableBuilder(column: $table.role, builder: (column) => column);

  GeneratedColumn<String> get tokenHash =>
      $composableBuilder(column: $table.tokenHash, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get expiresAtMillis => $composableBuilder(
    column: $table.expiresAtMillis,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$WorkspacesTableAnnotationComposer get workspaceId {
    final $$WorkspacesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspaces,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableAnnotationComposer(
            $db: $db,
            $table: $db.workspaces,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$WorkspaceInvitationsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $WorkspaceInvitationsTable,
          WorkspaceInvitation,
          $$WorkspaceInvitationsTableFilterComposer,
          $$WorkspaceInvitationsTableOrderingComposer,
          $$WorkspaceInvitationsTableAnnotationComposer,
          $$WorkspaceInvitationsTableCreateCompanionBuilder,
          $$WorkspaceInvitationsTableUpdateCompanionBuilder,
          (WorkspaceInvitation, $$WorkspaceInvitationsTableReferences),
          WorkspaceInvitation,
          PrefetchHooks Function({bool workspaceId})
        > {
  $$WorkspaceInvitationsTableTableManager(
    _$AppDatabase db,
    $WorkspaceInvitationsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$WorkspaceInvitationsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$WorkspaceInvitationsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$WorkspaceInvitationsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> workspaceId = const Value.absent(),
                Value<String> invitedEmailOrLabel = const Value.absent(),
                Value<String> role = const Value.absent(),
                Value<String> tokenHash = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> expiresAtMillis = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WorkspaceInvitationsCompanion(
                id: id,
                workspaceId: workspaceId,
                invitedEmailOrLabel: invitedEmailOrLabel,
                role: role,
                tokenHash: tokenHash,
                status: status,
                expiresAtMillis: expiresAtMillis,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String workspaceId,
                required String invitedEmailOrLabel,
                required String role,
                required String tokenHash,
                Value<String> status = const Value.absent(),
                required int expiresAtMillis,
                required int createdAt,
                Value<int> rowid = const Value.absent(),
              }) => WorkspaceInvitationsCompanion.insert(
                id: id,
                workspaceId: workspaceId,
                invitedEmailOrLabel: invitedEmailOrLabel,
                role: role,
                tokenHash: tokenHash,
                status: status,
                expiresAtMillis: expiresAtMillis,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$WorkspaceInvitationsTable, WorkspaceInvitation>(
                    table,
                  ),
                  $$WorkspaceInvitationsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({workspaceId = false}) {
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
                    if (workspaceId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.workspaceId,
                        referencedTable: $$WorkspaceInvitationsTableReferences
                            ._workspaceIdTable(db),
                        referencedColumn: $$WorkspaceInvitationsTableReferences
                            ._workspaceIdTable(db)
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

typedef $$WorkspaceInvitationsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $WorkspaceInvitationsTable,
      WorkspaceInvitation,
      $$WorkspaceInvitationsTableFilterComposer,
      $$WorkspaceInvitationsTableOrderingComposer,
      $$WorkspaceInvitationsTableAnnotationComposer,
      $$WorkspaceInvitationsTableCreateCompanionBuilder,
      $$WorkspaceInvitationsTableUpdateCompanionBuilder,
      (WorkspaceInvitation, $$WorkspaceInvitationsTableReferences),
      WorkspaceInvitation,
      PrefetchHooks Function({bool workspaceId})
    >;
typedef $$VaultDocumentsTableCreateCompanionBuilder =
    VaultDocumentsCompanion Function({
      required String id,
      required String workspaceId,
      required String title,
      required String originalFileName,
      required String category,
      required String mimeType,
      required String encryptedFilePath,
      required int fileSizeBytes,
      required String sha256Digest,
      Value<String?> linkedEntryId,
      Value<int?> expiryDateMillis,
      Value<String> notes,
      Value<String> ownerMemberId,
      Value<String> visibility,
      Value<String> sharedWithCsv,
      required int createdAt,
      required int updatedAt,
      Value<int> rowid,
    });
typedef $$VaultDocumentsTableUpdateCompanionBuilder =
    VaultDocumentsCompanion Function({
      Value<String> id,
      Value<String> workspaceId,
      Value<String> title,
      Value<String> originalFileName,
      Value<String> category,
      Value<String> mimeType,
      Value<String> encryptedFilePath,
      Value<int> fileSizeBytes,
      Value<String> sha256Digest,
      Value<String?> linkedEntryId,
      Value<int?> expiryDateMillis,
      Value<String> notes,
      Value<String> ownerMemberId,
      Value<String> visibility,
      Value<String> sharedWithCsv,
      Value<int> createdAt,
      Value<int> updatedAt,
      Value<int> rowid,
    });

final class $$VaultDocumentsTableReferences
    extends BaseReferences<_$AppDatabase, $VaultDocumentsTable, VaultDocument> {
  $$VaultDocumentsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $WorkspacesTable _workspaceIdTable(_$AppDatabase db) => db.workspaces
      .createAlias('vault_documents__workspace_id__workspaces__id');

  $$WorkspacesTableProcessedTableManager get workspaceId {
    final $_column = $_itemColumn<String>('workspace_id')!;

    final manager = $$WorkspacesTableTableManager(
      $_db,
      $_db.workspaces,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_workspaceIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$VaultDocumentsTableFilterComposer
    extends Composer<_$AppDatabase, $VaultDocumentsTable> {
  $$VaultDocumentsTableFilterComposer({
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

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get originalFileName => $composableBuilder(
    column: $table.originalFileName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mimeType => $composableBuilder(
    column: $table.mimeType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get encryptedFilePath => $composableBuilder(
    column: $table.encryptedFilePath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get fileSizeBytes => $composableBuilder(
    column: $table.fileSizeBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sha256Digest => $composableBuilder(
    column: $table.sha256Digest,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get linkedEntryId => $composableBuilder(
    column: $table.linkedEntryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get expiryDateMillis => $composableBuilder(
    column: $table.expiryDateMillis,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerMemberId => $composableBuilder(
    column: $table.ownerMemberId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get visibility => $composableBuilder(
    column: $table.visibility,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sharedWithCsv => $composableBuilder(
    column: $table.sharedWithCsv,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$WorkspacesTableFilterComposer get workspaceId {
    final $$WorkspacesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspaces,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableFilterComposer(
            $db: $db,
            $table: $db.workspaces,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$VaultDocumentsTableOrderingComposer
    extends Composer<_$AppDatabase, $VaultDocumentsTable> {
  $$VaultDocumentsTableOrderingComposer({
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

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get originalFileName => $composableBuilder(
    column: $table.originalFileName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mimeType => $composableBuilder(
    column: $table.mimeType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get encryptedFilePath => $composableBuilder(
    column: $table.encryptedFilePath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get fileSizeBytes => $composableBuilder(
    column: $table.fileSizeBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sha256Digest => $composableBuilder(
    column: $table.sha256Digest,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get linkedEntryId => $composableBuilder(
    column: $table.linkedEntryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get expiryDateMillis => $composableBuilder(
    column: $table.expiryDateMillis,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerMemberId => $composableBuilder(
    column: $table.ownerMemberId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get visibility => $composableBuilder(
    column: $table.visibility,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sharedWithCsv => $composableBuilder(
    column: $table.sharedWithCsv,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$WorkspacesTableOrderingComposer get workspaceId {
    final $$WorkspacesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspaces,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableOrderingComposer(
            $db: $db,
            $table: $db.workspaces,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$VaultDocumentsTableAnnotationComposer
    extends Composer<_$AppDatabase, $VaultDocumentsTable> {
  $$VaultDocumentsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get originalFileName => $composableBuilder(
    column: $table.originalFileName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<String> get mimeType =>
      $composableBuilder(column: $table.mimeType, builder: (column) => column);

  GeneratedColumn<String> get encryptedFilePath => $composableBuilder(
    column: $table.encryptedFilePath,
    builder: (column) => column,
  );

  GeneratedColumn<int> get fileSizeBytes => $composableBuilder(
    column: $table.fileSizeBytes,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sha256Digest => $composableBuilder(
    column: $table.sha256Digest,
    builder: (column) => column,
  );

  GeneratedColumn<String> get linkedEntryId => $composableBuilder(
    column: $table.linkedEntryId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get expiryDateMillis => $composableBuilder(
    column: $table.expiryDateMillis,
    builder: (column) => column,
  );

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<String> get ownerMemberId => $composableBuilder(
    column: $table.ownerMemberId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get visibility => $composableBuilder(
    column: $table.visibility,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sharedWithCsv => $composableBuilder(
    column: $table.sharedWithCsv,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$WorkspacesTableAnnotationComposer get workspaceId {
    final $$WorkspacesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.workspaceId,
      referencedTable: $db.workspaces,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WorkspacesTableAnnotationComposer(
            $db: $db,
            $table: $db.workspaces,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$VaultDocumentsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $VaultDocumentsTable,
          VaultDocument,
          $$VaultDocumentsTableFilterComposer,
          $$VaultDocumentsTableOrderingComposer,
          $$VaultDocumentsTableAnnotationComposer,
          $$VaultDocumentsTableCreateCompanionBuilder,
          $$VaultDocumentsTableUpdateCompanionBuilder,
          (VaultDocument, $$VaultDocumentsTableReferences),
          VaultDocument,
          PrefetchHooks Function({bool workspaceId})
        > {
  $$VaultDocumentsTableTableManager(
    _$AppDatabase db,
    $VaultDocumentsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$VaultDocumentsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$VaultDocumentsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$VaultDocumentsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> workspaceId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> originalFileName = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<String> mimeType = const Value.absent(),
                Value<String> encryptedFilePath = const Value.absent(),
                Value<int> fileSizeBytes = const Value.absent(),
                Value<String> sha256Digest = const Value.absent(),
                Value<String?> linkedEntryId = const Value.absent(),
                Value<int?> expiryDateMillis = const Value.absent(),
                Value<String> notes = const Value.absent(),
                Value<String> ownerMemberId = const Value.absent(),
                Value<String> visibility = const Value.absent(),
                Value<String> sharedWithCsv = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => VaultDocumentsCompanion(
                id: id,
                workspaceId: workspaceId,
                title: title,
                originalFileName: originalFileName,
                category: category,
                mimeType: mimeType,
                encryptedFilePath: encryptedFilePath,
                fileSizeBytes: fileSizeBytes,
                sha256Digest: sha256Digest,
                linkedEntryId: linkedEntryId,
                expiryDateMillis: expiryDateMillis,
                notes: notes,
                ownerMemberId: ownerMemberId,
                visibility: visibility,
                sharedWithCsv: sharedWithCsv,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String workspaceId,
                required String title,
                required String originalFileName,
                required String category,
                required String mimeType,
                required String encryptedFilePath,
                required int fileSizeBytes,
                required String sha256Digest,
                Value<String?> linkedEntryId = const Value.absent(),
                Value<int?> expiryDateMillis = const Value.absent(),
                Value<String> notes = const Value.absent(),
                Value<String> ownerMemberId = const Value.absent(),
                Value<String> visibility = const Value.absent(),
                Value<String> sharedWithCsv = const Value.absent(),
                required int createdAt,
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => VaultDocumentsCompanion.insert(
                id: id,
                workspaceId: workspaceId,
                title: title,
                originalFileName: originalFileName,
                category: category,
                mimeType: mimeType,
                encryptedFilePath: encryptedFilePath,
                fileSizeBytes: fileSizeBytes,
                sha256Digest: sha256Digest,
                linkedEntryId: linkedEntryId,
                expiryDateMillis: expiryDateMillis,
                notes: notes,
                ownerMemberId: ownerMemberId,
                visibility: visibility,
                sharedWithCsv: sharedWithCsv,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$VaultDocumentsTable, VaultDocument>(table),
                  $$VaultDocumentsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({workspaceId = false}) {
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
                    if (workspaceId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.workspaceId,
                        referencedTable: $$VaultDocumentsTableReferences
                            ._workspaceIdTable(db),
                        referencedColumn: $$VaultDocumentsTableReferences
                            ._workspaceIdTable(db)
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

typedef $$VaultDocumentsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $VaultDocumentsTable,
      VaultDocument,
      $$VaultDocumentsTableFilterComposer,
      $$VaultDocumentsTableOrderingComposer,
      $$VaultDocumentsTableAnnotationComposer,
      $$VaultDocumentsTableCreateCompanionBuilder,
      $$VaultDocumentsTableUpdateCompanionBuilder,
      (VaultDocument, $$VaultDocumentsTableReferences),
      VaultDocument,
      PrefetchHooks Function({bool workspaceId})
    >;
typedef $$ReceiptBreakdownsTableCreateCompanionBuilder =
    ReceiptBreakdownsCompanion Function({
      required String entryId,
      required String billType,
      Value<String> invoiceNumber,
      Value<int> subtotalPaise,
      Value<int> taxPaise,
      Value<int> chargesPaise,
      Value<int> discountPaise,
      Value<int> roundOffPaise,
      required int grandTotalPaise,
      Value<String> componentsJson,
      Value<String> metaJson,
      required int updatedAt,
      Value<int> rowid,
    });
typedef $$ReceiptBreakdownsTableUpdateCompanionBuilder =
    ReceiptBreakdownsCompanion Function({
      Value<String> entryId,
      Value<String> billType,
      Value<String> invoiceNumber,
      Value<int> subtotalPaise,
      Value<int> taxPaise,
      Value<int> chargesPaise,
      Value<int> discountPaise,
      Value<int> roundOffPaise,
      Value<int> grandTotalPaise,
      Value<String> componentsJson,
      Value<String> metaJson,
      Value<int> updatedAt,
      Value<int> rowid,
    });

final class $$ReceiptBreakdownsTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $ReceiptBreakdownsTable,
          ReceiptBreakdown
        > {
  $$ReceiptBreakdownsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $JournalEntriesTable _entryIdTable(_$AppDatabase db) => db
      .journalEntries
      .createAlias('receipt_breakdowns__entry_id__journal_entries__id');

  $$JournalEntriesTableProcessedTableManager get entryId {
    final $_column = $_itemColumn<String>('entry_id')!;

    final manager = $$JournalEntriesTableTableManager(
      $_db,
      $_db.journalEntries,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_entryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ReceiptBreakdownsTableFilterComposer
    extends Composer<_$AppDatabase, $ReceiptBreakdownsTable> {
  $$ReceiptBreakdownsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get billType => $composableBuilder(
    column: $table.billType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get invoiceNumber => $composableBuilder(
    column: $table.invoiceNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get subtotalPaise => $composableBuilder(
    column: $table.subtotalPaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get taxPaise => $composableBuilder(
    column: $table.taxPaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get chargesPaise => $composableBuilder(
    column: $table.chargesPaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get discountPaise => $composableBuilder(
    column: $table.discountPaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get roundOffPaise => $composableBuilder(
    column: $table.roundOffPaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get grandTotalPaise => $composableBuilder(
    column: $table.grandTotalPaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get componentsJson => $composableBuilder(
    column: $table.componentsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get metaJson => $composableBuilder(
    column: $table.metaJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$JournalEntriesTableFilterComposer get entryId {
    final $$JournalEntriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.entryId,
      referencedTable: $db.journalEntries,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$JournalEntriesTableFilterComposer(
            $db: $db,
            $table: $db.journalEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ReceiptBreakdownsTableOrderingComposer
    extends Composer<_$AppDatabase, $ReceiptBreakdownsTable> {
  $$ReceiptBreakdownsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get billType => $composableBuilder(
    column: $table.billType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get invoiceNumber => $composableBuilder(
    column: $table.invoiceNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get subtotalPaise => $composableBuilder(
    column: $table.subtotalPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get taxPaise => $composableBuilder(
    column: $table.taxPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get chargesPaise => $composableBuilder(
    column: $table.chargesPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get discountPaise => $composableBuilder(
    column: $table.discountPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get roundOffPaise => $composableBuilder(
    column: $table.roundOffPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get grandTotalPaise => $composableBuilder(
    column: $table.grandTotalPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get componentsJson => $composableBuilder(
    column: $table.componentsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get metaJson => $composableBuilder(
    column: $table.metaJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$JournalEntriesTableOrderingComposer get entryId {
    final $$JournalEntriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.entryId,
      referencedTable: $db.journalEntries,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$JournalEntriesTableOrderingComposer(
            $db: $db,
            $table: $db.journalEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ReceiptBreakdownsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ReceiptBreakdownsTable> {
  $$ReceiptBreakdownsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get billType =>
      $composableBuilder(column: $table.billType, builder: (column) => column);

  GeneratedColumn<String> get invoiceNumber => $composableBuilder(
    column: $table.invoiceNumber,
    builder: (column) => column,
  );

  GeneratedColumn<int> get subtotalPaise => $composableBuilder(
    column: $table.subtotalPaise,
    builder: (column) => column,
  );

  GeneratedColumn<int> get taxPaise =>
      $composableBuilder(column: $table.taxPaise, builder: (column) => column);

  GeneratedColumn<int> get chargesPaise => $composableBuilder(
    column: $table.chargesPaise,
    builder: (column) => column,
  );

  GeneratedColumn<int> get discountPaise => $composableBuilder(
    column: $table.discountPaise,
    builder: (column) => column,
  );

  GeneratedColumn<int> get roundOffPaise => $composableBuilder(
    column: $table.roundOffPaise,
    builder: (column) => column,
  );

  GeneratedColumn<int> get grandTotalPaise => $composableBuilder(
    column: $table.grandTotalPaise,
    builder: (column) => column,
  );

  GeneratedColumn<String> get componentsJson => $composableBuilder(
    column: $table.componentsJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get metaJson =>
      $composableBuilder(column: $table.metaJson, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$JournalEntriesTableAnnotationComposer get entryId {
    final $$JournalEntriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.entryId,
      referencedTable: $db.journalEntries,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$JournalEntriesTableAnnotationComposer(
            $db: $db,
            $table: $db.journalEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ReceiptBreakdownsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ReceiptBreakdownsTable,
          ReceiptBreakdown,
          $$ReceiptBreakdownsTableFilterComposer,
          $$ReceiptBreakdownsTableOrderingComposer,
          $$ReceiptBreakdownsTableAnnotationComposer,
          $$ReceiptBreakdownsTableCreateCompanionBuilder,
          $$ReceiptBreakdownsTableUpdateCompanionBuilder,
          (ReceiptBreakdown, $$ReceiptBreakdownsTableReferences),
          ReceiptBreakdown,
          PrefetchHooks Function({bool entryId})
        > {
  $$ReceiptBreakdownsTableTableManager(
    _$AppDatabase db,
    $ReceiptBreakdownsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ReceiptBreakdownsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ReceiptBreakdownsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ReceiptBreakdownsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> entryId = const Value.absent(),
                Value<String> billType = const Value.absent(),
                Value<String> invoiceNumber = const Value.absent(),
                Value<int> subtotalPaise = const Value.absent(),
                Value<int> taxPaise = const Value.absent(),
                Value<int> chargesPaise = const Value.absent(),
                Value<int> discountPaise = const Value.absent(),
                Value<int> roundOffPaise = const Value.absent(),
                Value<int> grandTotalPaise = const Value.absent(),
                Value<String> componentsJson = const Value.absent(),
                Value<String> metaJson = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ReceiptBreakdownsCompanion(
                entryId: entryId,
                billType: billType,
                invoiceNumber: invoiceNumber,
                subtotalPaise: subtotalPaise,
                taxPaise: taxPaise,
                chargesPaise: chargesPaise,
                discountPaise: discountPaise,
                roundOffPaise: roundOffPaise,
                grandTotalPaise: grandTotalPaise,
                componentsJson: componentsJson,
                metaJson: metaJson,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String entryId,
                required String billType,
                Value<String> invoiceNumber = const Value.absent(),
                Value<int> subtotalPaise = const Value.absent(),
                Value<int> taxPaise = const Value.absent(),
                Value<int> chargesPaise = const Value.absent(),
                Value<int> discountPaise = const Value.absent(),
                Value<int> roundOffPaise = const Value.absent(),
                required int grandTotalPaise,
                Value<String> componentsJson = const Value.absent(),
                Value<String> metaJson = const Value.absent(),
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => ReceiptBreakdownsCompanion.insert(
                entryId: entryId,
                billType: billType,
                invoiceNumber: invoiceNumber,
                subtotalPaise: subtotalPaise,
                taxPaise: taxPaise,
                chargesPaise: chargesPaise,
                discountPaise: discountPaise,
                roundOffPaise: roundOffPaise,
                grandTotalPaise: grandTotalPaise,
                componentsJson: componentsJson,
                metaJson: metaJson,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ReceiptBreakdownsTable, ReceiptBreakdown>(table),
                  $$ReceiptBreakdownsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({entryId = false}) {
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
                    if (entryId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.entryId,
                        referencedTable: $$ReceiptBreakdownsTableReferences
                            ._entryIdTable(db),
                        referencedColumn: $$ReceiptBreakdownsTableReferences
                            ._entryIdTable(db)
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

typedef $$ReceiptBreakdownsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ReceiptBreakdownsTable,
      ReceiptBreakdown,
      $$ReceiptBreakdownsTableFilterComposer,
      $$ReceiptBreakdownsTableOrderingComposer,
      $$ReceiptBreakdownsTableAnnotationComposer,
      $$ReceiptBreakdownsTableCreateCompanionBuilder,
      $$ReceiptBreakdownsTableUpdateCompanionBuilder,
      (ReceiptBreakdown, $$ReceiptBreakdownsTableReferences),
      ReceiptBreakdown,
      PrefetchHooks Function({bool entryId})
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$WorkspacesTableTableManager get workspaces =>
      $$WorkspacesTableTableManager(_db, _db.workspaces);
  $$FamilyMembersTableTableManager get familyMembers =>
      $$FamilyMembersTableTableManager(_db, _db.familyMembers);
  $$AccountsTableTableManager get accounts =>
      $$AccountsTableTableManager(_db, _db.accounts);
  $$JournalEntriesTableTableManager get journalEntries =>
      $$JournalEntriesTableTableManager(_db, _db.journalEntries);
  $$JournalLinesTableTableManager get journalLines =>
      $$JournalLinesTableTableManager(_db, _db.journalLines);
  $$AuditLogsTableTableManager get auditLogs =>
      $$AuditLogsTableTableManager(_db, _db.auditLogs);
  $$BudgetsTableTableManager get budgets =>
      $$BudgetsTableTableManager(_db, _db.budgets);
  $$SavingsGoalsTableTableManager get savingsGoals =>
      $$SavingsGoalsTableTableManager(_db, _db.savingsGoals);
  $$BillsDebtsTableTableManager get billsDebts =>
      $$BillsDebtsTableTableManager(_db, _db.billsDebts);
  $$InvestmentsTableTableManager get investments =>
      $$InvestmentsTableTableManager(_db, _db.investments);
  $$MerchantLearningsTableTableManager get merchantLearnings =>
      $$MerchantLearningsTableTableManager(_db, _db.merchantLearnings);
  $$ImportBatchesTableTableManager get importBatches =>
      $$ImportBatchesTableTableManager(_db, _db.importBatches);
  $$WorkspaceInvitationsTableTableManager get workspaceInvitations =>
      $$WorkspaceInvitationsTableTableManager(_db, _db.workspaceInvitations);
  $$VaultDocumentsTableTableManager get vaultDocuments =>
      $$VaultDocumentsTableTableManager(_db, _db.vaultDocuments);
  $$ReceiptBreakdownsTableTableManager get receiptBreakdowns =>
      $$ReceiptBreakdownsTableTableManager(_db, _db.receiptBreakdowns);
}
