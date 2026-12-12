// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $InstalledPackagesTable extends InstalledPackages
    with TableInfo<$InstalledPackagesTable, InstalledPackage> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $InstalledPackagesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _packageIdMeta = const VerificationMeta(
    'packageId',
  );
  @override
  late final GeneratedColumn<String> packageId = GeneratedColumn<String>(
    'package_id',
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
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<String> version = GeneratedColumn<String>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _requiredHostApiMeta = const VerificationMeta(
    'requiredHostApi',
  );
  @override
  late final GeneratedColumn<String> requiredHostApi = GeneratedColumn<String>(
    'required_host_api',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _originRepositoryMeta = const VerificationMeta(
    'originRepository',
  );
  @override
  late final GeneratedColumn<String> originRepository = GeneratedColumn<String>(
    'origin_repository',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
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
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _stateMeta = const VerificationMeta('state');
  @override
  late final GeneratedColumn<String> state = GeneratedColumn<String>(
    'state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('loaded'),
  );
  static const VerificationMeta _refusalReasonMeta = const VerificationMeta(
    'refusalReason',
  );
  @override
  late final GeneratedColumn<String> refusalReason = GeneratedColumn<String>(
    'refusal_reason',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    packageId,
    name,
    version,
    requiredHostApi,
    originRepository,
    installedAt,
    state,
    refusalReason,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'installed_packages';
  @override
  VerificationContext validateIntegrity(
    Insertable<InstalledPackage> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('package_id')) {
      context.handle(
        _packageIdMeta,
        packageId.isAcceptableOrUnknown(data['package_id']!, _packageIdMeta),
      );
    } else if (isInserting) {
      context.missing(_packageIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    } else if (isInserting) {
      context.missing(_versionMeta);
    }
    if (data.containsKey('required_host_api')) {
      context.handle(
        _requiredHostApiMeta,
        requiredHostApi.isAcceptableOrUnknown(
          data['required_host_api']!,
          _requiredHostApiMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_requiredHostApiMeta);
    }
    if (data.containsKey('origin_repository')) {
      context.handle(
        _originRepositoryMeta,
        originRepository.isAcceptableOrUnknown(
          data['origin_repository']!,
          _originRepositoryMeta,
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
    }
    if (data.containsKey('state')) {
      context.handle(
        _stateMeta,
        state.isAcceptableOrUnknown(data['state']!, _stateMeta),
      );
    }
    if (data.containsKey('refusal_reason')) {
      context.handle(
        _refusalReasonMeta,
        refusalReason.isAcceptableOrUnknown(
          data['refusal_reason']!,
          _refusalReasonMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {packageId};
  @override
  InstalledPackage map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return InstalledPackage(
      packageId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}package_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}version'],
      )!,
      requiredHostApi: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}required_host_api'],
      )!,
      originRepository: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}origin_repository'],
      ),
      installedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}installed_at'],
      )!,
      state: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}state'],
      )!,
      refusalReason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}refusal_reason'],
      ),
    );
  }

  @override
  $InstalledPackagesTable createAlias(String alias) {
    return $InstalledPackagesTable(attachedDatabase, alias);
  }
}

class InstalledPackage extends DataClass
    implements Insertable<InstalledPackage> {
  final String packageId;
  final String name;
  final String version;
  final String requiredHostApi;
  final String? originRepository;
  final DateTime installedAt;

  /// `loaded`, `unloaded` or `refused`.
  final String state;

  /// Populated only for `refused`, so a refusal can be explained later
  /// without re-deriving why (FR-026).
  final String? refusalReason;
  const InstalledPackage({
    required this.packageId,
    required this.name,
    required this.version,
    required this.requiredHostApi,
    this.originRepository,
    required this.installedAt,
    required this.state,
    this.refusalReason,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['package_id'] = Variable<String>(packageId);
    map['name'] = Variable<String>(name);
    map['version'] = Variable<String>(version);
    map['required_host_api'] = Variable<String>(requiredHostApi);
    if (!nullToAbsent || originRepository != null) {
      map['origin_repository'] = Variable<String>(originRepository);
    }
    map['installed_at'] = Variable<DateTime>(installedAt);
    map['state'] = Variable<String>(state);
    if (!nullToAbsent || refusalReason != null) {
      map['refusal_reason'] = Variable<String>(refusalReason);
    }
    return map;
  }

  InstalledPackagesCompanion toCompanion(bool nullToAbsent) {
    return InstalledPackagesCompanion(
      packageId: Value(packageId),
      name: Value(name),
      version: Value(version),
      requiredHostApi: Value(requiredHostApi),
      originRepository: originRepository == null && nullToAbsent
          ? const Value.absent()
          : Value(originRepository),
      installedAt: Value(installedAt),
      state: Value(state),
      refusalReason: refusalReason == null && nullToAbsent
          ? const Value.absent()
          : Value(refusalReason),
    );
  }

  factory InstalledPackage.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return InstalledPackage(
      packageId: serializer.fromJson<String>(json['packageId']),
      name: serializer.fromJson<String>(json['name']),
      version: serializer.fromJson<String>(json['version']),
      requiredHostApi: serializer.fromJson<String>(json['requiredHostApi']),
      originRepository: serializer.fromJson<String?>(json['originRepository']),
      installedAt: serializer.fromJson<DateTime>(json['installedAt']),
      state: serializer.fromJson<String>(json['state']),
      refusalReason: serializer.fromJson<String?>(json['refusalReason']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'packageId': serializer.toJson<String>(packageId),
      'name': serializer.toJson<String>(name),
      'version': serializer.toJson<String>(version),
      'requiredHostApi': serializer.toJson<String>(requiredHostApi),
      'originRepository': serializer.toJson<String?>(originRepository),
      'installedAt': serializer.toJson<DateTime>(installedAt),
      'state': serializer.toJson<String>(state),
      'refusalReason': serializer.toJson<String?>(refusalReason),
    };
  }

  InstalledPackage copyWith({
    String? packageId,
    String? name,
    String? version,
    String? requiredHostApi,
    Value<String?> originRepository = const Value.absent(),
    DateTime? installedAt,
    String? state,
    Value<String?> refusalReason = const Value.absent(),
  }) => InstalledPackage(
    packageId: packageId ?? this.packageId,
    name: name ?? this.name,
    version: version ?? this.version,
    requiredHostApi: requiredHostApi ?? this.requiredHostApi,
    originRepository: originRepository.present
        ? originRepository.value
        : this.originRepository,
    installedAt: installedAt ?? this.installedAt,
    state: state ?? this.state,
    refusalReason: refusalReason.present
        ? refusalReason.value
        : this.refusalReason,
  );
  InstalledPackage copyWithCompanion(InstalledPackagesCompanion data) {
    return InstalledPackage(
      packageId: data.packageId.present ? data.packageId.value : this.packageId,
      name: data.name.present ? data.name.value : this.name,
      version: data.version.present ? data.version.value : this.version,
      requiredHostApi: data.requiredHostApi.present
          ? data.requiredHostApi.value
          : this.requiredHostApi,
      originRepository: data.originRepository.present
          ? data.originRepository.value
          : this.originRepository,
      installedAt: data.installedAt.present
          ? data.installedAt.value
          : this.installedAt,
      state: data.state.present ? data.state.value : this.state,
      refusalReason: data.refusalReason.present
          ? data.refusalReason.value
          : this.refusalReason,
    );
  }

  @override
  String toString() {
    return (StringBuffer('InstalledPackage(')
          ..write('packageId: $packageId, ')
          ..write('name: $name, ')
          ..write('version: $version, ')
          ..write('requiredHostApi: $requiredHostApi, ')
          ..write('originRepository: $originRepository, ')
          ..write('installedAt: $installedAt, ')
          ..write('state: $state, ')
          ..write('refusalReason: $refusalReason')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    packageId,
    name,
    version,
    requiredHostApi,
    originRepository,
    installedAt,
    state,
    refusalReason,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is InstalledPackage &&
          other.packageId == this.packageId &&
          other.name == this.name &&
          other.version == this.version &&
          other.requiredHostApi == this.requiredHostApi &&
          other.originRepository == this.originRepository &&
          other.installedAt == this.installedAt &&
          other.state == this.state &&
          other.refusalReason == this.refusalReason);
}

class InstalledPackagesCompanion extends UpdateCompanion<InstalledPackage> {
  final Value<String> packageId;
  final Value<String> name;
  final Value<String> version;
  final Value<String> requiredHostApi;
  final Value<String?> originRepository;
  final Value<DateTime> installedAt;
  final Value<String> state;
  final Value<String?> refusalReason;
  final Value<int> rowid;
  const InstalledPackagesCompanion({
    this.packageId = const Value.absent(),
    this.name = const Value.absent(),
    this.version = const Value.absent(),
    this.requiredHostApi = const Value.absent(),
    this.originRepository = const Value.absent(),
    this.installedAt = const Value.absent(),
    this.state = const Value.absent(),
    this.refusalReason = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  InstalledPackagesCompanion.insert({
    required String packageId,
    required String name,
    required String version,
    required String requiredHostApi,
    this.originRepository = const Value.absent(),
    this.installedAt = const Value.absent(),
    this.state = const Value.absent(),
    this.refusalReason = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : packageId = Value(packageId),
       name = Value(name),
       version = Value(version),
       requiredHostApi = Value(requiredHostApi);
  static Insertable<InstalledPackage> custom({
    Expression<String>? packageId,
    Expression<String>? name,
    Expression<String>? version,
    Expression<String>? requiredHostApi,
    Expression<String>? originRepository,
    Expression<DateTime>? installedAt,
    Expression<String>? state,
    Expression<String>? refusalReason,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (packageId != null) 'package_id': packageId,
      if (name != null) 'name': name,
      if (version != null) 'version': version,
      if (requiredHostApi != null) 'required_host_api': requiredHostApi,
      if (originRepository != null) 'origin_repository': originRepository,
      if (installedAt != null) 'installed_at': installedAt,
      if (state != null) 'state': state,
      if (refusalReason != null) 'refusal_reason': refusalReason,
      if (rowid != null) 'rowid': rowid,
    });
  }

  InstalledPackagesCompanion copyWith({
    Value<String>? packageId,
    Value<String>? name,
    Value<String>? version,
    Value<String>? requiredHostApi,
    Value<String?>? originRepository,
    Value<DateTime>? installedAt,
    Value<String>? state,
    Value<String?>? refusalReason,
    Value<int>? rowid,
  }) {
    return InstalledPackagesCompanion(
      packageId: packageId ?? this.packageId,
      name: name ?? this.name,
      version: version ?? this.version,
      requiredHostApi: requiredHostApi ?? this.requiredHostApi,
      originRepository: originRepository ?? this.originRepository,
      installedAt: installedAt ?? this.installedAt,
      state: state ?? this.state,
      refusalReason: refusalReason ?? this.refusalReason,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (packageId.present) {
      map['package_id'] = Variable<String>(packageId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (version.present) {
      map['version'] = Variable<String>(version.value);
    }
    if (requiredHostApi.present) {
      map['required_host_api'] = Variable<String>(requiredHostApi.value);
    }
    if (originRepository.present) {
      map['origin_repository'] = Variable<String>(originRepository.value);
    }
    if (installedAt.present) {
      map['installed_at'] = Variable<DateTime>(installedAt.value);
    }
    if (state.present) {
      map['state'] = Variable<String>(state.value);
    }
    if (refusalReason.present) {
      map['refusal_reason'] = Variable<String>(refusalReason.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('InstalledPackagesCompanion(')
          ..write('packageId: $packageId, ')
          ..write('name: $name, ')
          ..write('version: $version, ')
          ..write('requiredHostApi: $requiredHostApi, ')
          ..write('originRepository: $originRepository, ')
          ..write('installedAt: $installedAt, ')
          ..write('state: $state, ')
          ..write('refusalReason: $refusalReason, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SourceDescriptorsTable extends SourceDescriptors
    with TableInfo<$SourceDescriptorsTable, SourceDescriptor> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SourceDescriptorsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _sourceIdMeta = const VerificationMeta(
    'sourceId',
  );
  @override
  late final GeneratedColumn<String> sourceId = GeneratedColumn<String>(
    'source_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _packageIdMeta = const VerificationMeta(
    'packageId',
  );
  @override
  late final GeneratedColumn<String> packageId = GeneratedColumn<String>(
    'package_id',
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
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _languageMeta = const VerificationMeta(
    'language',
  );
  @override
  late final GeneratedColumn<String> language = GeneratedColumn<String>(
    'language',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _iconRefMeta = const VerificationMeta(
    'iconRef',
  );
  @override
  late final GeneratedColumn<String> iconRef = GeneratedColumn<String>(
    'icon_ref',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isAdultMeta = const VerificationMeta(
    'isAdult',
  );
  @override
  late final GeneratedColumn<bool> isAdult = GeneratedColumn<bool>(
    'is_adult',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_adult" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _isEnabledMeta = const VerificationMeta(
    'isEnabled',
  );
  @override
  late final GeneratedColumn<bool> isEnabled = GeneratedColumn<bool>(
    'is_enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_enabled" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _supportedFiltersMeta = const VerificationMeta(
    'supportedFilters',
  );
  @override
  late final GeneratedColumn<String> supportedFilters = GeneratedColumn<String>(
    'supported_filters',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _isAvailableMeta = const VerificationMeta(
    'isAvailable',
  );
  @override
  late final GeneratedColumn<bool> isAvailable = GeneratedColumn<bool>(
    'is_available',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_available" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  @override
  List<GeneratedColumn> get $columns => [
    sourceId,
    packageId,
    name,
    language,
    iconRef,
    isAdult,
    isEnabled,
    supportedFilters,
    isAvailable,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'source_descriptors';
  @override
  VerificationContext validateIntegrity(
    Insertable<SourceDescriptor> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('source_id')) {
      context.handle(
        _sourceIdMeta,
        sourceId.isAcceptableOrUnknown(data['source_id']!, _sourceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceIdMeta);
    }
    if (data.containsKey('package_id')) {
      context.handle(
        _packageIdMeta,
        packageId.isAcceptableOrUnknown(data['package_id']!, _packageIdMeta),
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
    if (data.containsKey('language')) {
      context.handle(
        _languageMeta,
        language.isAcceptableOrUnknown(data['language']!, _languageMeta),
      );
    } else if (isInserting) {
      context.missing(_languageMeta);
    }
    if (data.containsKey('icon_ref')) {
      context.handle(
        _iconRefMeta,
        iconRef.isAcceptableOrUnknown(data['icon_ref']!, _iconRefMeta),
      );
    }
    if (data.containsKey('is_adult')) {
      context.handle(
        _isAdultMeta,
        isAdult.isAcceptableOrUnknown(data['is_adult']!, _isAdultMeta),
      );
    }
    if (data.containsKey('is_enabled')) {
      context.handle(
        _isEnabledMeta,
        isEnabled.isAcceptableOrUnknown(data['is_enabled']!, _isEnabledMeta),
      );
    }
    if (data.containsKey('supported_filters')) {
      context.handle(
        _supportedFiltersMeta,
        supportedFilters.isAcceptableOrUnknown(
          data['supported_filters']!,
          _supportedFiltersMeta,
        ),
      );
    }
    if (data.containsKey('is_available')) {
      context.handle(
        _isAvailableMeta,
        isAvailable.isAcceptableOrUnknown(
          data['is_available']!,
          _isAvailableMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {sourceId};
  @override
  SourceDescriptor map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SourceDescriptor(
      sourceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_id'],
      )!,
      packageId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}package_id'],
      ),
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      language: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}language'],
      )!,
      iconRef: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}icon_ref'],
      ),
      isAdult: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_adult'],
      )!,
      isEnabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_enabled'],
      )!,
      supportedFilters: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}supported_filters'],
      )!,
      isAvailable: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_available'],
      )!,
    );
  }

  @override
  $SourceDescriptorsTable createAlias(String alias) {
    return $SourceDescriptorsTable(attachedDatabase, alias);
  }
}

class SourceDescriptor extends DataClass
    implements Insertable<SourceDescriptor> {
  /// Immutable once published (FR-011a), and unique across every loaded
  /// package (FR-011) — enforced here so no code path can get it wrong.
  final String sourceId;

  /// Null for the built-in source, which belongs to no package.
  final String? packageId;
  final String name;

  /// Exactly one language per source.
  final String language;
  final String? iconRef;
  final bool isAdult;
  final bool isEnabled;

  /// Declared search filters, as JSON (FR-003).
  final String supportedFilters;

  /// False when the package is gone but saved data still points here.
  /// Such a row is never deleted (FR-011c).
  final bool isAvailable;
  const SourceDescriptor({
    required this.sourceId,
    this.packageId,
    required this.name,
    required this.language,
    this.iconRef,
    required this.isAdult,
    required this.isEnabled,
    required this.supportedFilters,
    required this.isAvailable,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['source_id'] = Variable<String>(sourceId);
    if (!nullToAbsent || packageId != null) {
      map['package_id'] = Variable<String>(packageId);
    }
    map['name'] = Variable<String>(name);
    map['language'] = Variable<String>(language);
    if (!nullToAbsent || iconRef != null) {
      map['icon_ref'] = Variable<String>(iconRef);
    }
    map['is_adult'] = Variable<bool>(isAdult);
    map['is_enabled'] = Variable<bool>(isEnabled);
    map['supported_filters'] = Variable<String>(supportedFilters);
    map['is_available'] = Variable<bool>(isAvailable);
    return map;
  }

  SourceDescriptorsCompanion toCompanion(bool nullToAbsent) {
    return SourceDescriptorsCompanion(
      sourceId: Value(sourceId),
      packageId: packageId == null && nullToAbsent
          ? const Value.absent()
          : Value(packageId),
      name: Value(name),
      language: Value(language),
      iconRef: iconRef == null && nullToAbsent
          ? const Value.absent()
          : Value(iconRef),
      isAdult: Value(isAdult),
      isEnabled: Value(isEnabled),
      supportedFilters: Value(supportedFilters),
      isAvailable: Value(isAvailable),
    );
  }

  factory SourceDescriptor.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SourceDescriptor(
      sourceId: serializer.fromJson<String>(json['sourceId']),
      packageId: serializer.fromJson<String?>(json['packageId']),
      name: serializer.fromJson<String>(json['name']),
      language: serializer.fromJson<String>(json['language']),
      iconRef: serializer.fromJson<String?>(json['iconRef']),
      isAdult: serializer.fromJson<bool>(json['isAdult']),
      isEnabled: serializer.fromJson<bool>(json['isEnabled']),
      supportedFilters: serializer.fromJson<String>(json['supportedFilters']),
      isAvailable: serializer.fromJson<bool>(json['isAvailable']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'sourceId': serializer.toJson<String>(sourceId),
      'packageId': serializer.toJson<String?>(packageId),
      'name': serializer.toJson<String>(name),
      'language': serializer.toJson<String>(language),
      'iconRef': serializer.toJson<String?>(iconRef),
      'isAdult': serializer.toJson<bool>(isAdult),
      'isEnabled': serializer.toJson<bool>(isEnabled),
      'supportedFilters': serializer.toJson<String>(supportedFilters),
      'isAvailable': serializer.toJson<bool>(isAvailable),
    };
  }

  SourceDescriptor copyWith({
    String? sourceId,
    Value<String?> packageId = const Value.absent(),
    String? name,
    String? language,
    Value<String?> iconRef = const Value.absent(),
    bool? isAdult,
    bool? isEnabled,
    String? supportedFilters,
    bool? isAvailable,
  }) => SourceDescriptor(
    sourceId: sourceId ?? this.sourceId,
    packageId: packageId.present ? packageId.value : this.packageId,
    name: name ?? this.name,
    language: language ?? this.language,
    iconRef: iconRef.present ? iconRef.value : this.iconRef,
    isAdult: isAdult ?? this.isAdult,
    isEnabled: isEnabled ?? this.isEnabled,
    supportedFilters: supportedFilters ?? this.supportedFilters,
    isAvailable: isAvailable ?? this.isAvailable,
  );
  SourceDescriptor copyWithCompanion(SourceDescriptorsCompanion data) {
    return SourceDescriptor(
      sourceId: data.sourceId.present ? data.sourceId.value : this.sourceId,
      packageId: data.packageId.present ? data.packageId.value : this.packageId,
      name: data.name.present ? data.name.value : this.name,
      language: data.language.present ? data.language.value : this.language,
      iconRef: data.iconRef.present ? data.iconRef.value : this.iconRef,
      isAdult: data.isAdult.present ? data.isAdult.value : this.isAdult,
      isEnabled: data.isEnabled.present ? data.isEnabled.value : this.isEnabled,
      supportedFilters: data.supportedFilters.present
          ? data.supportedFilters.value
          : this.supportedFilters,
      isAvailable: data.isAvailable.present
          ? data.isAvailable.value
          : this.isAvailable,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SourceDescriptor(')
          ..write('sourceId: $sourceId, ')
          ..write('packageId: $packageId, ')
          ..write('name: $name, ')
          ..write('language: $language, ')
          ..write('iconRef: $iconRef, ')
          ..write('isAdult: $isAdult, ')
          ..write('isEnabled: $isEnabled, ')
          ..write('supportedFilters: $supportedFilters, ')
          ..write('isAvailable: $isAvailable')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    sourceId,
    packageId,
    name,
    language,
    iconRef,
    isAdult,
    isEnabled,
    supportedFilters,
    isAvailable,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SourceDescriptor &&
          other.sourceId == this.sourceId &&
          other.packageId == this.packageId &&
          other.name == this.name &&
          other.language == this.language &&
          other.iconRef == this.iconRef &&
          other.isAdult == this.isAdult &&
          other.isEnabled == this.isEnabled &&
          other.supportedFilters == this.supportedFilters &&
          other.isAvailable == this.isAvailable);
}

class SourceDescriptorsCompanion extends UpdateCompanion<SourceDescriptor> {
  final Value<String> sourceId;
  final Value<String?> packageId;
  final Value<String> name;
  final Value<String> language;
  final Value<String?> iconRef;
  final Value<bool> isAdult;
  final Value<bool> isEnabled;
  final Value<String> supportedFilters;
  final Value<bool> isAvailable;
  final Value<int> rowid;
  const SourceDescriptorsCompanion({
    this.sourceId = const Value.absent(),
    this.packageId = const Value.absent(),
    this.name = const Value.absent(),
    this.language = const Value.absent(),
    this.iconRef = const Value.absent(),
    this.isAdult = const Value.absent(),
    this.isEnabled = const Value.absent(),
    this.supportedFilters = const Value.absent(),
    this.isAvailable = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SourceDescriptorsCompanion.insert({
    required String sourceId,
    this.packageId = const Value.absent(),
    required String name,
    required String language,
    this.iconRef = const Value.absent(),
    this.isAdult = const Value.absent(),
    this.isEnabled = const Value.absent(),
    this.supportedFilters = const Value.absent(),
    this.isAvailable = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : sourceId = Value(sourceId),
       name = Value(name),
       language = Value(language);
  static Insertable<SourceDescriptor> custom({
    Expression<String>? sourceId,
    Expression<String>? packageId,
    Expression<String>? name,
    Expression<String>? language,
    Expression<String>? iconRef,
    Expression<bool>? isAdult,
    Expression<bool>? isEnabled,
    Expression<String>? supportedFilters,
    Expression<bool>? isAvailable,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (sourceId != null) 'source_id': sourceId,
      if (packageId != null) 'package_id': packageId,
      if (name != null) 'name': name,
      if (language != null) 'language': language,
      if (iconRef != null) 'icon_ref': iconRef,
      if (isAdult != null) 'is_adult': isAdult,
      if (isEnabled != null) 'is_enabled': isEnabled,
      if (supportedFilters != null) 'supported_filters': supportedFilters,
      if (isAvailable != null) 'is_available': isAvailable,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SourceDescriptorsCompanion copyWith({
    Value<String>? sourceId,
    Value<String?>? packageId,
    Value<String>? name,
    Value<String>? language,
    Value<String?>? iconRef,
    Value<bool>? isAdult,
    Value<bool>? isEnabled,
    Value<String>? supportedFilters,
    Value<bool>? isAvailable,
    Value<int>? rowid,
  }) {
    return SourceDescriptorsCompanion(
      sourceId: sourceId ?? this.sourceId,
      packageId: packageId ?? this.packageId,
      name: name ?? this.name,
      language: language ?? this.language,
      iconRef: iconRef ?? this.iconRef,
      isAdult: isAdult ?? this.isAdult,
      isEnabled: isEnabled ?? this.isEnabled,
      supportedFilters: supportedFilters ?? this.supportedFilters,
      isAvailable: isAvailable ?? this.isAvailable,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (sourceId.present) {
      map['source_id'] = Variable<String>(sourceId.value);
    }
    if (packageId.present) {
      map['package_id'] = Variable<String>(packageId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (language.present) {
      map['language'] = Variable<String>(language.value);
    }
    if (iconRef.present) {
      map['icon_ref'] = Variable<String>(iconRef.value);
    }
    if (isAdult.present) {
      map['is_adult'] = Variable<bool>(isAdult.value);
    }
    if (isEnabled.present) {
      map['is_enabled'] = Variable<bool>(isEnabled.value);
    }
    if (supportedFilters.present) {
      map['supported_filters'] = Variable<String>(supportedFilters.value);
    }
    if (isAvailable.present) {
      map['is_available'] = Variable<bool>(isAvailable.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SourceDescriptorsCompanion(')
          ..write('sourceId: $sourceId, ')
          ..write('packageId: $packageId, ')
          ..write('name: $name, ')
          ..write('language: $language, ')
          ..write('iconRef: $iconRef, ')
          ..write('isAdult: $isAdult, ')
          ..write('isEnabled: $isEnabled, ')
          ..write('supportedFilters: $supportedFilters, ')
          ..write('isAvailable: $isAvailable, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $RetiredSourceMappingsTable extends RetiredSourceMappings
    with TableInfo<$RetiredSourceMappingsTable, RetiredSourceMapping> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RetiredSourceMappingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _retiredSourceIdMeta = const VerificationMeta(
    'retiredSourceId',
  );
  @override
  late final GeneratedColumn<String> retiredSourceId = GeneratedColumn<String>(
    'retired_source_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _replacementSourceIdMeta =
      const VerificationMeta('replacementSourceId');
  @override
  late final GeneratedColumn<String> replacementSourceId =
      GeneratedColumn<String>(
        'replacement_source_id',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _packageIdMeta = const VerificationMeta(
    'packageId',
  );
  @override
  late final GeneratedColumn<String> packageId = GeneratedColumn<String>(
    'package_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _appliedAtMeta = const VerificationMeta(
    'appliedAt',
  );
  @override
  late final GeneratedColumn<DateTime> appliedAt = GeneratedColumn<DateTime>(
    'applied_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    retiredSourceId,
    replacementSourceId,
    packageId,
    appliedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'retired_source_mappings';
  @override
  VerificationContext validateIntegrity(
    Insertable<RetiredSourceMapping> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('retired_source_id')) {
      context.handle(
        _retiredSourceIdMeta,
        retiredSourceId.isAcceptableOrUnknown(
          data['retired_source_id']!,
          _retiredSourceIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_retiredSourceIdMeta);
    }
    if (data.containsKey('replacement_source_id')) {
      context.handle(
        _replacementSourceIdMeta,
        replacementSourceId.isAcceptableOrUnknown(
          data['replacement_source_id']!,
          _replacementSourceIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_replacementSourceIdMeta);
    }
    if (data.containsKey('package_id')) {
      context.handle(
        _packageIdMeta,
        packageId.isAcceptableOrUnknown(data['package_id']!, _packageIdMeta),
      );
    } else if (isInserting) {
      context.missing(_packageIdMeta);
    }
    if (data.containsKey('applied_at')) {
      context.handle(
        _appliedAtMeta,
        appliedAt.isAcceptableOrUnknown(data['applied_at']!, _appliedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {retiredSourceId};
  @override
  RetiredSourceMapping map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RetiredSourceMapping(
      retiredSourceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}retired_source_id'],
      )!,
      replacementSourceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}replacement_source_id'],
      )!,
      packageId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}package_id'],
      )!,
      appliedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}applied_at'],
      ),
    );
  }

  @override
  $RetiredSourceMappingsTable createAlias(String alias) {
    return $RetiredSourceMappingsTable(attachedDatabase, alias);
  }
}

class RetiredSourceMapping extends DataClass
    implements Insertable<RetiredSourceMapping> {
  final String retiredSourceId;
  final String replacementSourceId;
  final String packageId;

  /// Null until applied. Non-null is what makes "exactly once" (FR-011b)
  /// checkable rather than aspirational.
  final DateTime? appliedAt;
  const RetiredSourceMapping({
    required this.retiredSourceId,
    required this.replacementSourceId,
    required this.packageId,
    this.appliedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['retired_source_id'] = Variable<String>(retiredSourceId);
    map['replacement_source_id'] = Variable<String>(replacementSourceId);
    map['package_id'] = Variable<String>(packageId);
    if (!nullToAbsent || appliedAt != null) {
      map['applied_at'] = Variable<DateTime>(appliedAt);
    }
    return map;
  }

  RetiredSourceMappingsCompanion toCompanion(bool nullToAbsent) {
    return RetiredSourceMappingsCompanion(
      retiredSourceId: Value(retiredSourceId),
      replacementSourceId: Value(replacementSourceId),
      packageId: Value(packageId),
      appliedAt: appliedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(appliedAt),
    );
  }

  factory RetiredSourceMapping.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RetiredSourceMapping(
      retiredSourceId: serializer.fromJson<String>(json['retiredSourceId']),
      replacementSourceId: serializer.fromJson<String>(
        json['replacementSourceId'],
      ),
      packageId: serializer.fromJson<String>(json['packageId']),
      appliedAt: serializer.fromJson<DateTime?>(json['appliedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'retiredSourceId': serializer.toJson<String>(retiredSourceId),
      'replacementSourceId': serializer.toJson<String>(replacementSourceId),
      'packageId': serializer.toJson<String>(packageId),
      'appliedAt': serializer.toJson<DateTime?>(appliedAt),
    };
  }

  RetiredSourceMapping copyWith({
    String? retiredSourceId,
    String? replacementSourceId,
    String? packageId,
    Value<DateTime?> appliedAt = const Value.absent(),
  }) => RetiredSourceMapping(
    retiredSourceId: retiredSourceId ?? this.retiredSourceId,
    replacementSourceId: replacementSourceId ?? this.replacementSourceId,
    packageId: packageId ?? this.packageId,
    appliedAt: appliedAt.present ? appliedAt.value : this.appliedAt,
  );
  RetiredSourceMapping copyWithCompanion(RetiredSourceMappingsCompanion data) {
    return RetiredSourceMapping(
      retiredSourceId: data.retiredSourceId.present
          ? data.retiredSourceId.value
          : this.retiredSourceId,
      replacementSourceId: data.replacementSourceId.present
          ? data.replacementSourceId.value
          : this.replacementSourceId,
      packageId: data.packageId.present ? data.packageId.value : this.packageId,
      appliedAt: data.appliedAt.present ? data.appliedAt.value : this.appliedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RetiredSourceMapping(')
          ..write('retiredSourceId: $retiredSourceId, ')
          ..write('replacementSourceId: $replacementSourceId, ')
          ..write('packageId: $packageId, ')
          ..write('appliedAt: $appliedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(retiredSourceId, replacementSourceId, packageId, appliedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RetiredSourceMapping &&
          other.retiredSourceId == this.retiredSourceId &&
          other.replacementSourceId == this.replacementSourceId &&
          other.packageId == this.packageId &&
          other.appliedAt == this.appliedAt);
}

class RetiredSourceMappingsCompanion
    extends UpdateCompanion<RetiredSourceMapping> {
  final Value<String> retiredSourceId;
  final Value<String> replacementSourceId;
  final Value<String> packageId;
  final Value<DateTime?> appliedAt;
  final Value<int> rowid;
  const RetiredSourceMappingsCompanion({
    this.retiredSourceId = const Value.absent(),
    this.replacementSourceId = const Value.absent(),
    this.packageId = const Value.absent(),
    this.appliedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RetiredSourceMappingsCompanion.insert({
    required String retiredSourceId,
    required String replacementSourceId,
    required String packageId,
    this.appliedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : retiredSourceId = Value(retiredSourceId),
       replacementSourceId = Value(replacementSourceId),
       packageId = Value(packageId);
  static Insertable<RetiredSourceMapping> custom({
    Expression<String>? retiredSourceId,
    Expression<String>? replacementSourceId,
    Expression<String>? packageId,
    Expression<DateTime>? appliedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (retiredSourceId != null) 'retired_source_id': retiredSourceId,
      if (replacementSourceId != null)
        'replacement_source_id': replacementSourceId,
      if (packageId != null) 'package_id': packageId,
      if (appliedAt != null) 'applied_at': appliedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RetiredSourceMappingsCompanion copyWith({
    Value<String>? retiredSourceId,
    Value<String>? replacementSourceId,
    Value<String>? packageId,
    Value<DateTime?>? appliedAt,
    Value<int>? rowid,
  }) {
    return RetiredSourceMappingsCompanion(
      retiredSourceId: retiredSourceId ?? this.retiredSourceId,
      replacementSourceId: replacementSourceId ?? this.replacementSourceId,
      packageId: packageId ?? this.packageId,
      appliedAt: appliedAt ?? this.appliedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (retiredSourceId.present) {
      map['retired_source_id'] = Variable<String>(retiredSourceId.value);
    }
    if (replacementSourceId.present) {
      map['replacement_source_id'] = Variable<String>(
        replacementSourceId.value,
      );
    }
    if (packageId.present) {
      map['package_id'] = Variable<String>(packageId.value);
    }
    if (appliedAt.present) {
      map['applied_at'] = Variable<DateTime>(appliedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RetiredSourceMappingsCompanion(')
          ..write('retiredSourceId: $retiredSourceId, ')
          ..write('replacementSourceId: $replacementSourceId, ')
          ..write('packageId: $packageId, ')
          ..write('appliedAt: $appliedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SourcePreferencesTable extends SourcePreferences
    with TableInfo<$SourcePreferencesTable, SourcePreference> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SourcePreferencesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _sourceIdMeta = const VerificationMeta(
    'sourceId',
  );
  @override
  late final GeneratedColumn<String> sourceId = GeneratedColumn<String>(
    'source_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [sourceId, key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'source_preferences';
  @override
  VerificationContext validateIntegrity(
    Insertable<SourcePreference> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('source_id')) {
      context.handle(
        _sourceIdMeta,
        sourceId.isAcceptableOrUnknown(data['source_id']!, _sourceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceIdMeta);
    }
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {sourceId, key};
  @override
  SourcePreference map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SourcePreference(
      sourceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_id'],
      )!,
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  $SourcePreferencesTable createAlias(String alias) {
    return $SourcePreferencesTable(attachedDatabase, alias);
  }
}

class SourcePreference extends DataClass
    implements Insertable<SourcePreference> {
  final String sourceId;
  final String key;

  /// JSON-encoded, because the set of preference types is the source's to
  /// declare (FR-016).
  final String value;
  const SourcePreference({
    required this.sourceId,
    required this.key,
    required this.value,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['source_id'] = Variable<String>(sourceId);
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  SourcePreferencesCompanion toCompanion(bool nullToAbsent) {
    return SourcePreferencesCompanion(
      sourceId: Value(sourceId),
      key: Value(key),
      value: Value(value),
    );
  }

  factory SourcePreference.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SourcePreference(
      sourceId: serializer.fromJson<String>(json['sourceId']),
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'sourceId': serializer.toJson<String>(sourceId),
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
    };
  }

  SourcePreference copyWith({String? sourceId, String? key, String? value}) =>
      SourcePreference(
        sourceId: sourceId ?? this.sourceId,
        key: key ?? this.key,
        value: value ?? this.value,
      );
  SourcePreference copyWithCompanion(SourcePreferencesCompanion data) {
    return SourcePreference(
      sourceId: data.sourceId.present ? data.sourceId.value : this.sourceId,
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SourcePreference(')
          ..write('sourceId: $sourceId, ')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(sourceId, key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SourcePreference &&
          other.sourceId == this.sourceId &&
          other.key == this.key &&
          other.value == this.value);
}

class SourcePreferencesCompanion extends UpdateCompanion<SourcePreference> {
  final Value<String> sourceId;
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const SourcePreferencesCompanion({
    this.sourceId = const Value.absent(),
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SourcePreferencesCompanion.insert({
    required String sourceId,
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  }) : sourceId = Value(sourceId),
       key = Value(key),
       value = Value(value);
  static Insertable<SourcePreference> custom({
    Expression<String>? sourceId,
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (sourceId != null) 'source_id': sourceId,
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SourcePreferencesCompanion copyWith({
    Value<String>? sourceId,
    Value<String>? key,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return SourcePreferencesCompanion(
      sourceId: sourceId ?? this.sourceId,
      key: key ?? this.key,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (sourceId.present) {
      map['source_id'] = Variable<String>(sourceId.value);
    }
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SourcePreferencesCompanion(')
          ..write('sourceId: $sourceId, ')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $RateLimitPoliciesTable extends RateLimitPolicies
    with TableInfo<$RateLimitPoliciesTable, RateLimitPolicy> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RateLimitPoliciesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _sourceIdMeta = const VerificationMeta(
    'sourceId',
  );
  @override
  late final GeneratedColumn<String> sourceId = GeneratedColumn<String>(
    'source_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _requestKindMeta = const VerificationMeta(
    'requestKind',
  );
  @override
  late final GeneratedColumn<String> requestKind = GeneratedColumn<String>(
    'request_kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _maxInFlightMeta = const VerificationMeta(
    'maxInFlight',
  );
  @override
  late final GeneratedColumn<int> maxInFlight = GeneratedColumn<int>(
    'max_in_flight',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _maxPerSecondMeta = const VerificationMeta(
    'maxPerSecond',
  );
  @override
  late final GeneratedColumn<double> maxPerSecond = GeneratedColumn<double>(
    'max_per_second',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _originMeta = const VerificationMeta('origin');
  @override
  late final GeneratedColumn<String> origin = GeneratedColumn<String>(
    'origin',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('default'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    sourceId,
    requestKind,
    maxInFlight,
    maxPerSecond,
    origin,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'rate_limit_policies';
  @override
  VerificationContext validateIntegrity(
    Insertable<RateLimitPolicy> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('source_id')) {
      context.handle(
        _sourceIdMeta,
        sourceId.isAcceptableOrUnknown(data['source_id']!, _sourceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceIdMeta);
    }
    if (data.containsKey('request_kind')) {
      context.handle(
        _requestKindMeta,
        requestKind.isAcceptableOrUnknown(
          data['request_kind']!,
          _requestKindMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_requestKindMeta);
    }
    if (data.containsKey('max_in_flight')) {
      context.handle(
        _maxInFlightMeta,
        maxInFlight.isAcceptableOrUnknown(
          data['max_in_flight']!,
          _maxInFlightMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_maxInFlightMeta);
    }
    if (data.containsKey('max_per_second')) {
      context.handle(
        _maxPerSecondMeta,
        maxPerSecond.isAcceptableOrUnknown(
          data['max_per_second']!,
          _maxPerSecondMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_maxPerSecondMeta);
    }
    if (data.containsKey('origin')) {
      context.handle(
        _originMeta,
        origin.isAcceptableOrUnknown(data['origin']!, _originMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {sourceId, requestKind};
  @override
  RateLimitPolicy map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RateLimitPolicy(
      sourceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_id'],
      )!,
      requestKind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}request_kind'],
      )!,
      maxInFlight: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}max_in_flight'],
      )!,
      maxPerSecond: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}max_per_second'],
      )!,
      origin: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}origin'],
      )!,
    );
  }

  @override
  $RateLimitPoliciesTable createAlias(String alias) {
    return $RateLimitPoliciesTable(attachedDatabase, alias);
  }
}

class RateLimitPolicy extends DataClass implements Insertable<RateLimitPolicy> {
  final String sourceId;

  /// `metadata` or `pageImage` (FR-013a).
  final String requestKind;
  final int maxInFlight;
  final double maxPerSecond;

  /// `default`, `declared` or `clamped`. A clamp is recorded, never silent
  /// (FR-013b).
  final String origin;
  const RateLimitPolicy({
    required this.sourceId,
    required this.requestKind,
    required this.maxInFlight,
    required this.maxPerSecond,
    required this.origin,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['source_id'] = Variable<String>(sourceId);
    map['request_kind'] = Variable<String>(requestKind);
    map['max_in_flight'] = Variable<int>(maxInFlight);
    map['max_per_second'] = Variable<double>(maxPerSecond);
    map['origin'] = Variable<String>(origin);
    return map;
  }

  RateLimitPoliciesCompanion toCompanion(bool nullToAbsent) {
    return RateLimitPoliciesCompanion(
      sourceId: Value(sourceId),
      requestKind: Value(requestKind),
      maxInFlight: Value(maxInFlight),
      maxPerSecond: Value(maxPerSecond),
      origin: Value(origin),
    );
  }

  factory RateLimitPolicy.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RateLimitPolicy(
      sourceId: serializer.fromJson<String>(json['sourceId']),
      requestKind: serializer.fromJson<String>(json['requestKind']),
      maxInFlight: serializer.fromJson<int>(json['maxInFlight']),
      maxPerSecond: serializer.fromJson<double>(json['maxPerSecond']),
      origin: serializer.fromJson<String>(json['origin']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'sourceId': serializer.toJson<String>(sourceId),
      'requestKind': serializer.toJson<String>(requestKind),
      'maxInFlight': serializer.toJson<int>(maxInFlight),
      'maxPerSecond': serializer.toJson<double>(maxPerSecond),
      'origin': serializer.toJson<String>(origin),
    };
  }

  RateLimitPolicy copyWith({
    String? sourceId,
    String? requestKind,
    int? maxInFlight,
    double? maxPerSecond,
    String? origin,
  }) => RateLimitPolicy(
    sourceId: sourceId ?? this.sourceId,
    requestKind: requestKind ?? this.requestKind,
    maxInFlight: maxInFlight ?? this.maxInFlight,
    maxPerSecond: maxPerSecond ?? this.maxPerSecond,
    origin: origin ?? this.origin,
  );
  RateLimitPolicy copyWithCompanion(RateLimitPoliciesCompanion data) {
    return RateLimitPolicy(
      sourceId: data.sourceId.present ? data.sourceId.value : this.sourceId,
      requestKind: data.requestKind.present
          ? data.requestKind.value
          : this.requestKind,
      maxInFlight: data.maxInFlight.present
          ? data.maxInFlight.value
          : this.maxInFlight,
      maxPerSecond: data.maxPerSecond.present
          ? data.maxPerSecond.value
          : this.maxPerSecond,
      origin: data.origin.present ? data.origin.value : this.origin,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RateLimitPolicy(')
          ..write('sourceId: $sourceId, ')
          ..write('requestKind: $requestKind, ')
          ..write('maxInFlight: $maxInFlight, ')
          ..write('maxPerSecond: $maxPerSecond, ')
          ..write('origin: $origin')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(sourceId, requestKind, maxInFlight, maxPerSecond, origin);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RateLimitPolicy &&
          other.sourceId == this.sourceId &&
          other.requestKind == this.requestKind &&
          other.maxInFlight == this.maxInFlight &&
          other.maxPerSecond == this.maxPerSecond &&
          other.origin == this.origin);
}

class RateLimitPoliciesCompanion extends UpdateCompanion<RateLimitPolicy> {
  final Value<String> sourceId;
  final Value<String> requestKind;
  final Value<int> maxInFlight;
  final Value<double> maxPerSecond;
  final Value<String> origin;
  final Value<int> rowid;
  const RateLimitPoliciesCompanion({
    this.sourceId = const Value.absent(),
    this.requestKind = const Value.absent(),
    this.maxInFlight = const Value.absent(),
    this.maxPerSecond = const Value.absent(),
    this.origin = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RateLimitPoliciesCompanion.insert({
    required String sourceId,
    required String requestKind,
    required int maxInFlight,
    required double maxPerSecond,
    this.origin = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : sourceId = Value(sourceId),
       requestKind = Value(requestKind),
       maxInFlight = Value(maxInFlight),
       maxPerSecond = Value(maxPerSecond);
  static Insertable<RateLimitPolicy> custom({
    Expression<String>? sourceId,
    Expression<String>? requestKind,
    Expression<int>? maxInFlight,
    Expression<double>? maxPerSecond,
    Expression<String>? origin,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (sourceId != null) 'source_id': sourceId,
      if (requestKind != null) 'request_kind': requestKind,
      if (maxInFlight != null) 'max_in_flight': maxInFlight,
      if (maxPerSecond != null) 'max_per_second': maxPerSecond,
      if (origin != null) 'origin': origin,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RateLimitPoliciesCompanion copyWith({
    Value<String>? sourceId,
    Value<String>? requestKind,
    Value<int>? maxInFlight,
    Value<double>? maxPerSecond,
    Value<String>? origin,
    Value<int>? rowid,
  }) {
    return RateLimitPoliciesCompanion(
      sourceId: sourceId ?? this.sourceId,
      requestKind: requestKind ?? this.requestKind,
      maxInFlight: maxInFlight ?? this.maxInFlight,
      maxPerSecond: maxPerSecond ?? this.maxPerSecond,
      origin: origin ?? this.origin,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (sourceId.present) {
      map['source_id'] = Variable<String>(sourceId.value);
    }
    if (requestKind.present) {
      map['request_kind'] = Variable<String>(requestKind.value);
    }
    if (maxInFlight.present) {
      map['max_in_flight'] = Variable<int>(maxInFlight.value);
    }
    if (maxPerSecond.present) {
      map['max_per_second'] = Variable<double>(maxPerSecond.value);
    }
    if (origin.present) {
      map['origin'] = Variable<String>(origin.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RateLimitPoliciesCompanion(')
          ..write('sourceId: $sourceId, ')
          ..write('requestKind: $requestKind, ')
          ..write('maxInFlight: $maxInFlight, ')
          ..write('maxPerSecond: $maxPerSecond, ')
          ..write('origin: $origin, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedResponsesTable extends CachedResponses
    with TableInfo<$CachedResponsesTable, CachedResponse> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedResponsesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _sourceIdMeta = const VerificationMeta(
    'sourceId',
  );
  @override
  late final GeneratedColumn<String> sourceId = GeneratedColumn<String>(
    'source_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _requestKeyMeta = const VerificationMeta(
    'requestKey',
  );
  @override
  late final GeneratedColumn<String> requestKey = GeneratedColumn<String>(
    'request_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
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
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  @override
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _retrievedAtMeta = const VerificationMeta(
    'retrievedAt',
  );
  @override
  late final GeneratedColumn<DateTime> retrievedAt = GeneratedColumn<DateTime>(
    'retrieved_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _expiresAtMeta = const VerificationMeta(
    'expiresAt',
  );
  @override
  late final GeneratedColumn<DateTime> expiresAt = GeneratedColumn<DateTime>(
    'expires_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _retrievedUnderSessionMeta =
      const VerificationMeta('retrievedUnderSession');
  @override
  late final GeneratedColumn<bool> retrievedUnderSession =
      GeneratedColumn<bool>(
        'retrieved_under_session',
        aliasedName,
        false,
        type: DriftSqlType.bool,
        requiredDuringInsert: false,
        defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("retrieved_under_session" IN (0, 1))',
        ),
        defaultValue: const Constant(false),
      );
  @override
  List<GeneratedColumn> get $columns => [
    sourceId,
    requestKey,
    kind,
    payload,
    retrievedAt,
    expiresAt,
    retrievedUnderSession,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_responses';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedResponse> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('source_id')) {
      context.handle(
        _sourceIdMeta,
        sourceId.isAcceptableOrUnknown(data['source_id']!, _sourceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceIdMeta);
    }
    if (data.containsKey('request_key')) {
      context.handle(
        _requestKeyMeta,
        requestKey.isAcceptableOrUnknown(data['request_key']!, _requestKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_requestKeyMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    if (data.containsKey('retrieved_at')) {
      context.handle(
        _retrievedAtMeta,
        retrievedAt.isAcceptableOrUnknown(
          data['retrieved_at']!,
          _retrievedAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_retrievedAtMeta);
    }
    if (data.containsKey('expires_at')) {
      context.handle(
        _expiresAtMeta,
        expiresAt.isAcceptableOrUnknown(data['expires_at']!, _expiresAtMeta),
      );
    }
    if (data.containsKey('retrieved_under_session')) {
      context.handle(
        _retrievedUnderSessionMeta,
        retrievedUnderSession.isAcceptableOrUnknown(
          data['retrieved_under_session']!,
          _retrievedUnderSessionMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {sourceId, requestKey};
  @override
  CachedResponse map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedResponse(
      sourceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_id'],
      )!,
      requestKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}request_key'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      )!,
      retrievedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}retrieved_at'],
      )!,
      expiresAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}expires_at'],
      ),
      retrievedUnderSession: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}retrieved_under_session'],
      )!,
    );
  }

  @override
  $CachedResponsesTable createAlias(String alias) {
    return $CachedResponsesTable(attachedDatabase, alias);
  }
}

class CachedResponse extends DataClass implements Insertable<CachedResponse> {
  final String sourceId;
  final String requestKey;

  /// `listing`, `search`, `details`, `chapters` or `cover`. Drives expiry
  /// (FR-038).
  final String kind;
  final String payload;

  /// Shown to the user as staleness rather than hidden (FR-040).
  final DateTime retrievedAt;

  /// Null for covers, which do not expire.
  final DateTime? expiresAt;

  /// Signing out discards exactly these (FR-043).
  final bool retrievedUnderSession;
  const CachedResponse({
    required this.sourceId,
    required this.requestKey,
    required this.kind,
    required this.payload,
    required this.retrievedAt,
    this.expiresAt,
    required this.retrievedUnderSession,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['source_id'] = Variable<String>(sourceId);
    map['request_key'] = Variable<String>(requestKey);
    map['kind'] = Variable<String>(kind);
    map['payload'] = Variable<String>(payload);
    map['retrieved_at'] = Variable<DateTime>(retrievedAt);
    if (!nullToAbsent || expiresAt != null) {
      map['expires_at'] = Variable<DateTime>(expiresAt);
    }
    map['retrieved_under_session'] = Variable<bool>(retrievedUnderSession);
    return map;
  }

  CachedResponsesCompanion toCompanion(bool nullToAbsent) {
    return CachedResponsesCompanion(
      sourceId: Value(sourceId),
      requestKey: Value(requestKey),
      kind: Value(kind),
      payload: Value(payload),
      retrievedAt: Value(retrievedAt),
      expiresAt: expiresAt == null && nullToAbsent
          ? const Value.absent()
          : Value(expiresAt),
      retrievedUnderSession: Value(retrievedUnderSession),
    );
  }

  factory CachedResponse.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedResponse(
      sourceId: serializer.fromJson<String>(json['sourceId']),
      requestKey: serializer.fromJson<String>(json['requestKey']),
      kind: serializer.fromJson<String>(json['kind']),
      payload: serializer.fromJson<String>(json['payload']),
      retrievedAt: serializer.fromJson<DateTime>(json['retrievedAt']),
      expiresAt: serializer.fromJson<DateTime?>(json['expiresAt']),
      retrievedUnderSession: serializer.fromJson<bool>(
        json['retrievedUnderSession'],
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'sourceId': serializer.toJson<String>(sourceId),
      'requestKey': serializer.toJson<String>(requestKey),
      'kind': serializer.toJson<String>(kind),
      'payload': serializer.toJson<String>(payload),
      'retrievedAt': serializer.toJson<DateTime>(retrievedAt),
      'expiresAt': serializer.toJson<DateTime?>(expiresAt),
      'retrievedUnderSession': serializer.toJson<bool>(retrievedUnderSession),
    };
  }

  CachedResponse copyWith({
    String? sourceId,
    String? requestKey,
    String? kind,
    String? payload,
    DateTime? retrievedAt,
    Value<DateTime?> expiresAt = const Value.absent(),
    bool? retrievedUnderSession,
  }) => CachedResponse(
    sourceId: sourceId ?? this.sourceId,
    requestKey: requestKey ?? this.requestKey,
    kind: kind ?? this.kind,
    payload: payload ?? this.payload,
    retrievedAt: retrievedAt ?? this.retrievedAt,
    expiresAt: expiresAt.present ? expiresAt.value : this.expiresAt,
    retrievedUnderSession: retrievedUnderSession ?? this.retrievedUnderSession,
  );
  CachedResponse copyWithCompanion(CachedResponsesCompanion data) {
    return CachedResponse(
      sourceId: data.sourceId.present ? data.sourceId.value : this.sourceId,
      requestKey: data.requestKey.present
          ? data.requestKey.value
          : this.requestKey,
      kind: data.kind.present ? data.kind.value : this.kind,
      payload: data.payload.present ? data.payload.value : this.payload,
      retrievedAt: data.retrievedAt.present
          ? data.retrievedAt.value
          : this.retrievedAt,
      expiresAt: data.expiresAt.present ? data.expiresAt.value : this.expiresAt,
      retrievedUnderSession: data.retrievedUnderSession.present
          ? data.retrievedUnderSession.value
          : this.retrievedUnderSession,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedResponse(')
          ..write('sourceId: $sourceId, ')
          ..write('requestKey: $requestKey, ')
          ..write('kind: $kind, ')
          ..write('payload: $payload, ')
          ..write('retrievedAt: $retrievedAt, ')
          ..write('expiresAt: $expiresAt, ')
          ..write('retrievedUnderSession: $retrievedUnderSession')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    sourceId,
    requestKey,
    kind,
    payload,
    retrievedAt,
    expiresAt,
    retrievedUnderSession,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedResponse &&
          other.sourceId == this.sourceId &&
          other.requestKey == this.requestKey &&
          other.kind == this.kind &&
          other.payload == this.payload &&
          other.retrievedAt == this.retrievedAt &&
          other.expiresAt == this.expiresAt &&
          other.retrievedUnderSession == this.retrievedUnderSession);
}

class CachedResponsesCompanion extends UpdateCompanion<CachedResponse> {
  final Value<String> sourceId;
  final Value<String> requestKey;
  final Value<String> kind;
  final Value<String> payload;
  final Value<DateTime> retrievedAt;
  final Value<DateTime?> expiresAt;
  final Value<bool> retrievedUnderSession;
  final Value<int> rowid;
  const CachedResponsesCompanion({
    this.sourceId = const Value.absent(),
    this.requestKey = const Value.absent(),
    this.kind = const Value.absent(),
    this.payload = const Value.absent(),
    this.retrievedAt = const Value.absent(),
    this.expiresAt = const Value.absent(),
    this.retrievedUnderSession = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedResponsesCompanion.insert({
    required String sourceId,
    required String requestKey,
    required String kind,
    required String payload,
    required DateTime retrievedAt,
    this.expiresAt = const Value.absent(),
    this.retrievedUnderSession = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : sourceId = Value(sourceId),
       requestKey = Value(requestKey),
       kind = Value(kind),
       payload = Value(payload),
       retrievedAt = Value(retrievedAt);
  static Insertable<CachedResponse> custom({
    Expression<String>? sourceId,
    Expression<String>? requestKey,
    Expression<String>? kind,
    Expression<String>? payload,
    Expression<DateTime>? retrievedAt,
    Expression<DateTime>? expiresAt,
    Expression<bool>? retrievedUnderSession,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (sourceId != null) 'source_id': sourceId,
      if (requestKey != null) 'request_key': requestKey,
      if (kind != null) 'kind': kind,
      if (payload != null) 'payload': payload,
      if (retrievedAt != null) 'retrieved_at': retrievedAt,
      if (expiresAt != null) 'expires_at': expiresAt,
      if (retrievedUnderSession != null)
        'retrieved_under_session': retrievedUnderSession,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedResponsesCompanion copyWith({
    Value<String>? sourceId,
    Value<String>? requestKey,
    Value<String>? kind,
    Value<String>? payload,
    Value<DateTime>? retrievedAt,
    Value<DateTime?>? expiresAt,
    Value<bool>? retrievedUnderSession,
    Value<int>? rowid,
  }) {
    return CachedResponsesCompanion(
      sourceId: sourceId ?? this.sourceId,
      requestKey: requestKey ?? this.requestKey,
      kind: kind ?? this.kind,
      payload: payload ?? this.payload,
      retrievedAt: retrievedAt ?? this.retrievedAt,
      expiresAt: expiresAt ?? this.expiresAt,
      retrievedUnderSession:
          retrievedUnderSession ?? this.retrievedUnderSession,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (sourceId.present) {
      map['source_id'] = Variable<String>(sourceId.value);
    }
    if (requestKey.present) {
      map['request_key'] = Variable<String>(requestKey.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (retrievedAt.present) {
      map['retrieved_at'] = Variable<DateTime>(retrievedAt.value);
    }
    if (expiresAt.present) {
      map['expires_at'] = Variable<DateTime>(expiresAt.value);
    }
    if (retrievedUnderSession.present) {
      map['retrieved_under_session'] = Variable<bool>(
        retrievedUnderSession.value,
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedResponsesCompanion(')
          ..write('sourceId: $sourceId, ')
          ..write('requestKey: $requestKey, ')
          ..write('kind: $kind, ')
          ..write('payload: $payload, ')
          ..write('retrievedAt: $retrievedAt, ')
          ..write('expiresAt: $expiresAt, ')
          ..write('retrievedUnderSession: $retrievedUnderSession, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DeniedCapabilityEventsTable extends DeniedCapabilityEvents
    with TableInfo<$DeniedCapabilityEventsTable, DeniedCapabilityEvent> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DeniedCapabilityEventsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _packageIdMeta = const VerificationMeta(
    'packageId',
  );
  @override
  late final GeneratedColumn<String> packageId = GeneratedColumn<String>(
    'package_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _attemptMeta = const VerificationMeta(
    'attempt',
  );
  @override
  late final GeneratedColumn<String> attempt = GeneratedColumn<String>(
    'attempt',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _atMeta = const VerificationMeta('at');
  @override
  late final GeneratedColumn<DateTime> at = GeneratedColumn<DateTime>(
    'at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [id, packageId, attempt, at];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'denied_capability_events';
  @override
  VerificationContext validateIntegrity(
    Insertable<DeniedCapabilityEvent> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('package_id')) {
      context.handle(
        _packageIdMeta,
        packageId.isAcceptableOrUnknown(data['package_id']!, _packageIdMeta),
      );
    } else if (isInserting) {
      context.missing(_packageIdMeta);
    }
    if (data.containsKey('attempt')) {
      context.handle(
        _attemptMeta,
        attempt.isAcceptableOrUnknown(data['attempt']!, _attemptMeta),
      );
    } else if (isInserting) {
      context.missing(_attemptMeta);
    }
    if (data.containsKey('at')) {
      context.handle(_atMeta, at.isAcceptableOrUnknown(data['at']!, _atMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DeniedCapabilityEvent map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DeniedCapabilityEvent(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      packageId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}package_id'],
      )!,
      attempt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}attempt'],
      )!,
      at: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}at'],
      )!,
    );
  }

  @override
  $DeniedCapabilityEventsTable createAlias(String alias) {
    return $DeniedCapabilityEventsTable(attachedDatabase, alias);
  }
}

class DeniedCapabilityEvent extends DataClass
    implements Insertable<DeniedCapabilityEvent> {
  final int id;
  final String packageId;

  /// What was attempted, in terms the user can read (FR-024). Also records
  /// rate-limit clamps (FR-013b).
  final String attempt;
  final DateTime at;
  const DeniedCapabilityEvent({
    required this.id,
    required this.packageId,
    required this.attempt,
    required this.at,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['package_id'] = Variable<String>(packageId);
    map['attempt'] = Variable<String>(attempt);
    map['at'] = Variable<DateTime>(at);
    return map;
  }

  DeniedCapabilityEventsCompanion toCompanion(bool nullToAbsent) {
    return DeniedCapabilityEventsCompanion(
      id: Value(id),
      packageId: Value(packageId),
      attempt: Value(attempt),
      at: Value(at),
    );
  }

  factory DeniedCapabilityEvent.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DeniedCapabilityEvent(
      id: serializer.fromJson<int>(json['id']),
      packageId: serializer.fromJson<String>(json['packageId']),
      attempt: serializer.fromJson<String>(json['attempt']),
      at: serializer.fromJson<DateTime>(json['at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'packageId': serializer.toJson<String>(packageId),
      'attempt': serializer.toJson<String>(attempt),
      'at': serializer.toJson<DateTime>(at),
    };
  }

  DeniedCapabilityEvent copyWith({
    int? id,
    String? packageId,
    String? attempt,
    DateTime? at,
  }) => DeniedCapabilityEvent(
    id: id ?? this.id,
    packageId: packageId ?? this.packageId,
    attempt: attempt ?? this.attempt,
    at: at ?? this.at,
  );
  DeniedCapabilityEvent copyWithCompanion(
    DeniedCapabilityEventsCompanion data,
  ) {
    return DeniedCapabilityEvent(
      id: data.id.present ? data.id.value : this.id,
      packageId: data.packageId.present ? data.packageId.value : this.packageId,
      attempt: data.attempt.present ? data.attempt.value : this.attempt,
      at: data.at.present ? data.at.value : this.at,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DeniedCapabilityEvent(')
          ..write('id: $id, ')
          ..write('packageId: $packageId, ')
          ..write('attempt: $attempt, ')
          ..write('at: $at')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, packageId, attempt, at);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DeniedCapabilityEvent &&
          other.id == this.id &&
          other.packageId == this.packageId &&
          other.attempt == this.attempt &&
          other.at == this.at);
}

class DeniedCapabilityEventsCompanion
    extends UpdateCompanion<DeniedCapabilityEvent> {
  final Value<int> id;
  final Value<String> packageId;
  final Value<String> attempt;
  final Value<DateTime> at;
  const DeniedCapabilityEventsCompanion({
    this.id = const Value.absent(),
    this.packageId = const Value.absent(),
    this.attempt = const Value.absent(),
    this.at = const Value.absent(),
  });
  DeniedCapabilityEventsCompanion.insert({
    this.id = const Value.absent(),
    required String packageId,
    required String attempt,
    this.at = const Value.absent(),
  }) : packageId = Value(packageId),
       attempt = Value(attempt);
  static Insertable<DeniedCapabilityEvent> custom({
    Expression<int>? id,
    Expression<String>? packageId,
    Expression<String>? attempt,
    Expression<DateTime>? at,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (packageId != null) 'package_id': packageId,
      if (attempt != null) 'attempt': attempt,
      if (at != null) 'at': at,
    });
  }

  DeniedCapabilityEventsCompanion copyWith({
    Value<int>? id,
    Value<String>? packageId,
    Value<String>? attempt,
    Value<DateTime>? at,
  }) {
    return DeniedCapabilityEventsCompanion(
      id: id ?? this.id,
      packageId: packageId ?? this.packageId,
      attempt: attempt ?? this.attempt,
      at: at ?? this.at,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (packageId.present) {
      map['package_id'] = Variable<String>(packageId.value);
    }
    if (attempt.present) {
      map['attempt'] = Variable<String>(attempt.value);
    }
    if (at.present) {
      map['at'] = Variable<DateTime>(at.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DeniedCapabilityEventsCompanion(')
          ..write('id: $id, ')
          ..write('packageId: $packageId, ')
          ..write('attempt: $attempt, ')
          ..write('at: $at')
          ..write(')'))
        .toString();
  }
}

class $AppSettingsTable extends AppSettings
    with TableInfo<$AppSettingsTable, AppSetting> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AppSettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'app_settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<AppSetting> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  AppSetting map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AppSetting(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  $AppSettingsTable createAlias(String alias) {
    return $AppSettingsTable(attachedDatabase, alias);
  }
}

class AppSetting extends DataClass implements Insertable<AppSetting> {
  final String key;
  final String value;
  const AppSetting({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  AppSettingsCompanion toCompanion(bool nullToAbsent) {
    return AppSettingsCompanion(key: Value(key), value: Value(value));
  }

  factory AppSetting.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AppSetting(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
    };
  }

  AppSetting copyWith({String? key, String? value}) =>
      AppSetting(key: key ?? this.key, value: value ?? this.value);
  AppSetting copyWithCompanion(AppSettingsCompanion data) {
    return AppSetting(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AppSetting(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AppSetting &&
          other.key == this.key &&
          other.value == this.value);
}

class AppSettingsCompanion extends UpdateCompanion<AppSetting> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const AppSettingsCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AppSettingsCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<AppSetting> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AppSettingsCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return AppSettingsCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AppSettingsCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ReadingPositionsTable extends ReadingPositions
    with TableInfo<$ReadingPositionsTable, ReadingPositionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReadingPositionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _sourceIdMeta = const VerificationMeta(
    'sourceId',
  );
  @override
  late final GeneratedColumn<String> sourceId = GeneratedColumn<String>(
    'source_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleIdMeta = const VerificationMeta(
    'titleId',
  );
  @override
  late final GeneratedColumn<String> titleId = GeneratedColumn<String>(
    'title_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _chapterIdMeta = const VerificationMeta(
    'chapterId',
  );
  @override
  late final GeneratedColumn<String> chapterId = GeneratedColumn<String>(
    'chapter_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pageMeta = const VerificationMeta('page');
  @override
  late final GeneratedColumn<int> page = GeneratedColumn<int>(
    'page',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _pageCountMeta = const VerificationMeta(
    'pageCount',
  );
  @override
  late final GeneratedColumn<int> pageCount = GeneratedColumn<int>(
    'page_count',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _finishedMeta = const VerificationMeta(
    'finished',
  );
  @override
  late final GeneratedColumn<bool> finished = GeneratedColumn<bool>(
    'finished',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("finished" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _chapterLabelMeta = const VerificationMeta(
    'chapterLabel',
  );
  @override
  late final GeneratedColumn<String> chapterLabel = GeneratedColumn<String>(
    'chapter_label',
    aliasedName,
    true,
    type: DriftSqlType.string,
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
  @override
  List<GeneratedColumn> get $columns => [
    sourceId,
    titleId,
    chapterId,
    page,
    pageCount,
    finished,
    chapterLabel,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'reading_positions';
  @override
  VerificationContext validateIntegrity(
    Insertable<ReadingPositionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('source_id')) {
      context.handle(
        _sourceIdMeta,
        sourceId.isAcceptableOrUnknown(data['source_id']!, _sourceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceIdMeta);
    }
    if (data.containsKey('title_id')) {
      context.handle(
        _titleIdMeta,
        titleId.isAcceptableOrUnknown(data['title_id']!, _titleIdMeta),
      );
    } else if (isInserting) {
      context.missing(_titleIdMeta);
    }
    if (data.containsKey('chapter_id')) {
      context.handle(
        _chapterIdMeta,
        chapterId.isAcceptableOrUnknown(data['chapter_id']!, _chapterIdMeta),
      );
    } else if (isInserting) {
      context.missing(_chapterIdMeta);
    }
    if (data.containsKey('page')) {
      context.handle(
        _pageMeta,
        page.isAcceptableOrUnknown(data['page']!, _pageMeta),
      );
    }
    if (data.containsKey('page_count')) {
      context.handle(
        _pageCountMeta,
        pageCount.isAcceptableOrUnknown(data['page_count']!, _pageCountMeta),
      );
    }
    if (data.containsKey('finished')) {
      context.handle(
        _finishedMeta,
        finished.isAcceptableOrUnknown(data['finished']!, _finishedMeta),
      );
    }
    if (data.containsKey('chapter_label')) {
      context.handle(
        _chapterLabelMeta,
        chapterLabel.isAcceptableOrUnknown(
          data['chapter_label']!,
          _chapterLabelMeta,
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
  Set<GeneratedColumn> get $primaryKey => {sourceId, titleId, chapterId};
  @override
  ReadingPositionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReadingPositionRow(
      sourceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_id'],
      )!,
      titleId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title_id'],
      )!,
      chapterId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}chapter_id'],
      )!,
      page: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}page'],
      )!,
      pageCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}page_count'],
      ),
      finished: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}finished'],
      )!,
      chapterLabel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}chapter_label'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $ReadingPositionsTable createAlias(String alias) {
    return $ReadingPositionsTable(attachedDatabase, alias);
  }
}

class ReadingPositionRow extends DataClass
    implements Insertable<ReadingPositionRow> {
  final String sourceId;
  final String titleId;
  final String chapterId;

  /// Zero-based index into the page list as the source returned it. Never
  /// a chapter number and never a page label.
  final int page;

  /// How many pages the chapter had when last read. Null for a chapter
  /// marked read by finishing a later one, which nobody has opened.
  final int? pageCount;
  final bool finished;

  /// The chapter as the chapter list names it, so Continue reading can say
  /// which chapter without asking the source (v4). Null for rows written
  /// before v4 and for chapters marked read by finishing a later one.
  final String? chapterLabel;
  final DateTime updatedAt;
  const ReadingPositionRow({
    required this.sourceId,
    required this.titleId,
    required this.chapterId,
    required this.page,
    this.pageCount,
    required this.finished,
    this.chapterLabel,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['source_id'] = Variable<String>(sourceId);
    map['title_id'] = Variable<String>(titleId);
    map['chapter_id'] = Variable<String>(chapterId);
    map['page'] = Variable<int>(page);
    if (!nullToAbsent || pageCount != null) {
      map['page_count'] = Variable<int>(pageCount);
    }
    map['finished'] = Variable<bool>(finished);
    if (!nullToAbsent || chapterLabel != null) {
      map['chapter_label'] = Variable<String>(chapterLabel);
    }
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  ReadingPositionsCompanion toCompanion(bool nullToAbsent) {
    return ReadingPositionsCompanion(
      sourceId: Value(sourceId),
      titleId: Value(titleId),
      chapterId: Value(chapterId),
      page: Value(page),
      pageCount: pageCount == null && nullToAbsent
          ? const Value.absent()
          : Value(pageCount),
      finished: Value(finished),
      chapterLabel: chapterLabel == null && nullToAbsent
          ? const Value.absent()
          : Value(chapterLabel),
      updatedAt: Value(updatedAt),
    );
  }

  factory ReadingPositionRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReadingPositionRow(
      sourceId: serializer.fromJson<String>(json['sourceId']),
      titleId: serializer.fromJson<String>(json['titleId']),
      chapterId: serializer.fromJson<String>(json['chapterId']),
      page: serializer.fromJson<int>(json['page']),
      pageCount: serializer.fromJson<int?>(json['pageCount']),
      finished: serializer.fromJson<bool>(json['finished']),
      chapterLabel: serializer.fromJson<String?>(json['chapterLabel']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'sourceId': serializer.toJson<String>(sourceId),
      'titleId': serializer.toJson<String>(titleId),
      'chapterId': serializer.toJson<String>(chapterId),
      'page': serializer.toJson<int>(page),
      'pageCount': serializer.toJson<int?>(pageCount),
      'finished': serializer.toJson<bool>(finished),
      'chapterLabel': serializer.toJson<String?>(chapterLabel),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  ReadingPositionRow copyWith({
    String? sourceId,
    String? titleId,
    String? chapterId,
    int? page,
    Value<int?> pageCount = const Value.absent(),
    bool? finished,
    Value<String?> chapterLabel = const Value.absent(),
    DateTime? updatedAt,
  }) => ReadingPositionRow(
    sourceId: sourceId ?? this.sourceId,
    titleId: titleId ?? this.titleId,
    chapterId: chapterId ?? this.chapterId,
    page: page ?? this.page,
    pageCount: pageCount.present ? pageCount.value : this.pageCount,
    finished: finished ?? this.finished,
    chapterLabel: chapterLabel.present ? chapterLabel.value : this.chapterLabel,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  ReadingPositionRow copyWithCompanion(ReadingPositionsCompanion data) {
    return ReadingPositionRow(
      sourceId: data.sourceId.present ? data.sourceId.value : this.sourceId,
      titleId: data.titleId.present ? data.titleId.value : this.titleId,
      chapterId: data.chapterId.present ? data.chapterId.value : this.chapterId,
      page: data.page.present ? data.page.value : this.page,
      pageCount: data.pageCount.present ? data.pageCount.value : this.pageCount,
      finished: data.finished.present ? data.finished.value : this.finished,
      chapterLabel: data.chapterLabel.present
          ? data.chapterLabel.value
          : this.chapterLabel,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReadingPositionRow(')
          ..write('sourceId: $sourceId, ')
          ..write('titleId: $titleId, ')
          ..write('chapterId: $chapterId, ')
          ..write('page: $page, ')
          ..write('pageCount: $pageCount, ')
          ..write('finished: $finished, ')
          ..write('chapterLabel: $chapterLabel, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    sourceId,
    titleId,
    chapterId,
    page,
    pageCount,
    finished,
    chapterLabel,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReadingPositionRow &&
          other.sourceId == this.sourceId &&
          other.titleId == this.titleId &&
          other.chapterId == this.chapterId &&
          other.page == this.page &&
          other.pageCount == this.pageCount &&
          other.finished == this.finished &&
          other.chapterLabel == this.chapterLabel &&
          other.updatedAt == this.updatedAt);
}

class ReadingPositionsCompanion extends UpdateCompanion<ReadingPositionRow> {
  final Value<String> sourceId;
  final Value<String> titleId;
  final Value<String> chapterId;
  final Value<int> page;
  final Value<int?> pageCount;
  final Value<bool> finished;
  final Value<String?> chapterLabel;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const ReadingPositionsCompanion({
    this.sourceId = const Value.absent(),
    this.titleId = const Value.absent(),
    this.chapterId = const Value.absent(),
    this.page = const Value.absent(),
    this.pageCount = const Value.absent(),
    this.finished = const Value.absent(),
    this.chapterLabel = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ReadingPositionsCompanion.insert({
    required String sourceId,
    required String titleId,
    required String chapterId,
    this.page = const Value.absent(),
    this.pageCount = const Value.absent(),
    this.finished = const Value.absent(),
    this.chapterLabel = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : sourceId = Value(sourceId),
       titleId = Value(titleId),
       chapterId = Value(chapterId);
  static Insertable<ReadingPositionRow> custom({
    Expression<String>? sourceId,
    Expression<String>? titleId,
    Expression<String>? chapterId,
    Expression<int>? page,
    Expression<int>? pageCount,
    Expression<bool>? finished,
    Expression<String>? chapterLabel,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (sourceId != null) 'source_id': sourceId,
      if (titleId != null) 'title_id': titleId,
      if (chapterId != null) 'chapter_id': chapterId,
      if (page != null) 'page': page,
      if (pageCount != null) 'page_count': pageCount,
      if (finished != null) 'finished': finished,
      if (chapterLabel != null) 'chapter_label': chapterLabel,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ReadingPositionsCompanion copyWith({
    Value<String>? sourceId,
    Value<String>? titleId,
    Value<String>? chapterId,
    Value<int>? page,
    Value<int?>? pageCount,
    Value<bool>? finished,
    Value<String?>? chapterLabel,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return ReadingPositionsCompanion(
      sourceId: sourceId ?? this.sourceId,
      titleId: titleId ?? this.titleId,
      chapterId: chapterId ?? this.chapterId,
      page: page ?? this.page,
      pageCount: pageCount ?? this.pageCount,
      finished: finished ?? this.finished,
      chapterLabel: chapterLabel ?? this.chapterLabel,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (sourceId.present) {
      map['source_id'] = Variable<String>(sourceId.value);
    }
    if (titleId.present) {
      map['title_id'] = Variable<String>(titleId.value);
    }
    if (chapterId.present) {
      map['chapter_id'] = Variable<String>(chapterId.value);
    }
    if (page.present) {
      map['page'] = Variable<int>(page.value);
    }
    if (pageCount.present) {
      map['page_count'] = Variable<int>(pageCount.value);
    }
    if (finished.present) {
      map['finished'] = Variable<bool>(finished.value);
    }
    if (chapterLabel.present) {
      map['chapter_label'] = Variable<String>(chapterLabel.value);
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
    return (StringBuffer('ReadingPositionsCompanion(')
          ..write('sourceId: $sourceId, ')
          ..write('titleId: $titleId, ')
          ..write('chapterId: $chapterId, ')
          ..write('page: $page, ')
          ..write('pageCount: $pageCount, ')
          ..write('finished: $finished, ')
          ..write('chapterLabel: $chapterLabel, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ReadingPreferencesTable extends ReadingPreferences
    with TableInfo<$ReadingPreferencesTable, ReadingPreferenceRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReadingPreferencesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _sourceIdMeta = const VerificationMeta(
    'sourceId',
  );
  @override
  late final GeneratedColumn<String> sourceId = GeneratedColumn<String>(
    'source_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleIdMeta = const VerificationMeta(
    'titleId',
  );
  @override
  late final GeneratedColumn<String> titleId = GeneratedColumn<String>(
    'title_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _modeMeta = const VerificationMeta('mode');
  @override
  late final GeneratedColumn<String> mode = GeneratedColumn<String>(
    'mode',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _directionMeta = const VerificationMeta(
    'direction',
  );
  @override
  late final GeneratedColumn<String> direction = GeneratedColumn<String>(
    'direction',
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
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    sourceId,
    titleId,
    mode,
    direction,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'reading_preferences';
  @override
  VerificationContext validateIntegrity(
    Insertable<ReadingPreferenceRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('source_id')) {
      context.handle(
        _sourceIdMeta,
        sourceId.isAcceptableOrUnknown(data['source_id']!, _sourceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceIdMeta);
    }
    if (data.containsKey('title_id')) {
      context.handle(
        _titleIdMeta,
        titleId.isAcceptableOrUnknown(data['title_id']!, _titleIdMeta),
      );
    } else if (isInserting) {
      context.missing(_titleIdMeta);
    }
    if (data.containsKey('mode')) {
      context.handle(
        _modeMeta,
        mode.isAcceptableOrUnknown(data['mode']!, _modeMeta),
      );
    } else if (isInserting) {
      context.missing(_modeMeta);
    }
    if (data.containsKey('direction')) {
      context.handle(
        _directionMeta,
        direction.isAcceptableOrUnknown(data['direction']!, _directionMeta),
      );
    } else if (isInserting) {
      context.missing(_directionMeta);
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
  Set<GeneratedColumn> get $primaryKey => {sourceId, titleId};
  @override
  ReadingPreferenceRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReadingPreferenceRow(
      sourceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_id'],
      )!,
      titleId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title_id'],
      )!,
      mode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mode'],
      )!,
      direction: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}direction'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $ReadingPreferencesTable createAlias(String alias) {
    return $ReadingPreferencesTable(attachedDatabase, alias);
  }
}

class ReadingPreferenceRow extends DataClass
    implements Insertable<ReadingPreferenceRow> {
  final String sourceId;
  final String titleId;

  /// `paged` or `continuous`. Stored as text rather than an index so a
  /// reordering of the enum cannot silently change what a reader chose.
  final String mode;

  /// `rightToLeft` or `leftToRight`. Meaningless in continuous mode and
  /// stored anyway, so switching back restores what was chosen.
  final String direction;
  final DateTime updatedAt;
  const ReadingPreferenceRow({
    required this.sourceId,
    required this.titleId,
    required this.mode,
    required this.direction,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['source_id'] = Variable<String>(sourceId);
    map['title_id'] = Variable<String>(titleId);
    map['mode'] = Variable<String>(mode);
    map['direction'] = Variable<String>(direction);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  ReadingPreferencesCompanion toCompanion(bool nullToAbsent) {
    return ReadingPreferencesCompanion(
      sourceId: Value(sourceId),
      titleId: Value(titleId),
      mode: Value(mode),
      direction: Value(direction),
      updatedAt: Value(updatedAt),
    );
  }

  factory ReadingPreferenceRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReadingPreferenceRow(
      sourceId: serializer.fromJson<String>(json['sourceId']),
      titleId: serializer.fromJson<String>(json['titleId']),
      mode: serializer.fromJson<String>(json['mode']),
      direction: serializer.fromJson<String>(json['direction']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'sourceId': serializer.toJson<String>(sourceId),
      'titleId': serializer.toJson<String>(titleId),
      'mode': serializer.toJson<String>(mode),
      'direction': serializer.toJson<String>(direction),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  ReadingPreferenceRow copyWith({
    String? sourceId,
    String? titleId,
    String? mode,
    String? direction,
    DateTime? updatedAt,
  }) => ReadingPreferenceRow(
    sourceId: sourceId ?? this.sourceId,
    titleId: titleId ?? this.titleId,
    mode: mode ?? this.mode,
    direction: direction ?? this.direction,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  ReadingPreferenceRow copyWithCompanion(ReadingPreferencesCompanion data) {
    return ReadingPreferenceRow(
      sourceId: data.sourceId.present ? data.sourceId.value : this.sourceId,
      titleId: data.titleId.present ? data.titleId.value : this.titleId,
      mode: data.mode.present ? data.mode.value : this.mode,
      direction: data.direction.present ? data.direction.value : this.direction,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReadingPreferenceRow(')
          ..write('sourceId: $sourceId, ')
          ..write('titleId: $titleId, ')
          ..write('mode: $mode, ')
          ..write('direction: $direction, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(sourceId, titleId, mode, direction, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReadingPreferenceRow &&
          other.sourceId == this.sourceId &&
          other.titleId == this.titleId &&
          other.mode == this.mode &&
          other.direction == this.direction &&
          other.updatedAt == this.updatedAt);
}

class ReadingPreferencesCompanion
    extends UpdateCompanion<ReadingPreferenceRow> {
  final Value<String> sourceId;
  final Value<String> titleId;
  final Value<String> mode;
  final Value<String> direction;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const ReadingPreferencesCompanion({
    this.sourceId = const Value.absent(),
    this.titleId = const Value.absent(),
    this.mode = const Value.absent(),
    this.direction = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ReadingPreferencesCompanion.insert({
    required String sourceId,
    required String titleId,
    required String mode,
    required String direction,
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : sourceId = Value(sourceId),
       titleId = Value(titleId),
       mode = Value(mode),
       direction = Value(direction);
  static Insertable<ReadingPreferenceRow> custom({
    Expression<String>? sourceId,
    Expression<String>? titleId,
    Expression<String>? mode,
    Expression<String>? direction,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (sourceId != null) 'source_id': sourceId,
      if (titleId != null) 'title_id': titleId,
      if (mode != null) 'mode': mode,
      if (direction != null) 'direction': direction,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ReadingPreferencesCompanion copyWith({
    Value<String>? sourceId,
    Value<String>? titleId,
    Value<String>? mode,
    Value<String>? direction,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return ReadingPreferencesCompanion(
      sourceId: sourceId ?? this.sourceId,
      titleId: titleId ?? this.titleId,
      mode: mode ?? this.mode,
      direction: direction ?? this.direction,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (sourceId.present) {
      map['source_id'] = Variable<String>(sourceId.value);
    }
    if (titleId.present) {
      map['title_id'] = Variable<String>(titleId.value);
    }
    if (mode.present) {
      map['mode'] = Variable<String>(mode.value);
    }
    if (direction.present) {
      map['direction'] = Variable<String>(direction.value);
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
    return (StringBuffer('ReadingPreferencesCompanion(')
          ..write('sourceId: $sourceId, ')
          ..write('titleId: $titleId, ')
          ..write('mode: $mode, ')
          ..write('direction: $direction, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TitleSnapshotsTable extends TitleSnapshots
    with TableInfo<$TitleSnapshotsTable, TitleSnapshotRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TitleSnapshotsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _sourceIdMeta = const VerificationMeta(
    'sourceId',
  );
  @override
  late final GeneratedColumn<String> sourceId = GeneratedColumn<String>(
    'source_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleIdMeta = const VerificationMeta(
    'titleId',
  );
  @override
  late final GeneratedColumn<String> titleId = GeneratedColumn<String>(
    'title_id',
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
  static const VerificationMeta _coverRefMeta = const VerificationMeta(
    'coverRef',
  );
  @override
  late final GeneratedColumn<String> coverRef = GeneratedColumn<String>(
    'cover_ref',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _nextChapterIdMeta = const VerificationMeta(
    'nextChapterId',
  );
  @override
  late final GeneratedColumn<String> nextChapterId = GeneratedColumn<String>(
    'next_chapter_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _nextChapterLabelMeta = const VerificationMeta(
    'nextChapterLabel',
  );
  @override
  late final GeneratedColumn<String> nextChapterLabel = GeneratedColumn<String>(
    'next_chapter_label',
    aliasedName,
    true,
    type: DriftSqlType.string,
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
  @override
  List<GeneratedColumn> get $columns => [
    sourceId,
    titleId,
    name,
    coverRef,
    nextChapterId,
    nextChapterLabel,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'title_snapshots';
  @override
  VerificationContext validateIntegrity(
    Insertable<TitleSnapshotRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('source_id')) {
      context.handle(
        _sourceIdMeta,
        sourceId.isAcceptableOrUnknown(data['source_id']!, _sourceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceIdMeta);
    }
    if (data.containsKey('title_id')) {
      context.handle(
        _titleIdMeta,
        titleId.isAcceptableOrUnknown(data['title_id']!, _titleIdMeta),
      );
    } else if (isInserting) {
      context.missing(_titleIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('cover_ref')) {
      context.handle(
        _coverRefMeta,
        coverRef.isAcceptableOrUnknown(data['cover_ref']!, _coverRefMeta),
      );
    }
    if (data.containsKey('next_chapter_id')) {
      context.handle(
        _nextChapterIdMeta,
        nextChapterId.isAcceptableOrUnknown(
          data['next_chapter_id']!,
          _nextChapterIdMeta,
        ),
      );
    }
    if (data.containsKey('next_chapter_label')) {
      context.handle(
        _nextChapterLabelMeta,
        nextChapterLabel.isAcceptableOrUnknown(
          data['next_chapter_label']!,
          _nextChapterLabelMeta,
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
  Set<GeneratedColumn> get $primaryKey => {sourceId, titleId};
  @override
  TitleSnapshotRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TitleSnapshotRow(
      sourceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_id'],
      )!,
      titleId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      coverRef: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cover_ref'],
      ),
      nextChapterId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}next_chapter_id'],
      ),
      nextChapterLabel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}next_chapter_label'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $TitleSnapshotsTable createAlias(String alias) {
    return $TitleSnapshotsTable(attachedDatabase, alias);
  }
}

class TitleSnapshotRow extends DataClass
    implements Insertable<TitleSnapshotRow> {
  final String sourceId;
  final String titleId;
  final String name;
  final String? coverRef;

  /// Set when a chapter is finished and the sequence has a next one;
  /// cleared when that chapter is opened.
  final String? nextChapterId;
  final String? nextChapterLabel;
  final DateTime updatedAt;
  const TitleSnapshotRow({
    required this.sourceId,
    required this.titleId,
    required this.name,
    this.coverRef,
    this.nextChapterId,
    this.nextChapterLabel,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['source_id'] = Variable<String>(sourceId);
    map['title_id'] = Variable<String>(titleId);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || coverRef != null) {
      map['cover_ref'] = Variable<String>(coverRef);
    }
    if (!nullToAbsent || nextChapterId != null) {
      map['next_chapter_id'] = Variable<String>(nextChapterId);
    }
    if (!nullToAbsent || nextChapterLabel != null) {
      map['next_chapter_label'] = Variable<String>(nextChapterLabel);
    }
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  TitleSnapshotsCompanion toCompanion(bool nullToAbsent) {
    return TitleSnapshotsCompanion(
      sourceId: Value(sourceId),
      titleId: Value(titleId),
      name: Value(name),
      coverRef: coverRef == null && nullToAbsent
          ? const Value.absent()
          : Value(coverRef),
      nextChapterId: nextChapterId == null && nullToAbsent
          ? const Value.absent()
          : Value(nextChapterId),
      nextChapterLabel: nextChapterLabel == null && nullToAbsent
          ? const Value.absent()
          : Value(nextChapterLabel),
      updatedAt: Value(updatedAt),
    );
  }

  factory TitleSnapshotRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TitleSnapshotRow(
      sourceId: serializer.fromJson<String>(json['sourceId']),
      titleId: serializer.fromJson<String>(json['titleId']),
      name: serializer.fromJson<String>(json['name']),
      coverRef: serializer.fromJson<String?>(json['coverRef']),
      nextChapterId: serializer.fromJson<String?>(json['nextChapterId']),
      nextChapterLabel: serializer.fromJson<String?>(json['nextChapterLabel']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'sourceId': serializer.toJson<String>(sourceId),
      'titleId': serializer.toJson<String>(titleId),
      'name': serializer.toJson<String>(name),
      'coverRef': serializer.toJson<String?>(coverRef),
      'nextChapterId': serializer.toJson<String?>(nextChapterId),
      'nextChapterLabel': serializer.toJson<String?>(nextChapterLabel),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  TitleSnapshotRow copyWith({
    String? sourceId,
    String? titleId,
    String? name,
    Value<String?> coverRef = const Value.absent(),
    Value<String?> nextChapterId = const Value.absent(),
    Value<String?> nextChapterLabel = const Value.absent(),
    DateTime? updatedAt,
  }) => TitleSnapshotRow(
    sourceId: sourceId ?? this.sourceId,
    titleId: titleId ?? this.titleId,
    name: name ?? this.name,
    coverRef: coverRef.present ? coverRef.value : this.coverRef,
    nextChapterId: nextChapterId.present
        ? nextChapterId.value
        : this.nextChapterId,
    nextChapterLabel: nextChapterLabel.present
        ? nextChapterLabel.value
        : this.nextChapterLabel,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  TitleSnapshotRow copyWithCompanion(TitleSnapshotsCompanion data) {
    return TitleSnapshotRow(
      sourceId: data.sourceId.present ? data.sourceId.value : this.sourceId,
      titleId: data.titleId.present ? data.titleId.value : this.titleId,
      name: data.name.present ? data.name.value : this.name,
      coverRef: data.coverRef.present ? data.coverRef.value : this.coverRef,
      nextChapterId: data.nextChapterId.present
          ? data.nextChapterId.value
          : this.nextChapterId,
      nextChapterLabel: data.nextChapterLabel.present
          ? data.nextChapterLabel.value
          : this.nextChapterLabel,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TitleSnapshotRow(')
          ..write('sourceId: $sourceId, ')
          ..write('titleId: $titleId, ')
          ..write('name: $name, ')
          ..write('coverRef: $coverRef, ')
          ..write('nextChapterId: $nextChapterId, ')
          ..write('nextChapterLabel: $nextChapterLabel, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    sourceId,
    titleId,
    name,
    coverRef,
    nextChapterId,
    nextChapterLabel,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TitleSnapshotRow &&
          other.sourceId == this.sourceId &&
          other.titleId == this.titleId &&
          other.name == this.name &&
          other.coverRef == this.coverRef &&
          other.nextChapterId == this.nextChapterId &&
          other.nextChapterLabel == this.nextChapterLabel &&
          other.updatedAt == this.updatedAt);
}

class TitleSnapshotsCompanion extends UpdateCompanion<TitleSnapshotRow> {
  final Value<String> sourceId;
  final Value<String> titleId;
  final Value<String> name;
  final Value<String?> coverRef;
  final Value<String?> nextChapterId;
  final Value<String?> nextChapterLabel;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const TitleSnapshotsCompanion({
    this.sourceId = const Value.absent(),
    this.titleId = const Value.absent(),
    this.name = const Value.absent(),
    this.coverRef = const Value.absent(),
    this.nextChapterId = const Value.absent(),
    this.nextChapterLabel = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TitleSnapshotsCompanion.insert({
    required String sourceId,
    required String titleId,
    required String name,
    this.coverRef = const Value.absent(),
    this.nextChapterId = const Value.absent(),
    this.nextChapterLabel = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : sourceId = Value(sourceId),
       titleId = Value(titleId),
       name = Value(name);
  static Insertable<TitleSnapshotRow> custom({
    Expression<String>? sourceId,
    Expression<String>? titleId,
    Expression<String>? name,
    Expression<String>? coverRef,
    Expression<String>? nextChapterId,
    Expression<String>? nextChapterLabel,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (sourceId != null) 'source_id': sourceId,
      if (titleId != null) 'title_id': titleId,
      if (name != null) 'name': name,
      if (coverRef != null) 'cover_ref': coverRef,
      if (nextChapterId != null) 'next_chapter_id': nextChapterId,
      if (nextChapterLabel != null) 'next_chapter_label': nextChapterLabel,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TitleSnapshotsCompanion copyWith({
    Value<String>? sourceId,
    Value<String>? titleId,
    Value<String>? name,
    Value<String?>? coverRef,
    Value<String?>? nextChapterId,
    Value<String?>? nextChapterLabel,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return TitleSnapshotsCompanion(
      sourceId: sourceId ?? this.sourceId,
      titleId: titleId ?? this.titleId,
      name: name ?? this.name,
      coverRef: coverRef ?? this.coverRef,
      nextChapterId: nextChapterId ?? this.nextChapterId,
      nextChapterLabel: nextChapterLabel ?? this.nextChapterLabel,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (sourceId.present) {
      map['source_id'] = Variable<String>(sourceId.value);
    }
    if (titleId.present) {
      map['title_id'] = Variable<String>(titleId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (coverRef.present) {
      map['cover_ref'] = Variable<String>(coverRef.value);
    }
    if (nextChapterId.present) {
      map['next_chapter_id'] = Variable<String>(nextChapterId.value);
    }
    if (nextChapterLabel.present) {
      map['next_chapter_label'] = Variable<String>(nextChapterLabel.value);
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
    return (StringBuffer('TitleSnapshotsCompanion(')
          ..write('sourceId: $sourceId, ')
          ..write('titleId: $titleId, ')
          ..write('name: $name, ')
          ..write('coverRef: $coverRef, ')
          ..write('nextChapterId: $nextChapterId, ')
          ..write('nextChapterLabel: $nextChapterLabel, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $InstalledPackagesTable installedPackages =
      $InstalledPackagesTable(this);
  late final $SourceDescriptorsTable sourceDescriptors =
      $SourceDescriptorsTable(this);
  late final $RetiredSourceMappingsTable retiredSourceMappings =
      $RetiredSourceMappingsTable(this);
  late final $SourcePreferencesTable sourcePreferences =
      $SourcePreferencesTable(this);
  late final $RateLimitPoliciesTable rateLimitPolicies =
      $RateLimitPoliciesTable(this);
  late final $CachedResponsesTable cachedResponses = $CachedResponsesTable(
    this,
  );
  late final $DeniedCapabilityEventsTable deniedCapabilityEvents =
      $DeniedCapabilityEventsTable(this);
  late final $AppSettingsTable appSettings = $AppSettingsTable(this);
  late final $ReadingPositionsTable readingPositions = $ReadingPositionsTable(
    this,
  );
  late final $ReadingPreferencesTable readingPreferences =
      $ReadingPreferencesTable(this);
  late final $TitleSnapshotsTable titleSnapshots = $TitleSnapshotsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    installedPackages,
    sourceDescriptors,
    retiredSourceMappings,
    sourcePreferences,
    rateLimitPolicies,
    cachedResponses,
    deniedCapabilityEvents,
    appSettings,
    readingPositions,
    readingPreferences,
    titleSnapshots,
  ];
}

typedef $$InstalledPackagesTableCreateCompanionBuilder =
    InstalledPackagesCompanion Function({
      required String packageId,
      required String name,
      required String version,
      required String requiredHostApi,
      Value<String?> originRepository,
      Value<DateTime> installedAt,
      Value<String> state,
      Value<String?> refusalReason,
      Value<int> rowid,
    });
typedef $$InstalledPackagesTableUpdateCompanionBuilder =
    InstalledPackagesCompanion Function({
      Value<String> packageId,
      Value<String> name,
      Value<String> version,
      Value<String> requiredHostApi,
      Value<String?> originRepository,
      Value<DateTime> installedAt,
      Value<String> state,
      Value<String?> refusalReason,
      Value<int> rowid,
    });

class $$InstalledPackagesTableFilterComposer
    extends Composer<_$AppDatabase, $InstalledPackagesTable> {
  $$InstalledPackagesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get packageId => $composableBuilder(
    column: $table.packageId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get requiredHostApi => $composableBuilder(
    column: $table.requiredHostApi,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get originRepository => $composableBuilder(
    column: $table.originRepository,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get installedAt => $composableBuilder(
    column: $table.installedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get refusalReason => $composableBuilder(
    column: $table.refusalReason,
    builder: (column) => ColumnFilters(column),
  );
}

class $$InstalledPackagesTableOrderingComposer
    extends Composer<_$AppDatabase, $InstalledPackagesTable> {
  $$InstalledPackagesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get packageId => $composableBuilder(
    column: $table.packageId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get requiredHostApi => $composableBuilder(
    column: $table.requiredHostApi,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get originRepository => $composableBuilder(
    column: $table.originRepository,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get installedAt => $composableBuilder(
    column: $table.installedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get refusalReason => $composableBuilder(
    column: $table.refusalReason,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$InstalledPackagesTableAnnotationComposer
    extends Composer<_$AppDatabase, $InstalledPackagesTable> {
  $$InstalledPackagesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get packageId =>
      $composableBuilder(column: $table.packageId, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<String> get requiredHostApi => $composableBuilder(
    column: $table.requiredHostApi,
    builder: (column) => column,
  );

  GeneratedColumn<String> get originRepository => $composableBuilder(
    column: $table.originRepository,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get installedAt => $composableBuilder(
    column: $table.installedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => column);

  GeneratedColumn<String> get refusalReason => $composableBuilder(
    column: $table.refusalReason,
    builder: (column) => column,
  );
}

class $$InstalledPackagesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $InstalledPackagesTable,
          InstalledPackage,
          $$InstalledPackagesTableFilterComposer,
          $$InstalledPackagesTableOrderingComposer,
          $$InstalledPackagesTableAnnotationComposer,
          $$InstalledPackagesTableCreateCompanionBuilder,
          $$InstalledPackagesTableUpdateCompanionBuilder,
          (
            InstalledPackage,
            BaseReferences<
              _$AppDatabase,
              $InstalledPackagesTable,
              InstalledPackage
            >,
          ),
          InstalledPackage,
          PrefetchHooks Function()
        > {
  $$InstalledPackagesTableTableManager(
    _$AppDatabase db,
    $InstalledPackagesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$InstalledPackagesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$InstalledPackagesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$InstalledPackagesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> packageId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> version = const Value.absent(),
                Value<String> requiredHostApi = const Value.absent(),
                Value<String?> originRepository = const Value.absent(),
                Value<DateTime> installedAt = const Value.absent(),
                Value<String> state = const Value.absent(),
                Value<String?> refusalReason = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => InstalledPackagesCompanion(
                packageId: packageId,
                name: name,
                version: version,
                requiredHostApi: requiredHostApi,
                originRepository: originRepository,
                installedAt: installedAt,
                state: state,
                refusalReason: refusalReason,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String packageId,
                required String name,
                required String version,
                required String requiredHostApi,
                Value<String?> originRepository = const Value.absent(),
                Value<DateTime> installedAt = const Value.absent(),
                Value<String> state = const Value.absent(),
                Value<String?> refusalReason = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => InstalledPackagesCompanion.insert(
                packageId: packageId,
                name: name,
                version: version,
                requiredHostApi: requiredHostApi,
                originRepository: originRepository,
                installedAt: installedAt,
                state: state,
                refusalReason: refusalReason,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$InstalledPackagesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $InstalledPackagesTable,
      InstalledPackage,
      $$InstalledPackagesTableFilterComposer,
      $$InstalledPackagesTableOrderingComposer,
      $$InstalledPackagesTableAnnotationComposer,
      $$InstalledPackagesTableCreateCompanionBuilder,
      $$InstalledPackagesTableUpdateCompanionBuilder,
      (
        InstalledPackage,
        BaseReferences<
          _$AppDatabase,
          $InstalledPackagesTable,
          InstalledPackage
        >,
      ),
      InstalledPackage,
      PrefetchHooks Function()
    >;
typedef $$SourceDescriptorsTableCreateCompanionBuilder =
    SourceDescriptorsCompanion Function({
      required String sourceId,
      Value<String?> packageId,
      required String name,
      required String language,
      Value<String?> iconRef,
      Value<bool> isAdult,
      Value<bool> isEnabled,
      Value<String> supportedFilters,
      Value<bool> isAvailable,
      Value<int> rowid,
    });
typedef $$SourceDescriptorsTableUpdateCompanionBuilder =
    SourceDescriptorsCompanion Function({
      Value<String> sourceId,
      Value<String?> packageId,
      Value<String> name,
      Value<String> language,
      Value<String?> iconRef,
      Value<bool> isAdult,
      Value<bool> isEnabled,
      Value<String> supportedFilters,
      Value<bool> isAvailable,
      Value<int> rowid,
    });

class $$SourceDescriptorsTableFilterComposer
    extends Composer<_$AppDatabase, $SourceDescriptorsTable> {
  $$SourceDescriptorsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get sourceId => $composableBuilder(
    column: $table.sourceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get packageId => $composableBuilder(
    column: $table.packageId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get language => $composableBuilder(
    column: $table.language,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get iconRef => $composableBuilder(
    column: $table.iconRef,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isAdult => $composableBuilder(
    column: $table.isAdult,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isEnabled => $composableBuilder(
    column: $table.isEnabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get supportedFilters => $composableBuilder(
    column: $table.supportedFilters,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isAvailable => $composableBuilder(
    column: $table.isAvailable,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SourceDescriptorsTableOrderingComposer
    extends Composer<_$AppDatabase, $SourceDescriptorsTable> {
  $$SourceDescriptorsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get sourceId => $composableBuilder(
    column: $table.sourceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get packageId => $composableBuilder(
    column: $table.packageId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get language => $composableBuilder(
    column: $table.language,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get iconRef => $composableBuilder(
    column: $table.iconRef,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isAdult => $composableBuilder(
    column: $table.isAdult,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isEnabled => $composableBuilder(
    column: $table.isEnabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get supportedFilters => $composableBuilder(
    column: $table.supportedFilters,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isAvailable => $composableBuilder(
    column: $table.isAvailable,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SourceDescriptorsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SourceDescriptorsTable> {
  $$SourceDescriptorsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get sourceId =>
      $composableBuilder(column: $table.sourceId, builder: (column) => column);

  GeneratedColumn<String> get packageId =>
      $composableBuilder(column: $table.packageId, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get language =>
      $composableBuilder(column: $table.language, builder: (column) => column);

  GeneratedColumn<String> get iconRef =>
      $composableBuilder(column: $table.iconRef, builder: (column) => column);

  GeneratedColumn<bool> get isAdult =>
      $composableBuilder(column: $table.isAdult, builder: (column) => column);

  GeneratedColumn<bool> get isEnabled =>
      $composableBuilder(column: $table.isEnabled, builder: (column) => column);

  GeneratedColumn<String> get supportedFilters => $composableBuilder(
    column: $table.supportedFilters,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isAvailable => $composableBuilder(
    column: $table.isAvailable,
    builder: (column) => column,
  );
}

class $$SourceDescriptorsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SourceDescriptorsTable,
          SourceDescriptor,
          $$SourceDescriptorsTableFilterComposer,
          $$SourceDescriptorsTableOrderingComposer,
          $$SourceDescriptorsTableAnnotationComposer,
          $$SourceDescriptorsTableCreateCompanionBuilder,
          $$SourceDescriptorsTableUpdateCompanionBuilder,
          (
            SourceDescriptor,
            BaseReferences<
              _$AppDatabase,
              $SourceDescriptorsTable,
              SourceDescriptor
            >,
          ),
          SourceDescriptor,
          PrefetchHooks Function()
        > {
  $$SourceDescriptorsTableTableManager(
    _$AppDatabase db,
    $SourceDescriptorsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SourceDescriptorsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SourceDescriptorsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SourceDescriptorsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> sourceId = const Value.absent(),
                Value<String?> packageId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> language = const Value.absent(),
                Value<String?> iconRef = const Value.absent(),
                Value<bool> isAdult = const Value.absent(),
                Value<bool> isEnabled = const Value.absent(),
                Value<String> supportedFilters = const Value.absent(),
                Value<bool> isAvailable = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SourceDescriptorsCompanion(
                sourceId: sourceId,
                packageId: packageId,
                name: name,
                language: language,
                iconRef: iconRef,
                isAdult: isAdult,
                isEnabled: isEnabled,
                supportedFilters: supportedFilters,
                isAvailable: isAvailable,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String sourceId,
                Value<String?> packageId = const Value.absent(),
                required String name,
                required String language,
                Value<String?> iconRef = const Value.absent(),
                Value<bool> isAdult = const Value.absent(),
                Value<bool> isEnabled = const Value.absent(),
                Value<String> supportedFilters = const Value.absent(),
                Value<bool> isAvailable = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SourceDescriptorsCompanion.insert(
                sourceId: sourceId,
                packageId: packageId,
                name: name,
                language: language,
                iconRef: iconRef,
                isAdult: isAdult,
                isEnabled: isEnabled,
                supportedFilters: supportedFilters,
                isAvailable: isAvailable,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SourceDescriptorsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SourceDescriptorsTable,
      SourceDescriptor,
      $$SourceDescriptorsTableFilterComposer,
      $$SourceDescriptorsTableOrderingComposer,
      $$SourceDescriptorsTableAnnotationComposer,
      $$SourceDescriptorsTableCreateCompanionBuilder,
      $$SourceDescriptorsTableUpdateCompanionBuilder,
      (
        SourceDescriptor,
        BaseReferences<
          _$AppDatabase,
          $SourceDescriptorsTable,
          SourceDescriptor
        >,
      ),
      SourceDescriptor,
      PrefetchHooks Function()
    >;
typedef $$RetiredSourceMappingsTableCreateCompanionBuilder =
    RetiredSourceMappingsCompanion Function({
      required String retiredSourceId,
      required String replacementSourceId,
      required String packageId,
      Value<DateTime?> appliedAt,
      Value<int> rowid,
    });
typedef $$RetiredSourceMappingsTableUpdateCompanionBuilder =
    RetiredSourceMappingsCompanion Function({
      Value<String> retiredSourceId,
      Value<String> replacementSourceId,
      Value<String> packageId,
      Value<DateTime?> appliedAt,
      Value<int> rowid,
    });

class $$RetiredSourceMappingsTableFilterComposer
    extends Composer<_$AppDatabase, $RetiredSourceMappingsTable> {
  $$RetiredSourceMappingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get retiredSourceId => $composableBuilder(
    column: $table.retiredSourceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get replacementSourceId => $composableBuilder(
    column: $table.replacementSourceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get packageId => $composableBuilder(
    column: $table.packageId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get appliedAt => $composableBuilder(
    column: $table.appliedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$RetiredSourceMappingsTableOrderingComposer
    extends Composer<_$AppDatabase, $RetiredSourceMappingsTable> {
  $$RetiredSourceMappingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get retiredSourceId => $composableBuilder(
    column: $table.retiredSourceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get replacementSourceId => $composableBuilder(
    column: $table.replacementSourceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get packageId => $composableBuilder(
    column: $table.packageId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get appliedAt => $composableBuilder(
    column: $table.appliedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$RetiredSourceMappingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $RetiredSourceMappingsTable> {
  $$RetiredSourceMappingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get retiredSourceId => $composableBuilder(
    column: $table.retiredSourceId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get replacementSourceId => $composableBuilder(
    column: $table.replacementSourceId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get packageId =>
      $composableBuilder(column: $table.packageId, builder: (column) => column);

  GeneratedColumn<DateTime> get appliedAt =>
      $composableBuilder(column: $table.appliedAt, builder: (column) => column);
}

class $$RetiredSourceMappingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $RetiredSourceMappingsTable,
          RetiredSourceMapping,
          $$RetiredSourceMappingsTableFilterComposer,
          $$RetiredSourceMappingsTableOrderingComposer,
          $$RetiredSourceMappingsTableAnnotationComposer,
          $$RetiredSourceMappingsTableCreateCompanionBuilder,
          $$RetiredSourceMappingsTableUpdateCompanionBuilder,
          (
            RetiredSourceMapping,
            BaseReferences<
              _$AppDatabase,
              $RetiredSourceMappingsTable,
              RetiredSourceMapping
            >,
          ),
          RetiredSourceMapping,
          PrefetchHooks Function()
        > {
  $$RetiredSourceMappingsTableTableManager(
    _$AppDatabase db,
    $RetiredSourceMappingsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RetiredSourceMappingsTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$RetiredSourceMappingsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$RetiredSourceMappingsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> retiredSourceId = const Value.absent(),
                Value<String> replacementSourceId = const Value.absent(),
                Value<String> packageId = const Value.absent(),
                Value<DateTime?> appliedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RetiredSourceMappingsCompanion(
                retiredSourceId: retiredSourceId,
                replacementSourceId: replacementSourceId,
                packageId: packageId,
                appliedAt: appliedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String retiredSourceId,
                required String replacementSourceId,
                required String packageId,
                Value<DateTime?> appliedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RetiredSourceMappingsCompanion.insert(
                retiredSourceId: retiredSourceId,
                replacementSourceId: replacementSourceId,
                packageId: packageId,
                appliedAt: appliedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$RetiredSourceMappingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $RetiredSourceMappingsTable,
      RetiredSourceMapping,
      $$RetiredSourceMappingsTableFilterComposer,
      $$RetiredSourceMappingsTableOrderingComposer,
      $$RetiredSourceMappingsTableAnnotationComposer,
      $$RetiredSourceMappingsTableCreateCompanionBuilder,
      $$RetiredSourceMappingsTableUpdateCompanionBuilder,
      (
        RetiredSourceMapping,
        BaseReferences<
          _$AppDatabase,
          $RetiredSourceMappingsTable,
          RetiredSourceMapping
        >,
      ),
      RetiredSourceMapping,
      PrefetchHooks Function()
    >;
typedef $$SourcePreferencesTableCreateCompanionBuilder =
    SourcePreferencesCompanion Function({
      required String sourceId,
      required String key,
      required String value,
      Value<int> rowid,
    });
typedef $$SourcePreferencesTableUpdateCompanionBuilder =
    SourcePreferencesCompanion Function({
      Value<String> sourceId,
      Value<String> key,
      Value<String> value,
      Value<int> rowid,
    });

class $$SourcePreferencesTableFilterComposer
    extends Composer<_$AppDatabase, $SourcePreferencesTable> {
  $$SourcePreferencesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get sourceId => $composableBuilder(
    column: $table.sourceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SourcePreferencesTableOrderingComposer
    extends Composer<_$AppDatabase, $SourcePreferencesTable> {
  $$SourcePreferencesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get sourceId => $composableBuilder(
    column: $table.sourceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SourcePreferencesTableAnnotationComposer
    extends Composer<_$AppDatabase, $SourcePreferencesTable> {
  $$SourcePreferencesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get sourceId =>
      $composableBuilder(column: $table.sourceId, builder: (column) => column);

  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$SourcePreferencesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SourcePreferencesTable,
          SourcePreference,
          $$SourcePreferencesTableFilterComposer,
          $$SourcePreferencesTableOrderingComposer,
          $$SourcePreferencesTableAnnotationComposer,
          $$SourcePreferencesTableCreateCompanionBuilder,
          $$SourcePreferencesTableUpdateCompanionBuilder,
          (
            SourcePreference,
            BaseReferences<
              _$AppDatabase,
              $SourcePreferencesTable,
              SourcePreference
            >,
          ),
          SourcePreference,
          PrefetchHooks Function()
        > {
  $$SourcePreferencesTableTableManager(
    _$AppDatabase db,
    $SourcePreferencesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SourcePreferencesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SourcePreferencesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SourcePreferencesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> sourceId = const Value.absent(),
                Value<String> key = const Value.absent(),
                Value<String> value = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SourcePreferencesCompanion(
                sourceId: sourceId,
                key: key,
                value: value,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String sourceId,
                required String key,
                required String value,
                Value<int> rowid = const Value.absent(),
              }) => SourcePreferencesCompanion.insert(
                sourceId: sourceId,
                key: key,
                value: value,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SourcePreferencesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SourcePreferencesTable,
      SourcePreference,
      $$SourcePreferencesTableFilterComposer,
      $$SourcePreferencesTableOrderingComposer,
      $$SourcePreferencesTableAnnotationComposer,
      $$SourcePreferencesTableCreateCompanionBuilder,
      $$SourcePreferencesTableUpdateCompanionBuilder,
      (
        SourcePreference,
        BaseReferences<
          _$AppDatabase,
          $SourcePreferencesTable,
          SourcePreference
        >,
      ),
      SourcePreference,
      PrefetchHooks Function()
    >;
typedef $$RateLimitPoliciesTableCreateCompanionBuilder =
    RateLimitPoliciesCompanion Function({
      required String sourceId,
      required String requestKind,
      required int maxInFlight,
      required double maxPerSecond,
      Value<String> origin,
      Value<int> rowid,
    });
typedef $$RateLimitPoliciesTableUpdateCompanionBuilder =
    RateLimitPoliciesCompanion Function({
      Value<String> sourceId,
      Value<String> requestKind,
      Value<int> maxInFlight,
      Value<double> maxPerSecond,
      Value<String> origin,
      Value<int> rowid,
    });

class $$RateLimitPoliciesTableFilterComposer
    extends Composer<_$AppDatabase, $RateLimitPoliciesTable> {
  $$RateLimitPoliciesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get sourceId => $composableBuilder(
    column: $table.sourceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get requestKind => $composableBuilder(
    column: $table.requestKind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get maxInFlight => $composableBuilder(
    column: $table.maxInFlight,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get maxPerSecond => $composableBuilder(
    column: $table.maxPerSecond,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get origin => $composableBuilder(
    column: $table.origin,
    builder: (column) => ColumnFilters(column),
  );
}

class $$RateLimitPoliciesTableOrderingComposer
    extends Composer<_$AppDatabase, $RateLimitPoliciesTable> {
  $$RateLimitPoliciesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get sourceId => $composableBuilder(
    column: $table.sourceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get requestKind => $composableBuilder(
    column: $table.requestKind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get maxInFlight => $composableBuilder(
    column: $table.maxInFlight,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get maxPerSecond => $composableBuilder(
    column: $table.maxPerSecond,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get origin => $composableBuilder(
    column: $table.origin,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$RateLimitPoliciesTableAnnotationComposer
    extends Composer<_$AppDatabase, $RateLimitPoliciesTable> {
  $$RateLimitPoliciesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get sourceId =>
      $composableBuilder(column: $table.sourceId, builder: (column) => column);

  GeneratedColumn<String> get requestKind => $composableBuilder(
    column: $table.requestKind,
    builder: (column) => column,
  );

  GeneratedColumn<int> get maxInFlight => $composableBuilder(
    column: $table.maxInFlight,
    builder: (column) => column,
  );

  GeneratedColumn<double> get maxPerSecond => $composableBuilder(
    column: $table.maxPerSecond,
    builder: (column) => column,
  );

  GeneratedColumn<String> get origin =>
      $composableBuilder(column: $table.origin, builder: (column) => column);
}

class $$RateLimitPoliciesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $RateLimitPoliciesTable,
          RateLimitPolicy,
          $$RateLimitPoliciesTableFilterComposer,
          $$RateLimitPoliciesTableOrderingComposer,
          $$RateLimitPoliciesTableAnnotationComposer,
          $$RateLimitPoliciesTableCreateCompanionBuilder,
          $$RateLimitPoliciesTableUpdateCompanionBuilder,
          (
            RateLimitPolicy,
            BaseReferences<
              _$AppDatabase,
              $RateLimitPoliciesTable,
              RateLimitPolicy
            >,
          ),
          RateLimitPolicy,
          PrefetchHooks Function()
        > {
  $$RateLimitPoliciesTableTableManager(
    _$AppDatabase db,
    $RateLimitPoliciesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RateLimitPoliciesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RateLimitPoliciesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RateLimitPoliciesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> sourceId = const Value.absent(),
                Value<String> requestKind = const Value.absent(),
                Value<int> maxInFlight = const Value.absent(),
                Value<double> maxPerSecond = const Value.absent(),
                Value<String> origin = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RateLimitPoliciesCompanion(
                sourceId: sourceId,
                requestKind: requestKind,
                maxInFlight: maxInFlight,
                maxPerSecond: maxPerSecond,
                origin: origin,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String sourceId,
                required String requestKind,
                required int maxInFlight,
                required double maxPerSecond,
                Value<String> origin = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RateLimitPoliciesCompanion.insert(
                sourceId: sourceId,
                requestKind: requestKind,
                maxInFlight: maxInFlight,
                maxPerSecond: maxPerSecond,
                origin: origin,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$RateLimitPoliciesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $RateLimitPoliciesTable,
      RateLimitPolicy,
      $$RateLimitPoliciesTableFilterComposer,
      $$RateLimitPoliciesTableOrderingComposer,
      $$RateLimitPoliciesTableAnnotationComposer,
      $$RateLimitPoliciesTableCreateCompanionBuilder,
      $$RateLimitPoliciesTableUpdateCompanionBuilder,
      (
        RateLimitPolicy,
        BaseReferences<_$AppDatabase, $RateLimitPoliciesTable, RateLimitPolicy>,
      ),
      RateLimitPolicy,
      PrefetchHooks Function()
    >;
typedef $$CachedResponsesTableCreateCompanionBuilder =
    CachedResponsesCompanion Function({
      required String sourceId,
      required String requestKey,
      required String kind,
      required String payload,
      required DateTime retrievedAt,
      Value<DateTime?> expiresAt,
      Value<bool> retrievedUnderSession,
      Value<int> rowid,
    });
typedef $$CachedResponsesTableUpdateCompanionBuilder =
    CachedResponsesCompanion Function({
      Value<String> sourceId,
      Value<String> requestKey,
      Value<String> kind,
      Value<String> payload,
      Value<DateTime> retrievedAt,
      Value<DateTime?> expiresAt,
      Value<bool> retrievedUnderSession,
      Value<int> rowid,
    });

class $$CachedResponsesTableFilterComposer
    extends Composer<_$AppDatabase, $CachedResponsesTable> {
  $$CachedResponsesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get sourceId => $composableBuilder(
    column: $table.sourceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get requestKey => $composableBuilder(
    column: $table.requestKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get retrievedAt => $composableBuilder(
    column: $table.retrievedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get expiresAt => $composableBuilder(
    column: $table.expiresAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get retrievedUnderSession => $composableBuilder(
    column: $table.retrievedUnderSession,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedResponsesTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedResponsesTable> {
  $$CachedResponsesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get sourceId => $composableBuilder(
    column: $table.sourceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get requestKey => $composableBuilder(
    column: $table.requestKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get retrievedAt => $composableBuilder(
    column: $table.retrievedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get expiresAt => $composableBuilder(
    column: $table.expiresAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get retrievedUnderSession => $composableBuilder(
    column: $table.retrievedUnderSession,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedResponsesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedResponsesTable> {
  $$CachedResponsesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get sourceId =>
      $composableBuilder(column: $table.sourceId, builder: (column) => column);

  GeneratedColumn<String> get requestKey => $composableBuilder(
    column: $table.requestKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);

  GeneratedColumn<DateTime> get retrievedAt => $composableBuilder(
    column: $table.retrievedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get expiresAt =>
      $composableBuilder(column: $table.expiresAt, builder: (column) => column);

  GeneratedColumn<bool> get retrievedUnderSession => $composableBuilder(
    column: $table.retrievedUnderSession,
    builder: (column) => column,
  );
}

class $$CachedResponsesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedResponsesTable,
          CachedResponse,
          $$CachedResponsesTableFilterComposer,
          $$CachedResponsesTableOrderingComposer,
          $$CachedResponsesTableAnnotationComposer,
          $$CachedResponsesTableCreateCompanionBuilder,
          $$CachedResponsesTableUpdateCompanionBuilder,
          (
            CachedResponse,
            BaseReferences<
              _$AppDatabase,
              $CachedResponsesTable,
              CachedResponse
            >,
          ),
          CachedResponse,
          PrefetchHooks Function()
        > {
  $$CachedResponsesTableTableManager(
    _$AppDatabase db,
    $CachedResponsesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedResponsesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedResponsesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CachedResponsesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> sourceId = const Value.absent(),
                Value<String> requestKey = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> payload = const Value.absent(),
                Value<DateTime> retrievedAt = const Value.absent(),
                Value<DateTime?> expiresAt = const Value.absent(),
                Value<bool> retrievedUnderSession = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedResponsesCompanion(
                sourceId: sourceId,
                requestKey: requestKey,
                kind: kind,
                payload: payload,
                retrievedAt: retrievedAt,
                expiresAt: expiresAt,
                retrievedUnderSession: retrievedUnderSession,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String sourceId,
                required String requestKey,
                required String kind,
                required String payload,
                required DateTime retrievedAt,
                Value<DateTime?> expiresAt = const Value.absent(),
                Value<bool> retrievedUnderSession = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedResponsesCompanion.insert(
                sourceId: sourceId,
                requestKey: requestKey,
                kind: kind,
                payload: payload,
                retrievedAt: retrievedAt,
                expiresAt: expiresAt,
                retrievedUnderSession: retrievedUnderSession,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedResponsesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedResponsesTable,
      CachedResponse,
      $$CachedResponsesTableFilterComposer,
      $$CachedResponsesTableOrderingComposer,
      $$CachedResponsesTableAnnotationComposer,
      $$CachedResponsesTableCreateCompanionBuilder,
      $$CachedResponsesTableUpdateCompanionBuilder,
      (
        CachedResponse,
        BaseReferences<_$AppDatabase, $CachedResponsesTable, CachedResponse>,
      ),
      CachedResponse,
      PrefetchHooks Function()
    >;
typedef $$DeniedCapabilityEventsTableCreateCompanionBuilder =
    DeniedCapabilityEventsCompanion Function({
      Value<int> id,
      required String packageId,
      required String attempt,
      Value<DateTime> at,
    });
typedef $$DeniedCapabilityEventsTableUpdateCompanionBuilder =
    DeniedCapabilityEventsCompanion Function({
      Value<int> id,
      Value<String> packageId,
      Value<String> attempt,
      Value<DateTime> at,
    });

class $$DeniedCapabilityEventsTableFilterComposer
    extends Composer<_$AppDatabase, $DeniedCapabilityEventsTable> {
  $$DeniedCapabilityEventsTableFilterComposer({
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

  ColumnFilters<String> get packageId => $composableBuilder(
    column: $table.packageId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get attempt => $composableBuilder(
    column: $table.attempt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get at => $composableBuilder(
    column: $table.at,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DeniedCapabilityEventsTableOrderingComposer
    extends Composer<_$AppDatabase, $DeniedCapabilityEventsTable> {
  $$DeniedCapabilityEventsTableOrderingComposer({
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

  ColumnOrderings<String> get packageId => $composableBuilder(
    column: $table.packageId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get attempt => $composableBuilder(
    column: $table.attempt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get at => $composableBuilder(
    column: $table.at,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DeniedCapabilityEventsTableAnnotationComposer
    extends Composer<_$AppDatabase, $DeniedCapabilityEventsTable> {
  $$DeniedCapabilityEventsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get packageId =>
      $composableBuilder(column: $table.packageId, builder: (column) => column);

  GeneratedColumn<String> get attempt =>
      $composableBuilder(column: $table.attempt, builder: (column) => column);

  GeneratedColumn<DateTime> get at =>
      $composableBuilder(column: $table.at, builder: (column) => column);
}

class $$DeniedCapabilityEventsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DeniedCapabilityEventsTable,
          DeniedCapabilityEvent,
          $$DeniedCapabilityEventsTableFilterComposer,
          $$DeniedCapabilityEventsTableOrderingComposer,
          $$DeniedCapabilityEventsTableAnnotationComposer,
          $$DeniedCapabilityEventsTableCreateCompanionBuilder,
          $$DeniedCapabilityEventsTableUpdateCompanionBuilder,
          (
            DeniedCapabilityEvent,
            BaseReferences<
              _$AppDatabase,
              $DeniedCapabilityEventsTable,
              DeniedCapabilityEvent
            >,
          ),
          DeniedCapabilityEvent,
          PrefetchHooks Function()
        > {
  $$DeniedCapabilityEventsTableTableManager(
    _$AppDatabase db,
    $DeniedCapabilityEventsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DeniedCapabilityEventsTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$DeniedCapabilityEventsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$DeniedCapabilityEventsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> packageId = const Value.absent(),
                Value<String> attempt = const Value.absent(),
                Value<DateTime> at = const Value.absent(),
              }) => DeniedCapabilityEventsCompanion(
                id: id,
                packageId: packageId,
                attempt: attempt,
                at: at,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String packageId,
                required String attempt,
                Value<DateTime> at = const Value.absent(),
              }) => DeniedCapabilityEventsCompanion.insert(
                id: id,
                packageId: packageId,
                attempt: attempt,
                at: at,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DeniedCapabilityEventsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DeniedCapabilityEventsTable,
      DeniedCapabilityEvent,
      $$DeniedCapabilityEventsTableFilterComposer,
      $$DeniedCapabilityEventsTableOrderingComposer,
      $$DeniedCapabilityEventsTableAnnotationComposer,
      $$DeniedCapabilityEventsTableCreateCompanionBuilder,
      $$DeniedCapabilityEventsTableUpdateCompanionBuilder,
      (
        DeniedCapabilityEvent,
        BaseReferences<
          _$AppDatabase,
          $DeniedCapabilityEventsTable,
          DeniedCapabilityEvent
        >,
      ),
      DeniedCapabilityEvent,
      PrefetchHooks Function()
    >;
typedef $$AppSettingsTableCreateCompanionBuilder =
    AppSettingsCompanion Function({
      required String key,
      required String value,
      Value<int> rowid,
    });
typedef $$AppSettingsTableUpdateCompanionBuilder =
    AppSettingsCompanion Function({
      Value<String> key,
      Value<String> value,
      Value<int> rowid,
    });

class $$AppSettingsTableFilterComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AppSettingsTableOrderingComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AppSettingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$AppSettingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AppSettingsTable,
          AppSetting,
          $$AppSettingsTableFilterComposer,
          $$AppSettingsTableOrderingComposer,
          $$AppSettingsTableAnnotationComposer,
          $$AppSettingsTableCreateCompanionBuilder,
          $$AppSettingsTableUpdateCompanionBuilder,
          (
            AppSetting,
            BaseReferences<_$AppDatabase, $AppSettingsTable, AppSetting>,
          ),
          AppSetting,
          PrefetchHooks Function()
        > {
  $$AppSettingsTableTableManager(_$AppDatabase db, $AppSettingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AppSettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AppSettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AppSettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> key = const Value.absent(),
                Value<String> value = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AppSettingsCompanion(key: key, value: value, rowid: rowid),
          createCompanionCallback:
              ({
                required String key,
                required String value,
                Value<int> rowid = const Value.absent(),
              }) => AppSettingsCompanion.insert(
                key: key,
                value: value,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AppSettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AppSettingsTable,
      AppSetting,
      $$AppSettingsTableFilterComposer,
      $$AppSettingsTableOrderingComposer,
      $$AppSettingsTableAnnotationComposer,
      $$AppSettingsTableCreateCompanionBuilder,
      $$AppSettingsTableUpdateCompanionBuilder,
      (
        AppSetting,
        BaseReferences<_$AppDatabase, $AppSettingsTable, AppSetting>,
      ),
      AppSetting,
      PrefetchHooks Function()
    >;
typedef $$ReadingPositionsTableCreateCompanionBuilder =
    ReadingPositionsCompanion Function({
      required String sourceId,
      required String titleId,
      required String chapterId,
      Value<int> page,
      Value<int?> pageCount,
      Value<bool> finished,
      Value<String?> chapterLabel,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });
typedef $$ReadingPositionsTableUpdateCompanionBuilder =
    ReadingPositionsCompanion Function({
      Value<String> sourceId,
      Value<String> titleId,
      Value<String> chapterId,
      Value<int> page,
      Value<int?> pageCount,
      Value<bool> finished,
      Value<String?> chapterLabel,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$ReadingPositionsTableFilterComposer
    extends Composer<_$AppDatabase, $ReadingPositionsTable> {
  $$ReadingPositionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get sourceId => $composableBuilder(
    column: $table.sourceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get titleId => $composableBuilder(
    column: $table.titleId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get chapterId => $composableBuilder(
    column: $table.chapterId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get page => $composableBuilder(
    column: $table.page,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get pageCount => $composableBuilder(
    column: $table.pageCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get finished => $composableBuilder(
    column: $table.finished,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get chapterLabel => $composableBuilder(
    column: $table.chapterLabel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ReadingPositionsTableOrderingComposer
    extends Composer<_$AppDatabase, $ReadingPositionsTable> {
  $$ReadingPositionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get sourceId => $composableBuilder(
    column: $table.sourceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get titleId => $composableBuilder(
    column: $table.titleId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get chapterId => $composableBuilder(
    column: $table.chapterId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get page => $composableBuilder(
    column: $table.page,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get pageCount => $composableBuilder(
    column: $table.pageCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get finished => $composableBuilder(
    column: $table.finished,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get chapterLabel => $composableBuilder(
    column: $table.chapterLabel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ReadingPositionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ReadingPositionsTable> {
  $$ReadingPositionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get sourceId =>
      $composableBuilder(column: $table.sourceId, builder: (column) => column);

  GeneratedColumn<String> get titleId =>
      $composableBuilder(column: $table.titleId, builder: (column) => column);

  GeneratedColumn<String> get chapterId =>
      $composableBuilder(column: $table.chapterId, builder: (column) => column);

  GeneratedColumn<int> get page =>
      $composableBuilder(column: $table.page, builder: (column) => column);

  GeneratedColumn<int> get pageCount =>
      $composableBuilder(column: $table.pageCount, builder: (column) => column);

  GeneratedColumn<bool> get finished =>
      $composableBuilder(column: $table.finished, builder: (column) => column);

  GeneratedColumn<String> get chapterLabel => $composableBuilder(
    column: $table.chapterLabel,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$ReadingPositionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ReadingPositionsTable,
          ReadingPositionRow,
          $$ReadingPositionsTableFilterComposer,
          $$ReadingPositionsTableOrderingComposer,
          $$ReadingPositionsTableAnnotationComposer,
          $$ReadingPositionsTableCreateCompanionBuilder,
          $$ReadingPositionsTableUpdateCompanionBuilder,
          (
            ReadingPositionRow,
            BaseReferences<
              _$AppDatabase,
              $ReadingPositionsTable,
              ReadingPositionRow
            >,
          ),
          ReadingPositionRow,
          PrefetchHooks Function()
        > {
  $$ReadingPositionsTableTableManager(
    _$AppDatabase db,
    $ReadingPositionsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ReadingPositionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ReadingPositionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ReadingPositionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> sourceId = const Value.absent(),
                Value<String> titleId = const Value.absent(),
                Value<String> chapterId = const Value.absent(),
                Value<int> page = const Value.absent(),
                Value<int?> pageCount = const Value.absent(),
                Value<bool> finished = const Value.absent(),
                Value<String?> chapterLabel = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ReadingPositionsCompanion(
                sourceId: sourceId,
                titleId: titleId,
                chapterId: chapterId,
                page: page,
                pageCount: pageCount,
                finished: finished,
                chapterLabel: chapterLabel,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String sourceId,
                required String titleId,
                required String chapterId,
                Value<int> page = const Value.absent(),
                Value<int?> pageCount = const Value.absent(),
                Value<bool> finished = const Value.absent(),
                Value<String?> chapterLabel = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ReadingPositionsCompanion.insert(
                sourceId: sourceId,
                titleId: titleId,
                chapterId: chapterId,
                page: page,
                pageCount: pageCount,
                finished: finished,
                chapterLabel: chapterLabel,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ReadingPositionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ReadingPositionsTable,
      ReadingPositionRow,
      $$ReadingPositionsTableFilterComposer,
      $$ReadingPositionsTableOrderingComposer,
      $$ReadingPositionsTableAnnotationComposer,
      $$ReadingPositionsTableCreateCompanionBuilder,
      $$ReadingPositionsTableUpdateCompanionBuilder,
      (
        ReadingPositionRow,
        BaseReferences<
          _$AppDatabase,
          $ReadingPositionsTable,
          ReadingPositionRow
        >,
      ),
      ReadingPositionRow,
      PrefetchHooks Function()
    >;
typedef $$ReadingPreferencesTableCreateCompanionBuilder =
    ReadingPreferencesCompanion Function({
      required String sourceId,
      required String titleId,
      required String mode,
      required String direction,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });
typedef $$ReadingPreferencesTableUpdateCompanionBuilder =
    ReadingPreferencesCompanion Function({
      Value<String> sourceId,
      Value<String> titleId,
      Value<String> mode,
      Value<String> direction,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$ReadingPreferencesTableFilterComposer
    extends Composer<_$AppDatabase, $ReadingPreferencesTable> {
  $$ReadingPreferencesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get sourceId => $composableBuilder(
    column: $table.sourceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get titleId => $composableBuilder(
    column: $table.titleId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mode => $composableBuilder(
    column: $table.mode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get direction => $composableBuilder(
    column: $table.direction,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ReadingPreferencesTableOrderingComposer
    extends Composer<_$AppDatabase, $ReadingPreferencesTable> {
  $$ReadingPreferencesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get sourceId => $composableBuilder(
    column: $table.sourceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get titleId => $composableBuilder(
    column: $table.titleId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mode => $composableBuilder(
    column: $table.mode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get direction => $composableBuilder(
    column: $table.direction,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ReadingPreferencesTableAnnotationComposer
    extends Composer<_$AppDatabase, $ReadingPreferencesTable> {
  $$ReadingPreferencesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get sourceId =>
      $composableBuilder(column: $table.sourceId, builder: (column) => column);

  GeneratedColumn<String> get titleId =>
      $composableBuilder(column: $table.titleId, builder: (column) => column);

  GeneratedColumn<String> get mode =>
      $composableBuilder(column: $table.mode, builder: (column) => column);

  GeneratedColumn<String> get direction =>
      $composableBuilder(column: $table.direction, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$ReadingPreferencesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ReadingPreferencesTable,
          ReadingPreferenceRow,
          $$ReadingPreferencesTableFilterComposer,
          $$ReadingPreferencesTableOrderingComposer,
          $$ReadingPreferencesTableAnnotationComposer,
          $$ReadingPreferencesTableCreateCompanionBuilder,
          $$ReadingPreferencesTableUpdateCompanionBuilder,
          (
            ReadingPreferenceRow,
            BaseReferences<
              _$AppDatabase,
              $ReadingPreferencesTable,
              ReadingPreferenceRow
            >,
          ),
          ReadingPreferenceRow,
          PrefetchHooks Function()
        > {
  $$ReadingPreferencesTableTableManager(
    _$AppDatabase db,
    $ReadingPreferencesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ReadingPreferencesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ReadingPreferencesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ReadingPreferencesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> sourceId = const Value.absent(),
                Value<String> titleId = const Value.absent(),
                Value<String> mode = const Value.absent(),
                Value<String> direction = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ReadingPreferencesCompanion(
                sourceId: sourceId,
                titleId: titleId,
                mode: mode,
                direction: direction,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String sourceId,
                required String titleId,
                required String mode,
                required String direction,
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ReadingPreferencesCompanion.insert(
                sourceId: sourceId,
                titleId: titleId,
                mode: mode,
                direction: direction,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ReadingPreferencesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ReadingPreferencesTable,
      ReadingPreferenceRow,
      $$ReadingPreferencesTableFilterComposer,
      $$ReadingPreferencesTableOrderingComposer,
      $$ReadingPreferencesTableAnnotationComposer,
      $$ReadingPreferencesTableCreateCompanionBuilder,
      $$ReadingPreferencesTableUpdateCompanionBuilder,
      (
        ReadingPreferenceRow,
        BaseReferences<
          _$AppDatabase,
          $ReadingPreferencesTable,
          ReadingPreferenceRow
        >,
      ),
      ReadingPreferenceRow,
      PrefetchHooks Function()
    >;
typedef $$TitleSnapshotsTableCreateCompanionBuilder =
    TitleSnapshotsCompanion Function({
      required String sourceId,
      required String titleId,
      required String name,
      Value<String?> coverRef,
      Value<String?> nextChapterId,
      Value<String?> nextChapterLabel,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });
typedef $$TitleSnapshotsTableUpdateCompanionBuilder =
    TitleSnapshotsCompanion Function({
      Value<String> sourceId,
      Value<String> titleId,
      Value<String> name,
      Value<String?> coverRef,
      Value<String?> nextChapterId,
      Value<String?> nextChapterLabel,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$TitleSnapshotsTableFilterComposer
    extends Composer<_$AppDatabase, $TitleSnapshotsTable> {
  $$TitleSnapshotsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get sourceId => $composableBuilder(
    column: $table.sourceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get titleId => $composableBuilder(
    column: $table.titleId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get coverRef => $composableBuilder(
    column: $table.coverRef,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nextChapterId => $composableBuilder(
    column: $table.nextChapterId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nextChapterLabel => $composableBuilder(
    column: $table.nextChapterLabel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$TitleSnapshotsTableOrderingComposer
    extends Composer<_$AppDatabase, $TitleSnapshotsTable> {
  $$TitleSnapshotsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get sourceId => $composableBuilder(
    column: $table.sourceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get titleId => $composableBuilder(
    column: $table.titleId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get coverRef => $composableBuilder(
    column: $table.coverRef,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nextChapterId => $composableBuilder(
    column: $table.nextChapterId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nextChapterLabel => $composableBuilder(
    column: $table.nextChapterLabel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$TitleSnapshotsTableAnnotationComposer
    extends Composer<_$AppDatabase, $TitleSnapshotsTable> {
  $$TitleSnapshotsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get sourceId =>
      $composableBuilder(column: $table.sourceId, builder: (column) => column);

  GeneratedColumn<String> get titleId =>
      $composableBuilder(column: $table.titleId, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get coverRef =>
      $composableBuilder(column: $table.coverRef, builder: (column) => column);

  GeneratedColumn<String> get nextChapterId => $composableBuilder(
    column: $table.nextChapterId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get nextChapterLabel => $composableBuilder(
    column: $table.nextChapterLabel,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$TitleSnapshotsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TitleSnapshotsTable,
          TitleSnapshotRow,
          $$TitleSnapshotsTableFilterComposer,
          $$TitleSnapshotsTableOrderingComposer,
          $$TitleSnapshotsTableAnnotationComposer,
          $$TitleSnapshotsTableCreateCompanionBuilder,
          $$TitleSnapshotsTableUpdateCompanionBuilder,
          (
            TitleSnapshotRow,
            BaseReferences<
              _$AppDatabase,
              $TitleSnapshotsTable,
              TitleSnapshotRow
            >,
          ),
          TitleSnapshotRow,
          PrefetchHooks Function()
        > {
  $$TitleSnapshotsTableTableManager(
    _$AppDatabase db,
    $TitleSnapshotsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TitleSnapshotsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TitleSnapshotsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TitleSnapshotsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> sourceId = const Value.absent(),
                Value<String> titleId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> coverRef = const Value.absent(),
                Value<String?> nextChapterId = const Value.absent(),
                Value<String?> nextChapterLabel = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TitleSnapshotsCompanion(
                sourceId: sourceId,
                titleId: titleId,
                name: name,
                coverRef: coverRef,
                nextChapterId: nextChapterId,
                nextChapterLabel: nextChapterLabel,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String sourceId,
                required String titleId,
                required String name,
                Value<String?> coverRef = const Value.absent(),
                Value<String?> nextChapterId = const Value.absent(),
                Value<String?> nextChapterLabel = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TitleSnapshotsCompanion.insert(
                sourceId: sourceId,
                titleId: titleId,
                name: name,
                coverRef: coverRef,
                nextChapterId: nextChapterId,
                nextChapterLabel: nextChapterLabel,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$TitleSnapshotsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TitleSnapshotsTable,
      TitleSnapshotRow,
      $$TitleSnapshotsTableFilterComposer,
      $$TitleSnapshotsTableOrderingComposer,
      $$TitleSnapshotsTableAnnotationComposer,
      $$TitleSnapshotsTableCreateCompanionBuilder,
      $$TitleSnapshotsTableUpdateCompanionBuilder,
      (
        TitleSnapshotRow,
        BaseReferences<_$AppDatabase, $TitleSnapshotsTable, TitleSnapshotRow>,
      ),
      TitleSnapshotRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$InstalledPackagesTableTableManager get installedPackages =>
      $$InstalledPackagesTableTableManager(_db, _db.installedPackages);
  $$SourceDescriptorsTableTableManager get sourceDescriptors =>
      $$SourceDescriptorsTableTableManager(_db, _db.sourceDescriptors);
  $$RetiredSourceMappingsTableTableManager get retiredSourceMappings =>
      $$RetiredSourceMappingsTableTableManager(_db, _db.retiredSourceMappings);
  $$SourcePreferencesTableTableManager get sourcePreferences =>
      $$SourcePreferencesTableTableManager(_db, _db.sourcePreferences);
  $$RateLimitPoliciesTableTableManager get rateLimitPolicies =>
      $$RateLimitPoliciesTableTableManager(_db, _db.rateLimitPolicies);
  $$CachedResponsesTableTableManager get cachedResponses =>
      $$CachedResponsesTableTableManager(_db, _db.cachedResponses);
  $$DeniedCapabilityEventsTableTableManager get deniedCapabilityEvents =>
      $$DeniedCapabilityEventsTableTableManager(
        _db,
        _db.deniedCapabilityEvents,
      );
  $$AppSettingsTableTableManager get appSettings =>
      $$AppSettingsTableTableManager(_db, _db.appSettings);
  $$ReadingPositionsTableTableManager get readingPositions =>
      $$ReadingPositionsTableTableManager(_db, _db.readingPositions);
  $$ReadingPreferencesTableTableManager get readingPreferences =>
      $$ReadingPreferencesTableTableManager(_db, _db.readingPreferences);
  $$TitleSnapshotsTableTableManager get titleSnapshots =>
      $$TitleSnapshotsTableTableManager(_db, _db.titleSnapshots);
}
