// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $GruposTable extends Grupos with TableInfo<$GruposTable, GrupoLinha> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $GruposTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idLocalMeta = const VerificationMeta(
    'idLocal',
  );
  @override
  late final GeneratedColumn<int> idLocal = GeneratedColumn<int>(
    'id_local',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _idRemotoMeta = const VerificationMeta(
    'idRemoto',
  );
  @override
  late final GeneratedColumn<int> idRemoto = GeneratedColumn<int>(
    'id_remoto',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _usuarioIdMeta = const VerificationMeta(
    'usuarioId',
  );
  @override
  late final GeneratedColumn<int> usuarioId = GeneratedColumn<int>(
    'usuario_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nomeGrupoMeta = const VerificationMeta(
    'nomeGrupo',
  );
  @override
  late final GeneratedColumn<String> nomeGrupo = GeneratedColumn<String>(
    'nome_grupo',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _donoIdMeta = const VerificationMeta('donoId');
  @override
  late final GeneratedColumn<int> donoId = GeneratedColumn<int>(
    'dono_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _donoNomeMeta = const VerificationMeta(
    'donoNome',
  );
  @override
  late final GeneratedColumn<String> donoNome = GeneratedColumn<String>(
    'dono_nome',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<EstadoSync, String> estadoSync =
      GeneratedColumn<String>(
        'estado_sync',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<EstadoSync>($GruposTable.$converterestadoSync);
  static const VerificationMeta _chaveIdempotenciaMeta = const VerificationMeta(
    'chaveIdempotencia',
  );
  @override
  late final GeneratedColumn<String> chaveIdempotencia =
      GeneratedColumn<String>(
        'chave_idempotencia',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  @override
  List<GeneratedColumn> get $columns => [
    idLocal,
    idRemoto,
    usuarioId,
    nomeGrupo,
    donoId,
    donoNome,
    estadoSync,
    chaveIdempotencia,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'grupos';
  @override
  VerificationContext validateIntegrity(
    Insertable<GrupoLinha> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id_local')) {
      context.handle(
        _idLocalMeta,
        idLocal.isAcceptableOrUnknown(data['id_local']!, _idLocalMeta),
      );
    }
    if (data.containsKey('id_remoto')) {
      context.handle(
        _idRemotoMeta,
        idRemoto.isAcceptableOrUnknown(data['id_remoto']!, _idRemotoMeta),
      );
    }
    if (data.containsKey('usuario_id')) {
      context.handle(
        _usuarioIdMeta,
        usuarioId.isAcceptableOrUnknown(data['usuario_id']!, _usuarioIdMeta),
      );
    } else if (isInserting) {
      context.missing(_usuarioIdMeta);
    }
    if (data.containsKey('nome_grupo')) {
      context.handle(
        _nomeGrupoMeta,
        nomeGrupo.isAcceptableOrUnknown(data['nome_grupo']!, _nomeGrupoMeta),
      );
    } else if (isInserting) {
      context.missing(_nomeGrupoMeta);
    }
    if (data.containsKey('dono_id')) {
      context.handle(
        _donoIdMeta,
        donoId.isAcceptableOrUnknown(data['dono_id']!, _donoIdMeta),
      );
    }
    if (data.containsKey('dono_nome')) {
      context.handle(
        _donoNomeMeta,
        donoNome.isAcceptableOrUnknown(data['dono_nome']!, _donoNomeMeta),
      );
    }
    if (data.containsKey('chave_idempotencia')) {
      context.handle(
        _chaveIdempotenciaMeta,
        chaveIdempotencia.isAcceptableOrUnknown(
          data['chave_idempotencia']!,
          _chaveIdempotenciaMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {idLocal};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {usuarioId, idRemoto},
  ];
  @override
  GrupoLinha map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return GrupoLinha(
      idLocal: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id_local'],
      )!,
      idRemoto: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id_remoto'],
      ),
      usuarioId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}usuario_id'],
      )!,
      nomeGrupo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}nome_grupo'],
      )!,
      donoId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}dono_id'],
      ),
      donoNome: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}dono_nome'],
      ),
      estadoSync: $GruposTable.$converterestadoSync.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}estado_sync'],
        )!,
      ),
      chaveIdempotencia: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}chave_idempotencia'],
      ),
    );
  }

  @override
  $GruposTable createAlias(String alias) {
    return $GruposTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<EstadoSync, String, String> $converterestadoSync =
      const EnumNameConverter<EstadoSync>(EstadoSync.values);
}

class GrupoLinha extends DataClass implements Insertable<GrupoLinha> {
  final int idLocal;
  final int? idRemoto;
  final int usuarioId;
  final String nomeGrupo;
  final int? donoId;
  final String? donoNome;
  final EstadoSync estadoSync;
  final String? chaveIdempotencia;
  const GrupoLinha({
    required this.idLocal,
    this.idRemoto,
    required this.usuarioId,
    required this.nomeGrupo,
    this.donoId,
    this.donoNome,
    required this.estadoSync,
    this.chaveIdempotencia,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id_local'] = Variable<int>(idLocal);
    if (!nullToAbsent || idRemoto != null) {
      map['id_remoto'] = Variable<int>(idRemoto);
    }
    map['usuario_id'] = Variable<int>(usuarioId);
    map['nome_grupo'] = Variable<String>(nomeGrupo);
    if (!nullToAbsent || donoId != null) {
      map['dono_id'] = Variable<int>(donoId);
    }
    if (!nullToAbsent || donoNome != null) {
      map['dono_nome'] = Variable<String>(donoNome);
    }
    {
      map['estado_sync'] = Variable<String>(
        $GruposTable.$converterestadoSync.toSql(estadoSync),
      );
    }
    if (!nullToAbsent || chaveIdempotencia != null) {
      map['chave_idempotencia'] = Variable<String>(chaveIdempotencia);
    }
    return map;
  }

  GruposCompanion toCompanion(bool nullToAbsent) {
    return GruposCompanion(
      idLocal: Value(idLocal),
      idRemoto: idRemoto == null && nullToAbsent
          ? const Value.absent()
          : Value(idRemoto),
      usuarioId: Value(usuarioId),
      nomeGrupo: Value(nomeGrupo),
      donoId: donoId == null && nullToAbsent
          ? const Value.absent()
          : Value(donoId),
      donoNome: donoNome == null && nullToAbsent
          ? const Value.absent()
          : Value(donoNome),
      estadoSync: Value(estadoSync),
      chaveIdempotencia: chaveIdempotencia == null && nullToAbsent
          ? const Value.absent()
          : Value(chaveIdempotencia),
    );
  }

  factory GrupoLinha.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return GrupoLinha(
      idLocal: serializer.fromJson<int>(json['idLocal']),
      idRemoto: serializer.fromJson<int?>(json['idRemoto']),
      usuarioId: serializer.fromJson<int>(json['usuarioId']),
      nomeGrupo: serializer.fromJson<String>(json['nomeGrupo']),
      donoId: serializer.fromJson<int?>(json['donoId']),
      donoNome: serializer.fromJson<String?>(json['donoNome']),
      estadoSync: $GruposTable.$converterestadoSync.fromJson(
        serializer.fromJson<String>(json['estadoSync']),
      ),
      chaveIdempotencia: serializer.fromJson<String?>(
        json['chaveIdempotencia'],
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'idLocal': serializer.toJson<int>(idLocal),
      'idRemoto': serializer.toJson<int?>(idRemoto),
      'usuarioId': serializer.toJson<int>(usuarioId),
      'nomeGrupo': serializer.toJson<String>(nomeGrupo),
      'donoId': serializer.toJson<int?>(donoId),
      'donoNome': serializer.toJson<String?>(donoNome),
      'estadoSync': serializer.toJson<String>(
        $GruposTable.$converterestadoSync.toJson(estadoSync),
      ),
      'chaveIdempotencia': serializer.toJson<String?>(chaveIdempotencia),
    };
  }

  GrupoLinha copyWith({
    int? idLocal,
    Value<int?> idRemoto = const Value.absent(),
    int? usuarioId,
    String? nomeGrupo,
    Value<int?> donoId = const Value.absent(),
    Value<String?> donoNome = const Value.absent(),
    EstadoSync? estadoSync,
    Value<String?> chaveIdempotencia = const Value.absent(),
  }) => GrupoLinha(
    idLocal: idLocal ?? this.idLocal,
    idRemoto: idRemoto.present ? idRemoto.value : this.idRemoto,
    usuarioId: usuarioId ?? this.usuarioId,
    nomeGrupo: nomeGrupo ?? this.nomeGrupo,
    donoId: donoId.present ? donoId.value : this.donoId,
    donoNome: donoNome.present ? donoNome.value : this.donoNome,
    estadoSync: estadoSync ?? this.estadoSync,
    chaveIdempotencia: chaveIdempotencia.present
        ? chaveIdempotencia.value
        : this.chaveIdempotencia,
  );
  GrupoLinha copyWithCompanion(GruposCompanion data) {
    return GrupoLinha(
      idLocal: data.idLocal.present ? data.idLocal.value : this.idLocal,
      idRemoto: data.idRemoto.present ? data.idRemoto.value : this.idRemoto,
      usuarioId: data.usuarioId.present ? data.usuarioId.value : this.usuarioId,
      nomeGrupo: data.nomeGrupo.present ? data.nomeGrupo.value : this.nomeGrupo,
      donoId: data.donoId.present ? data.donoId.value : this.donoId,
      donoNome: data.donoNome.present ? data.donoNome.value : this.donoNome,
      estadoSync: data.estadoSync.present
          ? data.estadoSync.value
          : this.estadoSync,
      chaveIdempotencia: data.chaveIdempotencia.present
          ? data.chaveIdempotencia.value
          : this.chaveIdempotencia,
    );
  }

  @override
  String toString() {
    return (StringBuffer('GrupoLinha(')
          ..write('idLocal: $idLocal, ')
          ..write('idRemoto: $idRemoto, ')
          ..write('usuarioId: $usuarioId, ')
          ..write('nomeGrupo: $nomeGrupo, ')
          ..write('donoId: $donoId, ')
          ..write('donoNome: $donoNome, ')
          ..write('estadoSync: $estadoSync, ')
          ..write('chaveIdempotencia: $chaveIdempotencia')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    idLocal,
    idRemoto,
    usuarioId,
    nomeGrupo,
    donoId,
    donoNome,
    estadoSync,
    chaveIdempotencia,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is GrupoLinha &&
          other.idLocal == this.idLocal &&
          other.idRemoto == this.idRemoto &&
          other.usuarioId == this.usuarioId &&
          other.nomeGrupo == this.nomeGrupo &&
          other.donoId == this.donoId &&
          other.donoNome == this.donoNome &&
          other.estadoSync == this.estadoSync &&
          other.chaveIdempotencia == this.chaveIdempotencia);
}

class GruposCompanion extends UpdateCompanion<GrupoLinha> {
  final Value<int> idLocal;
  final Value<int?> idRemoto;
  final Value<int> usuarioId;
  final Value<String> nomeGrupo;
  final Value<int?> donoId;
  final Value<String?> donoNome;
  final Value<EstadoSync> estadoSync;
  final Value<String?> chaveIdempotencia;
  const GruposCompanion({
    this.idLocal = const Value.absent(),
    this.idRemoto = const Value.absent(),
    this.usuarioId = const Value.absent(),
    this.nomeGrupo = const Value.absent(),
    this.donoId = const Value.absent(),
    this.donoNome = const Value.absent(),
    this.estadoSync = const Value.absent(),
    this.chaveIdempotencia = const Value.absent(),
  });
  GruposCompanion.insert({
    this.idLocal = const Value.absent(),
    this.idRemoto = const Value.absent(),
    required int usuarioId,
    required String nomeGrupo,
    this.donoId = const Value.absent(),
    this.donoNome = const Value.absent(),
    required EstadoSync estadoSync,
    this.chaveIdempotencia = const Value.absent(),
  }) : usuarioId = Value(usuarioId),
       nomeGrupo = Value(nomeGrupo),
       estadoSync = Value(estadoSync);
  static Insertable<GrupoLinha> custom({
    Expression<int>? idLocal,
    Expression<int>? idRemoto,
    Expression<int>? usuarioId,
    Expression<String>? nomeGrupo,
    Expression<int>? donoId,
    Expression<String>? donoNome,
    Expression<String>? estadoSync,
    Expression<String>? chaveIdempotencia,
  }) {
    return RawValuesInsertable({
      if (idLocal != null) 'id_local': idLocal,
      if (idRemoto != null) 'id_remoto': idRemoto,
      if (usuarioId != null) 'usuario_id': usuarioId,
      if (nomeGrupo != null) 'nome_grupo': nomeGrupo,
      if (donoId != null) 'dono_id': donoId,
      if (donoNome != null) 'dono_nome': donoNome,
      if (estadoSync != null) 'estado_sync': estadoSync,
      if (chaveIdempotencia != null) 'chave_idempotencia': chaveIdempotencia,
    });
  }

  GruposCompanion copyWith({
    Value<int>? idLocal,
    Value<int?>? idRemoto,
    Value<int>? usuarioId,
    Value<String>? nomeGrupo,
    Value<int?>? donoId,
    Value<String?>? donoNome,
    Value<EstadoSync>? estadoSync,
    Value<String?>? chaveIdempotencia,
  }) {
    return GruposCompanion(
      idLocal: idLocal ?? this.idLocal,
      idRemoto: idRemoto ?? this.idRemoto,
      usuarioId: usuarioId ?? this.usuarioId,
      nomeGrupo: nomeGrupo ?? this.nomeGrupo,
      donoId: donoId ?? this.donoId,
      donoNome: donoNome ?? this.donoNome,
      estadoSync: estadoSync ?? this.estadoSync,
      chaveIdempotencia: chaveIdempotencia ?? this.chaveIdempotencia,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (idLocal.present) {
      map['id_local'] = Variable<int>(idLocal.value);
    }
    if (idRemoto.present) {
      map['id_remoto'] = Variable<int>(idRemoto.value);
    }
    if (usuarioId.present) {
      map['usuario_id'] = Variable<int>(usuarioId.value);
    }
    if (nomeGrupo.present) {
      map['nome_grupo'] = Variable<String>(nomeGrupo.value);
    }
    if (donoId.present) {
      map['dono_id'] = Variable<int>(donoId.value);
    }
    if (donoNome.present) {
      map['dono_nome'] = Variable<String>(donoNome.value);
    }
    if (estadoSync.present) {
      map['estado_sync'] = Variable<String>(
        $GruposTable.$converterestadoSync.toSql(estadoSync.value),
      );
    }
    if (chaveIdempotencia.present) {
      map['chave_idempotencia'] = Variable<String>(chaveIdempotencia.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('GruposCompanion(')
          ..write('idLocal: $idLocal, ')
          ..write('idRemoto: $idRemoto, ')
          ..write('usuarioId: $usuarioId, ')
          ..write('nomeGrupo: $nomeGrupo, ')
          ..write('donoId: $donoId, ')
          ..write('donoNome: $donoNome, ')
          ..write('estadoSync: $estadoSync, ')
          ..write('chaveIdempotencia: $chaveIdempotencia')
          ..write(')'))
        .toString();
  }
}

class $ParticipantesTable extends Participantes
    with TableInfo<$ParticipantesTable, ParticipanteLinha> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ParticipantesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _grupoLocalMeta = const VerificationMeta(
    'grupoLocal',
  );
  @override
  late final GeneratedColumn<int> grupoLocal = GeneratedColumn<int>(
    'grupo_local',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES grupos (id_local) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _usuarioIdMeta = const VerificationMeta(
    'usuarioId',
  );
  @override
  late final GeneratedColumn<int> usuarioId = GeneratedColumn<int>(
    'usuario_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nomeMeta = const VerificationMeta('nome');
  @override
  late final GeneratedColumn<String> nome = GeneratedColumn<String>(
    'nome',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fotoUrlMeta = const VerificationMeta(
    'fotoUrl',
  );
  @override
  late final GeneratedColumn<String> fotoUrl = GeneratedColumn<String>(
    'foto_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _ativoMeta = const VerificationMeta('ativo');
  @override
  late final GeneratedColumn<bool> ativo = GeneratedColumn<bool>(
    'ativo',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("ativo" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  @override
  List<GeneratedColumn> get $columns => [
    grupoLocal,
    usuarioId,
    nome,
    fotoUrl,
    ativo,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'participantes';
  @override
  VerificationContext validateIntegrity(
    Insertable<ParticipanteLinha> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('grupo_local')) {
      context.handle(
        _grupoLocalMeta,
        grupoLocal.isAcceptableOrUnknown(data['grupo_local']!, _grupoLocalMeta),
      );
    } else if (isInserting) {
      context.missing(_grupoLocalMeta);
    }
    if (data.containsKey('usuario_id')) {
      context.handle(
        _usuarioIdMeta,
        usuarioId.isAcceptableOrUnknown(data['usuario_id']!, _usuarioIdMeta),
      );
    } else if (isInserting) {
      context.missing(_usuarioIdMeta);
    }
    if (data.containsKey('nome')) {
      context.handle(
        _nomeMeta,
        nome.isAcceptableOrUnknown(data['nome']!, _nomeMeta),
      );
    } else if (isInserting) {
      context.missing(_nomeMeta);
    }
    if (data.containsKey('foto_url')) {
      context.handle(
        _fotoUrlMeta,
        fotoUrl.isAcceptableOrUnknown(data['foto_url']!, _fotoUrlMeta),
      );
    }
    if (data.containsKey('ativo')) {
      context.handle(
        _ativoMeta,
        ativo.isAcceptableOrUnknown(data['ativo']!, _ativoMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {grupoLocal, usuarioId};
  @override
  ParticipanteLinha map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ParticipanteLinha(
      grupoLocal: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}grupo_local'],
      )!,
      usuarioId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}usuario_id'],
      )!,
      nome: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}nome'],
      )!,
      fotoUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}foto_url'],
      ),
      ativo: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}ativo'],
      )!,
    );
  }

  @override
  $ParticipantesTable createAlias(String alias) {
    return $ParticipantesTable(attachedDatabase, alias);
  }
}

class ParticipanteLinha extends DataClass
    implements Insertable<ParticipanteLinha> {
  final int grupoLocal;
  final int usuarioId;
  final String nome;
  final String? fotoUrl;
  final bool ativo;
  const ParticipanteLinha({
    required this.grupoLocal,
    required this.usuarioId,
    required this.nome,
    this.fotoUrl,
    required this.ativo,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['grupo_local'] = Variable<int>(grupoLocal);
    map['usuario_id'] = Variable<int>(usuarioId);
    map['nome'] = Variable<String>(nome);
    if (!nullToAbsent || fotoUrl != null) {
      map['foto_url'] = Variable<String>(fotoUrl);
    }
    map['ativo'] = Variable<bool>(ativo);
    return map;
  }

  ParticipantesCompanion toCompanion(bool nullToAbsent) {
    return ParticipantesCompanion(
      grupoLocal: Value(grupoLocal),
      usuarioId: Value(usuarioId),
      nome: Value(nome),
      fotoUrl: fotoUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(fotoUrl),
      ativo: Value(ativo),
    );
  }

  factory ParticipanteLinha.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ParticipanteLinha(
      grupoLocal: serializer.fromJson<int>(json['grupoLocal']),
      usuarioId: serializer.fromJson<int>(json['usuarioId']),
      nome: serializer.fromJson<String>(json['nome']),
      fotoUrl: serializer.fromJson<String?>(json['fotoUrl']),
      ativo: serializer.fromJson<bool>(json['ativo']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'grupoLocal': serializer.toJson<int>(grupoLocal),
      'usuarioId': serializer.toJson<int>(usuarioId),
      'nome': serializer.toJson<String>(nome),
      'fotoUrl': serializer.toJson<String?>(fotoUrl),
      'ativo': serializer.toJson<bool>(ativo),
    };
  }

  ParticipanteLinha copyWith({
    int? grupoLocal,
    int? usuarioId,
    String? nome,
    Value<String?> fotoUrl = const Value.absent(),
    bool? ativo,
  }) => ParticipanteLinha(
    grupoLocal: grupoLocal ?? this.grupoLocal,
    usuarioId: usuarioId ?? this.usuarioId,
    nome: nome ?? this.nome,
    fotoUrl: fotoUrl.present ? fotoUrl.value : this.fotoUrl,
    ativo: ativo ?? this.ativo,
  );
  ParticipanteLinha copyWithCompanion(ParticipantesCompanion data) {
    return ParticipanteLinha(
      grupoLocal: data.grupoLocal.present
          ? data.grupoLocal.value
          : this.grupoLocal,
      usuarioId: data.usuarioId.present ? data.usuarioId.value : this.usuarioId,
      nome: data.nome.present ? data.nome.value : this.nome,
      fotoUrl: data.fotoUrl.present ? data.fotoUrl.value : this.fotoUrl,
      ativo: data.ativo.present ? data.ativo.value : this.ativo,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ParticipanteLinha(')
          ..write('grupoLocal: $grupoLocal, ')
          ..write('usuarioId: $usuarioId, ')
          ..write('nome: $nome, ')
          ..write('fotoUrl: $fotoUrl, ')
          ..write('ativo: $ativo')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(grupoLocal, usuarioId, nome, fotoUrl, ativo);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ParticipanteLinha &&
          other.grupoLocal == this.grupoLocal &&
          other.usuarioId == this.usuarioId &&
          other.nome == this.nome &&
          other.fotoUrl == this.fotoUrl &&
          other.ativo == this.ativo);
}

class ParticipantesCompanion extends UpdateCompanion<ParticipanteLinha> {
  final Value<int> grupoLocal;
  final Value<int> usuarioId;
  final Value<String> nome;
  final Value<String?> fotoUrl;
  final Value<bool> ativo;
  final Value<int> rowid;
  const ParticipantesCompanion({
    this.grupoLocal = const Value.absent(),
    this.usuarioId = const Value.absent(),
    this.nome = const Value.absent(),
    this.fotoUrl = const Value.absent(),
    this.ativo = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ParticipantesCompanion.insert({
    required int grupoLocal,
    required int usuarioId,
    required String nome,
    this.fotoUrl = const Value.absent(),
    this.ativo = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : grupoLocal = Value(grupoLocal),
       usuarioId = Value(usuarioId),
       nome = Value(nome);
  static Insertable<ParticipanteLinha> custom({
    Expression<int>? grupoLocal,
    Expression<int>? usuarioId,
    Expression<String>? nome,
    Expression<String>? fotoUrl,
    Expression<bool>? ativo,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (grupoLocal != null) 'grupo_local': grupoLocal,
      if (usuarioId != null) 'usuario_id': usuarioId,
      if (nome != null) 'nome': nome,
      if (fotoUrl != null) 'foto_url': fotoUrl,
      if (ativo != null) 'ativo': ativo,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ParticipantesCompanion copyWith({
    Value<int>? grupoLocal,
    Value<int>? usuarioId,
    Value<String>? nome,
    Value<String?>? fotoUrl,
    Value<bool>? ativo,
    Value<int>? rowid,
  }) {
    return ParticipantesCompanion(
      grupoLocal: grupoLocal ?? this.grupoLocal,
      usuarioId: usuarioId ?? this.usuarioId,
      nome: nome ?? this.nome,
      fotoUrl: fotoUrl ?? this.fotoUrl,
      ativo: ativo ?? this.ativo,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (grupoLocal.present) {
      map['grupo_local'] = Variable<int>(grupoLocal.value);
    }
    if (usuarioId.present) {
      map['usuario_id'] = Variable<int>(usuarioId.value);
    }
    if (nome.present) {
      map['nome'] = Variable<String>(nome.value);
    }
    if (fotoUrl.present) {
      map['foto_url'] = Variable<String>(fotoUrl.value);
    }
    if (ativo.present) {
      map['ativo'] = Variable<bool>(ativo.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ParticipantesCompanion(')
          ..write('grupoLocal: $grupoLocal, ')
          ..write('usuarioId: $usuarioId, ')
          ..write('nome: $nome, ')
          ..write('fotoUrl: $fotoUrl, ')
          ..write('ativo: $ativo, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DespesasTable extends Despesas
    with TableInfo<$DespesasTable, DespesaLinha> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DespesasTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idLocalMeta = const VerificationMeta(
    'idLocal',
  );
  @override
  late final GeneratedColumn<int> idLocal = GeneratedColumn<int>(
    'id_local',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _idRemotoMeta = const VerificationMeta(
    'idRemoto',
  );
  @override
  late final GeneratedColumn<int> idRemoto = GeneratedColumn<int>(
    'id_remoto',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _grupoLocalMeta = const VerificationMeta(
    'grupoLocal',
  );
  @override
  late final GeneratedColumn<int> grupoLocal = GeneratedColumn<int>(
    'grupo_local',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _descricaoMeta = const VerificationMeta(
    'descricao',
  );
  @override
  late final GeneratedColumn<String> descricao = GeneratedColumn<String>(
    'descricao',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valorMeta = const VerificationMeta('valor');
  @override
  late final GeneratedColumn<double> valor = GeneratedColumn<double>(
    'valor',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dataMeta = const VerificationMeta('data');
  @override
  late final GeneratedColumn<DateTime> data = GeneratedColumn<DateTime>(
    'data',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoriaMeta = const VerificationMeta(
    'categoria',
  );
  @override
  late final GeneratedColumn<String> categoria = GeneratedColumn<String>(
    'categoria',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _pagoPorIdMeta = const VerificationMeta(
    'pagoPorId',
  );
  @override
  late final GeneratedColumn<int> pagoPorId = GeneratedColumn<int>(
    'pago_por_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pagoPorNomeMeta = const VerificationMeta(
    'pagoPorNome',
  );
  @override
  late final GeneratedColumn<String> pagoPorNome = GeneratedColumn<String>(
    'pago_por_nome',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<EstadoSync, String> estadoSync =
      GeneratedColumn<String>(
        'estado_sync',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<EstadoSync>($DespesasTable.$converterestadoSync);
  static const VerificationMeta _chaveIdempotenciaMeta = const VerificationMeta(
    'chaveIdempotencia',
  );
  @override
  late final GeneratedColumn<String> chaveIdempotencia =
      GeneratedColumn<String>(
        'chave_idempotencia',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  @override
  List<GeneratedColumn> get $columns => [
    idLocal,
    idRemoto,
    grupoLocal,
    descricao,
    valor,
    data,
    categoria,
    pagoPorId,
    pagoPorNome,
    estadoSync,
    chaveIdempotencia,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'despesas';
  @override
  VerificationContext validateIntegrity(
    Insertable<DespesaLinha> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id_local')) {
      context.handle(
        _idLocalMeta,
        idLocal.isAcceptableOrUnknown(data['id_local']!, _idLocalMeta),
      );
    }
    if (data.containsKey('id_remoto')) {
      context.handle(
        _idRemotoMeta,
        idRemoto.isAcceptableOrUnknown(data['id_remoto']!, _idRemotoMeta),
      );
    }
    if (data.containsKey('grupo_local')) {
      context.handle(
        _grupoLocalMeta,
        grupoLocal.isAcceptableOrUnknown(data['grupo_local']!, _grupoLocalMeta),
      );
    } else if (isInserting) {
      context.missing(_grupoLocalMeta);
    }
    if (data.containsKey('descricao')) {
      context.handle(
        _descricaoMeta,
        descricao.isAcceptableOrUnknown(data['descricao']!, _descricaoMeta),
      );
    } else if (isInserting) {
      context.missing(_descricaoMeta);
    }
    if (data.containsKey('valor')) {
      context.handle(
        _valorMeta,
        valor.isAcceptableOrUnknown(data['valor']!, _valorMeta),
      );
    } else if (isInserting) {
      context.missing(_valorMeta);
    }
    if (data.containsKey('data')) {
      context.handle(
        _dataMeta,
        this.data.isAcceptableOrUnknown(data['data']!, _dataMeta),
      );
    } else if (isInserting) {
      context.missing(_dataMeta);
    }
    if (data.containsKey('categoria')) {
      context.handle(
        _categoriaMeta,
        categoria.isAcceptableOrUnknown(data['categoria']!, _categoriaMeta),
      );
    }
    if (data.containsKey('pago_por_id')) {
      context.handle(
        _pagoPorIdMeta,
        pagoPorId.isAcceptableOrUnknown(data['pago_por_id']!, _pagoPorIdMeta),
      );
    } else if (isInserting) {
      context.missing(_pagoPorIdMeta);
    }
    if (data.containsKey('pago_por_nome')) {
      context.handle(
        _pagoPorNomeMeta,
        pagoPorNome.isAcceptableOrUnknown(
          data['pago_por_nome']!,
          _pagoPorNomeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_pagoPorNomeMeta);
    }
    if (data.containsKey('chave_idempotencia')) {
      context.handle(
        _chaveIdempotenciaMeta,
        chaveIdempotencia.isAcceptableOrUnknown(
          data['chave_idempotencia']!,
          _chaveIdempotenciaMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {idLocal};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {grupoLocal, idRemoto},
  ];
  @override
  DespesaLinha map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DespesaLinha(
      idLocal: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id_local'],
      )!,
      idRemoto: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id_remoto'],
      ),
      grupoLocal: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}grupo_local'],
      )!,
      descricao: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}descricao'],
      )!,
      valor: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}valor'],
      )!,
      data: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}data'],
      )!,
      categoria: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}categoria'],
      ),
      pagoPorId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}pago_por_id'],
      )!,
      pagoPorNome: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pago_por_nome'],
      )!,
      estadoSync: $DespesasTable.$converterestadoSync.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}estado_sync'],
        )!,
      ),
      chaveIdempotencia: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}chave_idempotencia'],
      ),
    );
  }

  @override
  $DespesasTable createAlias(String alias) {
    return $DespesasTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<EstadoSync, String, String> $converterestadoSync =
      const EnumNameConverter<EstadoSync>(EstadoSync.values);
}

class DespesaLinha extends DataClass implements Insertable<DespesaLinha> {
  final int idLocal;
  final int? idRemoto;
  final int grupoLocal;
  final String descricao;
  final double valor;
  final DateTime data;
  final String? categoria;
  final int pagoPorId;
  final String pagoPorNome;
  final EstadoSync estadoSync;
  final String? chaveIdempotencia;
  const DespesaLinha({
    required this.idLocal,
    this.idRemoto,
    required this.grupoLocal,
    required this.descricao,
    required this.valor,
    required this.data,
    this.categoria,
    required this.pagoPorId,
    required this.pagoPorNome,
    required this.estadoSync,
    this.chaveIdempotencia,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id_local'] = Variable<int>(idLocal);
    if (!nullToAbsent || idRemoto != null) {
      map['id_remoto'] = Variable<int>(idRemoto);
    }
    map['grupo_local'] = Variable<int>(grupoLocal);
    map['descricao'] = Variable<String>(descricao);
    map['valor'] = Variable<double>(valor);
    map['data'] = Variable<DateTime>(data);
    if (!nullToAbsent || categoria != null) {
      map['categoria'] = Variable<String>(categoria);
    }
    map['pago_por_id'] = Variable<int>(pagoPorId);
    map['pago_por_nome'] = Variable<String>(pagoPorNome);
    {
      map['estado_sync'] = Variable<String>(
        $DespesasTable.$converterestadoSync.toSql(estadoSync),
      );
    }
    if (!nullToAbsent || chaveIdempotencia != null) {
      map['chave_idempotencia'] = Variable<String>(chaveIdempotencia);
    }
    return map;
  }

  DespesasCompanion toCompanion(bool nullToAbsent) {
    return DespesasCompanion(
      idLocal: Value(idLocal),
      idRemoto: idRemoto == null && nullToAbsent
          ? const Value.absent()
          : Value(idRemoto),
      grupoLocal: Value(grupoLocal),
      descricao: Value(descricao),
      valor: Value(valor),
      data: Value(data),
      categoria: categoria == null && nullToAbsent
          ? const Value.absent()
          : Value(categoria),
      pagoPorId: Value(pagoPorId),
      pagoPorNome: Value(pagoPorNome),
      estadoSync: Value(estadoSync),
      chaveIdempotencia: chaveIdempotencia == null && nullToAbsent
          ? const Value.absent()
          : Value(chaveIdempotencia),
    );
  }

  factory DespesaLinha.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DespesaLinha(
      idLocal: serializer.fromJson<int>(json['idLocal']),
      idRemoto: serializer.fromJson<int?>(json['idRemoto']),
      grupoLocal: serializer.fromJson<int>(json['grupoLocal']),
      descricao: serializer.fromJson<String>(json['descricao']),
      valor: serializer.fromJson<double>(json['valor']),
      data: serializer.fromJson<DateTime>(json['data']),
      categoria: serializer.fromJson<String?>(json['categoria']),
      pagoPorId: serializer.fromJson<int>(json['pagoPorId']),
      pagoPorNome: serializer.fromJson<String>(json['pagoPorNome']),
      estadoSync: $DespesasTable.$converterestadoSync.fromJson(
        serializer.fromJson<String>(json['estadoSync']),
      ),
      chaveIdempotencia: serializer.fromJson<String?>(
        json['chaveIdempotencia'],
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'idLocal': serializer.toJson<int>(idLocal),
      'idRemoto': serializer.toJson<int?>(idRemoto),
      'grupoLocal': serializer.toJson<int>(grupoLocal),
      'descricao': serializer.toJson<String>(descricao),
      'valor': serializer.toJson<double>(valor),
      'data': serializer.toJson<DateTime>(data),
      'categoria': serializer.toJson<String?>(categoria),
      'pagoPorId': serializer.toJson<int>(pagoPorId),
      'pagoPorNome': serializer.toJson<String>(pagoPorNome),
      'estadoSync': serializer.toJson<String>(
        $DespesasTable.$converterestadoSync.toJson(estadoSync),
      ),
      'chaveIdempotencia': serializer.toJson<String?>(chaveIdempotencia),
    };
  }

  DespesaLinha copyWith({
    int? idLocal,
    Value<int?> idRemoto = const Value.absent(),
    int? grupoLocal,
    String? descricao,
    double? valor,
    DateTime? data,
    Value<String?> categoria = const Value.absent(),
    int? pagoPorId,
    String? pagoPorNome,
    EstadoSync? estadoSync,
    Value<String?> chaveIdempotencia = const Value.absent(),
  }) => DespesaLinha(
    idLocal: idLocal ?? this.idLocal,
    idRemoto: idRemoto.present ? idRemoto.value : this.idRemoto,
    grupoLocal: grupoLocal ?? this.grupoLocal,
    descricao: descricao ?? this.descricao,
    valor: valor ?? this.valor,
    data: data ?? this.data,
    categoria: categoria.present ? categoria.value : this.categoria,
    pagoPorId: pagoPorId ?? this.pagoPorId,
    pagoPorNome: pagoPorNome ?? this.pagoPorNome,
    estadoSync: estadoSync ?? this.estadoSync,
    chaveIdempotencia: chaveIdempotencia.present
        ? chaveIdempotencia.value
        : this.chaveIdempotencia,
  );
  DespesaLinha copyWithCompanion(DespesasCompanion data) {
    return DespesaLinha(
      idLocal: data.idLocal.present ? data.idLocal.value : this.idLocal,
      idRemoto: data.idRemoto.present ? data.idRemoto.value : this.idRemoto,
      grupoLocal: data.grupoLocal.present
          ? data.grupoLocal.value
          : this.grupoLocal,
      descricao: data.descricao.present ? data.descricao.value : this.descricao,
      valor: data.valor.present ? data.valor.value : this.valor,
      data: data.data.present ? data.data.value : this.data,
      categoria: data.categoria.present ? data.categoria.value : this.categoria,
      pagoPorId: data.pagoPorId.present ? data.pagoPorId.value : this.pagoPorId,
      pagoPorNome: data.pagoPorNome.present
          ? data.pagoPorNome.value
          : this.pagoPorNome,
      estadoSync: data.estadoSync.present
          ? data.estadoSync.value
          : this.estadoSync,
      chaveIdempotencia: data.chaveIdempotencia.present
          ? data.chaveIdempotencia.value
          : this.chaveIdempotencia,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DespesaLinha(')
          ..write('idLocal: $idLocal, ')
          ..write('idRemoto: $idRemoto, ')
          ..write('grupoLocal: $grupoLocal, ')
          ..write('descricao: $descricao, ')
          ..write('valor: $valor, ')
          ..write('data: $data, ')
          ..write('categoria: $categoria, ')
          ..write('pagoPorId: $pagoPorId, ')
          ..write('pagoPorNome: $pagoPorNome, ')
          ..write('estadoSync: $estadoSync, ')
          ..write('chaveIdempotencia: $chaveIdempotencia')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    idLocal,
    idRemoto,
    grupoLocal,
    descricao,
    valor,
    data,
    categoria,
    pagoPorId,
    pagoPorNome,
    estadoSync,
    chaveIdempotencia,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DespesaLinha &&
          other.idLocal == this.idLocal &&
          other.idRemoto == this.idRemoto &&
          other.grupoLocal == this.grupoLocal &&
          other.descricao == this.descricao &&
          other.valor == this.valor &&
          other.data == this.data &&
          other.categoria == this.categoria &&
          other.pagoPorId == this.pagoPorId &&
          other.pagoPorNome == this.pagoPorNome &&
          other.estadoSync == this.estadoSync &&
          other.chaveIdempotencia == this.chaveIdempotencia);
}

class DespesasCompanion extends UpdateCompanion<DespesaLinha> {
  final Value<int> idLocal;
  final Value<int?> idRemoto;
  final Value<int> grupoLocal;
  final Value<String> descricao;
  final Value<double> valor;
  final Value<DateTime> data;
  final Value<String?> categoria;
  final Value<int> pagoPorId;
  final Value<String> pagoPorNome;
  final Value<EstadoSync> estadoSync;
  final Value<String?> chaveIdempotencia;
  const DespesasCompanion({
    this.idLocal = const Value.absent(),
    this.idRemoto = const Value.absent(),
    this.grupoLocal = const Value.absent(),
    this.descricao = const Value.absent(),
    this.valor = const Value.absent(),
    this.data = const Value.absent(),
    this.categoria = const Value.absent(),
    this.pagoPorId = const Value.absent(),
    this.pagoPorNome = const Value.absent(),
    this.estadoSync = const Value.absent(),
    this.chaveIdempotencia = const Value.absent(),
  });
  DespesasCompanion.insert({
    this.idLocal = const Value.absent(),
    this.idRemoto = const Value.absent(),
    required int grupoLocal,
    required String descricao,
    required double valor,
    required DateTime data,
    this.categoria = const Value.absent(),
    required int pagoPorId,
    required String pagoPorNome,
    required EstadoSync estadoSync,
    this.chaveIdempotencia = const Value.absent(),
  }) : grupoLocal = Value(grupoLocal),
       descricao = Value(descricao),
       valor = Value(valor),
       data = Value(data),
       pagoPorId = Value(pagoPorId),
       pagoPorNome = Value(pagoPorNome),
       estadoSync = Value(estadoSync);
  static Insertable<DespesaLinha> custom({
    Expression<int>? idLocal,
    Expression<int>? idRemoto,
    Expression<int>? grupoLocal,
    Expression<String>? descricao,
    Expression<double>? valor,
    Expression<DateTime>? data,
    Expression<String>? categoria,
    Expression<int>? pagoPorId,
    Expression<String>? pagoPorNome,
    Expression<String>? estadoSync,
    Expression<String>? chaveIdempotencia,
  }) {
    return RawValuesInsertable({
      if (idLocal != null) 'id_local': idLocal,
      if (idRemoto != null) 'id_remoto': idRemoto,
      if (grupoLocal != null) 'grupo_local': grupoLocal,
      if (descricao != null) 'descricao': descricao,
      if (valor != null) 'valor': valor,
      if (data != null) 'data': data,
      if (categoria != null) 'categoria': categoria,
      if (pagoPorId != null) 'pago_por_id': pagoPorId,
      if (pagoPorNome != null) 'pago_por_nome': pagoPorNome,
      if (estadoSync != null) 'estado_sync': estadoSync,
      if (chaveIdempotencia != null) 'chave_idempotencia': chaveIdempotencia,
    });
  }

  DespesasCompanion copyWith({
    Value<int>? idLocal,
    Value<int?>? idRemoto,
    Value<int>? grupoLocal,
    Value<String>? descricao,
    Value<double>? valor,
    Value<DateTime>? data,
    Value<String?>? categoria,
    Value<int>? pagoPorId,
    Value<String>? pagoPorNome,
    Value<EstadoSync>? estadoSync,
    Value<String?>? chaveIdempotencia,
  }) {
    return DespesasCompanion(
      idLocal: idLocal ?? this.idLocal,
      idRemoto: idRemoto ?? this.idRemoto,
      grupoLocal: grupoLocal ?? this.grupoLocal,
      descricao: descricao ?? this.descricao,
      valor: valor ?? this.valor,
      data: data ?? this.data,
      categoria: categoria ?? this.categoria,
      pagoPorId: pagoPorId ?? this.pagoPorId,
      pagoPorNome: pagoPorNome ?? this.pagoPorNome,
      estadoSync: estadoSync ?? this.estadoSync,
      chaveIdempotencia: chaveIdempotencia ?? this.chaveIdempotencia,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (idLocal.present) {
      map['id_local'] = Variable<int>(idLocal.value);
    }
    if (idRemoto.present) {
      map['id_remoto'] = Variable<int>(idRemoto.value);
    }
    if (grupoLocal.present) {
      map['grupo_local'] = Variable<int>(grupoLocal.value);
    }
    if (descricao.present) {
      map['descricao'] = Variable<String>(descricao.value);
    }
    if (valor.present) {
      map['valor'] = Variable<double>(valor.value);
    }
    if (data.present) {
      map['data'] = Variable<DateTime>(data.value);
    }
    if (categoria.present) {
      map['categoria'] = Variable<String>(categoria.value);
    }
    if (pagoPorId.present) {
      map['pago_por_id'] = Variable<int>(pagoPorId.value);
    }
    if (pagoPorNome.present) {
      map['pago_por_nome'] = Variable<String>(pagoPorNome.value);
    }
    if (estadoSync.present) {
      map['estado_sync'] = Variable<String>(
        $DespesasTable.$converterestadoSync.toSql(estadoSync.value),
      );
    }
    if (chaveIdempotencia.present) {
      map['chave_idempotencia'] = Variable<String>(chaveIdempotencia.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DespesasCompanion(')
          ..write('idLocal: $idLocal, ')
          ..write('idRemoto: $idRemoto, ')
          ..write('grupoLocal: $grupoLocal, ')
          ..write('descricao: $descricao, ')
          ..write('valor: $valor, ')
          ..write('data: $data, ')
          ..write('categoria: $categoria, ')
          ..write('pagoPorId: $pagoPorId, ')
          ..write('pagoPorNome: $pagoPorNome, ')
          ..write('estadoSync: $estadoSync, ')
          ..write('chaveIdempotencia: $chaveIdempotencia')
          ..write(')'))
        .toString();
  }
}

class $DespesaParticipantesTable extends DespesaParticipantes
    with TableInfo<$DespesaParticipantesTable, DespesaParticipanteLinha> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DespesaParticipantesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idDespesaLocalMeta = const VerificationMeta(
    'idDespesaLocal',
  );
  @override
  late final GeneratedColumn<int> idDespesaLocal = GeneratedColumn<int>(
    'id_despesa_local',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES despesas (id_local) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _usuarioIdMeta = const VerificationMeta(
    'usuarioId',
  );
  @override
  late final GeneratedColumn<int> usuarioId = GeneratedColumn<int>(
    'usuario_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [idDespesaLocal, usuarioId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'despesa_participantes';
  @override
  VerificationContext validateIntegrity(
    Insertable<DespesaParticipanteLinha> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id_despesa_local')) {
      context.handle(
        _idDespesaLocalMeta,
        idDespesaLocal.isAcceptableOrUnknown(
          data['id_despesa_local']!,
          _idDespesaLocalMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_idDespesaLocalMeta);
    }
    if (data.containsKey('usuario_id')) {
      context.handle(
        _usuarioIdMeta,
        usuarioId.isAcceptableOrUnknown(data['usuario_id']!, _usuarioIdMeta),
      );
    } else if (isInserting) {
      context.missing(_usuarioIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {idDespesaLocal, usuarioId};
  @override
  DespesaParticipanteLinha map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DespesaParticipanteLinha(
      idDespesaLocal: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id_despesa_local'],
      )!,
      usuarioId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}usuario_id'],
      )!,
    );
  }

  @override
  $DespesaParticipantesTable createAlias(String alias) {
    return $DespesaParticipantesTable(attachedDatabase, alias);
  }
}

class DespesaParticipanteLinha extends DataClass
    implements Insertable<DespesaParticipanteLinha> {
  final int idDespesaLocal;
  final int usuarioId;
  const DespesaParticipanteLinha({
    required this.idDespesaLocal,
    required this.usuarioId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id_despesa_local'] = Variable<int>(idDespesaLocal);
    map['usuario_id'] = Variable<int>(usuarioId);
    return map;
  }

  DespesaParticipantesCompanion toCompanion(bool nullToAbsent) {
    return DespesaParticipantesCompanion(
      idDespesaLocal: Value(idDespesaLocal),
      usuarioId: Value(usuarioId),
    );
  }

  factory DespesaParticipanteLinha.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DespesaParticipanteLinha(
      idDespesaLocal: serializer.fromJson<int>(json['idDespesaLocal']),
      usuarioId: serializer.fromJson<int>(json['usuarioId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'idDespesaLocal': serializer.toJson<int>(idDespesaLocal),
      'usuarioId': serializer.toJson<int>(usuarioId),
    };
  }

  DespesaParticipanteLinha copyWith({int? idDespesaLocal, int? usuarioId}) =>
      DespesaParticipanteLinha(
        idDespesaLocal: idDespesaLocal ?? this.idDespesaLocal,
        usuarioId: usuarioId ?? this.usuarioId,
      );
  DespesaParticipanteLinha copyWithCompanion(
    DespesaParticipantesCompanion data,
  ) {
    return DespesaParticipanteLinha(
      idDespesaLocal: data.idDespesaLocal.present
          ? data.idDespesaLocal.value
          : this.idDespesaLocal,
      usuarioId: data.usuarioId.present ? data.usuarioId.value : this.usuarioId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DespesaParticipanteLinha(')
          ..write('idDespesaLocal: $idDespesaLocal, ')
          ..write('usuarioId: $usuarioId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(idDespesaLocal, usuarioId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DespesaParticipanteLinha &&
          other.idDespesaLocal == this.idDespesaLocal &&
          other.usuarioId == this.usuarioId);
}

class DespesaParticipantesCompanion
    extends UpdateCompanion<DespesaParticipanteLinha> {
  final Value<int> idDespesaLocal;
  final Value<int> usuarioId;
  final Value<int> rowid;
  const DespesaParticipantesCompanion({
    this.idDespesaLocal = const Value.absent(),
    this.usuarioId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DespesaParticipantesCompanion.insert({
    required int idDespesaLocal,
    required int usuarioId,
    this.rowid = const Value.absent(),
  }) : idDespesaLocal = Value(idDespesaLocal),
       usuarioId = Value(usuarioId);
  static Insertable<DespesaParticipanteLinha> custom({
    Expression<int>? idDespesaLocal,
    Expression<int>? usuarioId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (idDespesaLocal != null) 'id_despesa_local': idDespesaLocal,
      if (usuarioId != null) 'usuario_id': usuarioId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DespesaParticipantesCompanion copyWith({
    Value<int>? idDespesaLocal,
    Value<int>? usuarioId,
    Value<int>? rowid,
  }) {
    return DespesaParticipantesCompanion(
      idDespesaLocal: idDespesaLocal ?? this.idDespesaLocal,
      usuarioId: usuarioId ?? this.usuarioId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (idDespesaLocal.present) {
      map['id_despesa_local'] = Variable<int>(idDespesaLocal.value);
    }
    if (usuarioId.present) {
      map['usuario_id'] = Variable<int>(usuarioId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DespesaParticipantesCompanion(')
          ..write('idDespesaLocal: $idDespesaLocal, ')
          ..write('usuarioId: $usuarioId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PagamentosTable extends Pagamentos
    with TableInfo<$PagamentosTable, PagamentoLinha> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PagamentosTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idLocalMeta = const VerificationMeta(
    'idLocal',
  );
  @override
  late final GeneratedColumn<int> idLocal = GeneratedColumn<int>(
    'id_local',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _idRemotoMeta = const VerificationMeta(
    'idRemoto',
  );
  @override
  late final GeneratedColumn<int> idRemoto = GeneratedColumn<int>(
    'id_remoto',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _grupoLocalMeta = const VerificationMeta(
    'grupoLocal',
  );
  @override
  late final GeneratedColumn<int> grupoLocal = GeneratedColumn<int>(
    'grupo_local',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valorMeta = const VerificationMeta('valor');
  @override
  late final GeneratedColumn<double> valor = GeneratedColumn<double>(
    'valor',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dataMeta = const VerificationMeta('data');
  @override
  late final GeneratedColumn<DateTime> data = GeneratedColumn<DateTime>(
    'data',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pagadorIdMeta = const VerificationMeta(
    'pagadorId',
  );
  @override
  late final GeneratedColumn<int> pagadorId = GeneratedColumn<int>(
    'pagador_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pagadorNomeMeta = const VerificationMeta(
    'pagadorNome',
  );
  @override
  late final GeneratedColumn<String> pagadorNome = GeneratedColumn<String>(
    'pagador_nome',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _recebedorIdMeta = const VerificationMeta(
    'recebedorId',
  );
  @override
  late final GeneratedColumn<int> recebedorId = GeneratedColumn<int>(
    'recebedor_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _recebedorNomeMeta = const VerificationMeta(
    'recebedorNome',
  );
  @override
  late final GeneratedColumn<String> recebedorNome = GeneratedColumn<String>(
    'recebedor_nome',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<StatusPagamento, String> status =
      GeneratedColumn<String>(
        'status',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant("aguardandoConfirmacao"),
      ).withConverter<StatusPagamento>($PagamentosTable.$converterstatus);
  @override
  late final GeneratedColumnWithTypeConverter<EstadoSync, String> estadoSync =
      GeneratedColumn<String>(
        'estado_sync',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<EstadoSync>($PagamentosTable.$converterestadoSync);
  static const VerificationMeta _chaveIdempotenciaMeta = const VerificationMeta(
    'chaveIdempotencia',
  );
  @override
  late final GeneratedColumn<String> chaveIdempotencia =
      GeneratedColumn<String>(
        'chave_idempotencia',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  @override
  List<GeneratedColumn> get $columns => [
    idLocal,
    idRemoto,
    grupoLocal,
    valor,
    data,
    pagadorId,
    pagadorNome,
    recebedorId,
    recebedorNome,
    status,
    estadoSync,
    chaveIdempotencia,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'pagamentos';
  @override
  VerificationContext validateIntegrity(
    Insertable<PagamentoLinha> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id_local')) {
      context.handle(
        _idLocalMeta,
        idLocal.isAcceptableOrUnknown(data['id_local']!, _idLocalMeta),
      );
    }
    if (data.containsKey('id_remoto')) {
      context.handle(
        _idRemotoMeta,
        idRemoto.isAcceptableOrUnknown(data['id_remoto']!, _idRemotoMeta),
      );
    }
    if (data.containsKey('grupo_local')) {
      context.handle(
        _grupoLocalMeta,
        grupoLocal.isAcceptableOrUnknown(data['grupo_local']!, _grupoLocalMeta),
      );
    } else if (isInserting) {
      context.missing(_grupoLocalMeta);
    }
    if (data.containsKey('valor')) {
      context.handle(
        _valorMeta,
        valor.isAcceptableOrUnknown(data['valor']!, _valorMeta),
      );
    } else if (isInserting) {
      context.missing(_valorMeta);
    }
    if (data.containsKey('data')) {
      context.handle(
        _dataMeta,
        this.data.isAcceptableOrUnknown(data['data']!, _dataMeta),
      );
    } else if (isInserting) {
      context.missing(_dataMeta);
    }
    if (data.containsKey('pagador_id')) {
      context.handle(
        _pagadorIdMeta,
        pagadorId.isAcceptableOrUnknown(data['pagador_id']!, _pagadorIdMeta),
      );
    } else if (isInserting) {
      context.missing(_pagadorIdMeta);
    }
    if (data.containsKey('pagador_nome')) {
      context.handle(
        _pagadorNomeMeta,
        pagadorNome.isAcceptableOrUnknown(
          data['pagador_nome']!,
          _pagadorNomeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_pagadorNomeMeta);
    }
    if (data.containsKey('recebedor_id')) {
      context.handle(
        _recebedorIdMeta,
        recebedorId.isAcceptableOrUnknown(
          data['recebedor_id']!,
          _recebedorIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_recebedorIdMeta);
    }
    if (data.containsKey('recebedor_nome')) {
      context.handle(
        _recebedorNomeMeta,
        recebedorNome.isAcceptableOrUnknown(
          data['recebedor_nome']!,
          _recebedorNomeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_recebedorNomeMeta);
    }
    if (data.containsKey('chave_idempotencia')) {
      context.handle(
        _chaveIdempotenciaMeta,
        chaveIdempotencia.isAcceptableOrUnknown(
          data['chave_idempotencia']!,
          _chaveIdempotenciaMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {idLocal};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {grupoLocal, idRemoto},
  ];
  @override
  PagamentoLinha map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PagamentoLinha(
      idLocal: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id_local'],
      )!,
      idRemoto: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id_remoto'],
      ),
      grupoLocal: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}grupo_local'],
      )!,
      valor: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}valor'],
      )!,
      data: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}data'],
      )!,
      pagadorId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}pagador_id'],
      )!,
      pagadorNome: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pagador_nome'],
      )!,
      recebedorId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}recebedor_id'],
      )!,
      recebedorNome: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}recebedor_nome'],
      )!,
      status: $PagamentosTable.$converterstatus.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}status'],
        )!,
      ),
      estadoSync: $PagamentosTable.$converterestadoSync.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}estado_sync'],
        )!,
      ),
      chaveIdempotencia: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}chave_idempotencia'],
      ),
    );
  }

  @override
  $PagamentosTable createAlias(String alias) {
    return $PagamentosTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<StatusPagamento, String, String> $converterstatus =
      const EnumNameConverter<StatusPagamento>(StatusPagamento.values);
  static JsonTypeConverter2<EstadoSync, String, String> $converterestadoSync =
      const EnumNameConverter<EstadoSync>(EstadoSync.values);
}

class PagamentoLinha extends DataClass implements Insertable<PagamentoLinha> {
  final int idLocal;
  final int? idRemoto;
  final int grupoLocal;
  final double valor;
  final DateTime data;
  final int pagadorId;
  final String pagadorNome;
  final int recebedorId;
  final String recebedorNome;
  final StatusPagamento status;
  final EstadoSync estadoSync;
  final String? chaveIdempotencia;
  const PagamentoLinha({
    required this.idLocal,
    this.idRemoto,
    required this.grupoLocal,
    required this.valor,
    required this.data,
    required this.pagadorId,
    required this.pagadorNome,
    required this.recebedorId,
    required this.recebedorNome,
    required this.status,
    required this.estadoSync,
    this.chaveIdempotencia,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id_local'] = Variable<int>(idLocal);
    if (!nullToAbsent || idRemoto != null) {
      map['id_remoto'] = Variable<int>(idRemoto);
    }
    map['grupo_local'] = Variable<int>(grupoLocal);
    map['valor'] = Variable<double>(valor);
    map['data'] = Variable<DateTime>(data);
    map['pagador_id'] = Variable<int>(pagadorId);
    map['pagador_nome'] = Variable<String>(pagadorNome);
    map['recebedor_id'] = Variable<int>(recebedorId);
    map['recebedor_nome'] = Variable<String>(recebedorNome);
    {
      map['status'] = Variable<String>(
        $PagamentosTable.$converterstatus.toSql(status),
      );
    }
    {
      map['estado_sync'] = Variable<String>(
        $PagamentosTable.$converterestadoSync.toSql(estadoSync),
      );
    }
    if (!nullToAbsent || chaveIdempotencia != null) {
      map['chave_idempotencia'] = Variable<String>(chaveIdempotencia);
    }
    return map;
  }

  PagamentosCompanion toCompanion(bool nullToAbsent) {
    return PagamentosCompanion(
      idLocal: Value(idLocal),
      idRemoto: idRemoto == null && nullToAbsent
          ? const Value.absent()
          : Value(idRemoto),
      grupoLocal: Value(grupoLocal),
      valor: Value(valor),
      data: Value(data),
      pagadorId: Value(pagadorId),
      pagadorNome: Value(pagadorNome),
      recebedorId: Value(recebedorId),
      recebedorNome: Value(recebedorNome),
      status: Value(status),
      estadoSync: Value(estadoSync),
      chaveIdempotencia: chaveIdempotencia == null && nullToAbsent
          ? const Value.absent()
          : Value(chaveIdempotencia),
    );
  }

  factory PagamentoLinha.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PagamentoLinha(
      idLocal: serializer.fromJson<int>(json['idLocal']),
      idRemoto: serializer.fromJson<int?>(json['idRemoto']),
      grupoLocal: serializer.fromJson<int>(json['grupoLocal']),
      valor: serializer.fromJson<double>(json['valor']),
      data: serializer.fromJson<DateTime>(json['data']),
      pagadorId: serializer.fromJson<int>(json['pagadorId']),
      pagadorNome: serializer.fromJson<String>(json['pagadorNome']),
      recebedorId: serializer.fromJson<int>(json['recebedorId']),
      recebedorNome: serializer.fromJson<String>(json['recebedorNome']),
      status: $PagamentosTable.$converterstatus.fromJson(
        serializer.fromJson<String>(json['status']),
      ),
      estadoSync: $PagamentosTable.$converterestadoSync.fromJson(
        serializer.fromJson<String>(json['estadoSync']),
      ),
      chaveIdempotencia: serializer.fromJson<String?>(
        json['chaveIdempotencia'],
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'idLocal': serializer.toJson<int>(idLocal),
      'idRemoto': serializer.toJson<int?>(idRemoto),
      'grupoLocal': serializer.toJson<int>(grupoLocal),
      'valor': serializer.toJson<double>(valor),
      'data': serializer.toJson<DateTime>(data),
      'pagadorId': serializer.toJson<int>(pagadorId),
      'pagadorNome': serializer.toJson<String>(pagadorNome),
      'recebedorId': serializer.toJson<int>(recebedorId),
      'recebedorNome': serializer.toJson<String>(recebedorNome),
      'status': serializer.toJson<String>(
        $PagamentosTable.$converterstatus.toJson(status),
      ),
      'estadoSync': serializer.toJson<String>(
        $PagamentosTable.$converterestadoSync.toJson(estadoSync),
      ),
      'chaveIdempotencia': serializer.toJson<String?>(chaveIdempotencia),
    };
  }

  PagamentoLinha copyWith({
    int? idLocal,
    Value<int?> idRemoto = const Value.absent(),
    int? grupoLocal,
    double? valor,
    DateTime? data,
    int? pagadorId,
    String? pagadorNome,
    int? recebedorId,
    String? recebedorNome,
    StatusPagamento? status,
    EstadoSync? estadoSync,
    Value<String?> chaveIdempotencia = const Value.absent(),
  }) => PagamentoLinha(
    idLocal: idLocal ?? this.idLocal,
    idRemoto: idRemoto.present ? idRemoto.value : this.idRemoto,
    grupoLocal: grupoLocal ?? this.grupoLocal,
    valor: valor ?? this.valor,
    data: data ?? this.data,
    pagadorId: pagadorId ?? this.pagadorId,
    pagadorNome: pagadorNome ?? this.pagadorNome,
    recebedorId: recebedorId ?? this.recebedorId,
    recebedorNome: recebedorNome ?? this.recebedorNome,
    status: status ?? this.status,
    estadoSync: estadoSync ?? this.estadoSync,
    chaveIdempotencia: chaveIdempotencia.present
        ? chaveIdempotencia.value
        : this.chaveIdempotencia,
  );
  PagamentoLinha copyWithCompanion(PagamentosCompanion data) {
    return PagamentoLinha(
      idLocal: data.idLocal.present ? data.idLocal.value : this.idLocal,
      idRemoto: data.idRemoto.present ? data.idRemoto.value : this.idRemoto,
      grupoLocal: data.grupoLocal.present
          ? data.grupoLocal.value
          : this.grupoLocal,
      valor: data.valor.present ? data.valor.value : this.valor,
      data: data.data.present ? data.data.value : this.data,
      pagadorId: data.pagadorId.present ? data.pagadorId.value : this.pagadorId,
      pagadorNome: data.pagadorNome.present
          ? data.pagadorNome.value
          : this.pagadorNome,
      recebedorId: data.recebedorId.present
          ? data.recebedorId.value
          : this.recebedorId,
      recebedorNome: data.recebedorNome.present
          ? data.recebedorNome.value
          : this.recebedorNome,
      status: data.status.present ? data.status.value : this.status,
      estadoSync: data.estadoSync.present
          ? data.estadoSync.value
          : this.estadoSync,
      chaveIdempotencia: data.chaveIdempotencia.present
          ? data.chaveIdempotencia.value
          : this.chaveIdempotencia,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PagamentoLinha(')
          ..write('idLocal: $idLocal, ')
          ..write('idRemoto: $idRemoto, ')
          ..write('grupoLocal: $grupoLocal, ')
          ..write('valor: $valor, ')
          ..write('data: $data, ')
          ..write('pagadorId: $pagadorId, ')
          ..write('pagadorNome: $pagadorNome, ')
          ..write('recebedorId: $recebedorId, ')
          ..write('recebedorNome: $recebedorNome, ')
          ..write('status: $status, ')
          ..write('estadoSync: $estadoSync, ')
          ..write('chaveIdempotencia: $chaveIdempotencia')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    idLocal,
    idRemoto,
    grupoLocal,
    valor,
    data,
    pagadorId,
    pagadorNome,
    recebedorId,
    recebedorNome,
    status,
    estadoSync,
    chaveIdempotencia,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PagamentoLinha &&
          other.idLocal == this.idLocal &&
          other.idRemoto == this.idRemoto &&
          other.grupoLocal == this.grupoLocal &&
          other.valor == this.valor &&
          other.data == this.data &&
          other.pagadorId == this.pagadorId &&
          other.pagadorNome == this.pagadorNome &&
          other.recebedorId == this.recebedorId &&
          other.recebedorNome == this.recebedorNome &&
          other.status == this.status &&
          other.estadoSync == this.estadoSync &&
          other.chaveIdempotencia == this.chaveIdempotencia);
}

class PagamentosCompanion extends UpdateCompanion<PagamentoLinha> {
  final Value<int> idLocal;
  final Value<int?> idRemoto;
  final Value<int> grupoLocal;
  final Value<double> valor;
  final Value<DateTime> data;
  final Value<int> pagadorId;
  final Value<String> pagadorNome;
  final Value<int> recebedorId;
  final Value<String> recebedorNome;
  final Value<StatusPagamento> status;
  final Value<EstadoSync> estadoSync;
  final Value<String?> chaveIdempotencia;
  const PagamentosCompanion({
    this.idLocal = const Value.absent(),
    this.idRemoto = const Value.absent(),
    this.grupoLocal = const Value.absent(),
    this.valor = const Value.absent(),
    this.data = const Value.absent(),
    this.pagadorId = const Value.absent(),
    this.pagadorNome = const Value.absent(),
    this.recebedorId = const Value.absent(),
    this.recebedorNome = const Value.absent(),
    this.status = const Value.absent(),
    this.estadoSync = const Value.absent(),
    this.chaveIdempotencia = const Value.absent(),
  });
  PagamentosCompanion.insert({
    this.idLocal = const Value.absent(),
    this.idRemoto = const Value.absent(),
    required int grupoLocal,
    required double valor,
    required DateTime data,
    required int pagadorId,
    required String pagadorNome,
    required int recebedorId,
    required String recebedorNome,
    this.status = const Value.absent(),
    required EstadoSync estadoSync,
    this.chaveIdempotencia = const Value.absent(),
  }) : grupoLocal = Value(grupoLocal),
       valor = Value(valor),
       data = Value(data),
       pagadorId = Value(pagadorId),
       pagadorNome = Value(pagadorNome),
       recebedorId = Value(recebedorId),
       recebedorNome = Value(recebedorNome),
       estadoSync = Value(estadoSync);
  static Insertable<PagamentoLinha> custom({
    Expression<int>? idLocal,
    Expression<int>? idRemoto,
    Expression<int>? grupoLocal,
    Expression<double>? valor,
    Expression<DateTime>? data,
    Expression<int>? pagadorId,
    Expression<String>? pagadorNome,
    Expression<int>? recebedorId,
    Expression<String>? recebedorNome,
    Expression<String>? status,
    Expression<String>? estadoSync,
    Expression<String>? chaveIdempotencia,
  }) {
    return RawValuesInsertable({
      if (idLocal != null) 'id_local': idLocal,
      if (idRemoto != null) 'id_remoto': idRemoto,
      if (grupoLocal != null) 'grupo_local': grupoLocal,
      if (valor != null) 'valor': valor,
      if (data != null) 'data': data,
      if (pagadorId != null) 'pagador_id': pagadorId,
      if (pagadorNome != null) 'pagador_nome': pagadorNome,
      if (recebedorId != null) 'recebedor_id': recebedorId,
      if (recebedorNome != null) 'recebedor_nome': recebedorNome,
      if (status != null) 'status': status,
      if (estadoSync != null) 'estado_sync': estadoSync,
      if (chaveIdempotencia != null) 'chave_idempotencia': chaveIdempotencia,
    });
  }

  PagamentosCompanion copyWith({
    Value<int>? idLocal,
    Value<int?>? idRemoto,
    Value<int>? grupoLocal,
    Value<double>? valor,
    Value<DateTime>? data,
    Value<int>? pagadorId,
    Value<String>? pagadorNome,
    Value<int>? recebedorId,
    Value<String>? recebedorNome,
    Value<StatusPagamento>? status,
    Value<EstadoSync>? estadoSync,
    Value<String?>? chaveIdempotencia,
  }) {
    return PagamentosCompanion(
      idLocal: idLocal ?? this.idLocal,
      idRemoto: idRemoto ?? this.idRemoto,
      grupoLocal: grupoLocal ?? this.grupoLocal,
      valor: valor ?? this.valor,
      data: data ?? this.data,
      pagadorId: pagadorId ?? this.pagadorId,
      pagadorNome: pagadorNome ?? this.pagadorNome,
      recebedorId: recebedorId ?? this.recebedorId,
      recebedorNome: recebedorNome ?? this.recebedorNome,
      status: status ?? this.status,
      estadoSync: estadoSync ?? this.estadoSync,
      chaveIdempotencia: chaveIdempotencia ?? this.chaveIdempotencia,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (idLocal.present) {
      map['id_local'] = Variable<int>(idLocal.value);
    }
    if (idRemoto.present) {
      map['id_remoto'] = Variable<int>(idRemoto.value);
    }
    if (grupoLocal.present) {
      map['grupo_local'] = Variable<int>(grupoLocal.value);
    }
    if (valor.present) {
      map['valor'] = Variable<double>(valor.value);
    }
    if (data.present) {
      map['data'] = Variable<DateTime>(data.value);
    }
    if (pagadorId.present) {
      map['pagador_id'] = Variable<int>(pagadorId.value);
    }
    if (pagadorNome.present) {
      map['pagador_nome'] = Variable<String>(pagadorNome.value);
    }
    if (recebedorId.present) {
      map['recebedor_id'] = Variable<int>(recebedorId.value);
    }
    if (recebedorNome.present) {
      map['recebedor_nome'] = Variable<String>(recebedorNome.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(
        $PagamentosTable.$converterstatus.toSql(status.value),
      );
    }
    if (estadoSync.present) {
      map['estado_sync'] = Variable<String>(
        $PagamentosTable.$converterestadoSync.toSql(estadoSync.value),
      );
    }
    if (chaveIdempotencia.present) {
      map['chave_idempotencia'] = Variable<String>(chaveIdempotencia.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PagamentosCompanion(')
          ..write('idLocal: $idLocal, ')
          ..write('idRemoto: $idRemoto, ')
          ..write('grupoLocal: $grupoLocal, ')
          ..write('valor: $valor, ')
          ..write('data: $data, ')
          ..write('pagadorId: $pagadorId, ')
          ..write('pagadorNome: $pagadorNome, ')
          ..write('recebedorId: $recebedorId, ')
          ..write('recebedorNome: $recebedorNome, ')
          ..write('status: $status, ')
          ..write('estadoSync: $estadoSync, ')
          ..write('chaveIdempotencia: $chaveIdempotencia')
          ..write(')'))
        .toString();
  }
}

class $LembretesTable extends Lembretes
    with TableInfo<$LembretesTable, LembreteLinha> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LembretesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _grupoLocalMeta = const VerificationMeta(
    'grupoLocal',
  );
  @override
  late final GeneratedColumn<int> grupoLocal = GeneratedColumn<int>(
    'grupo_local',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES grupos (id_local) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _devedorIdMeta = const VerificationMeta(
    'devedorId',
  );
  @override
  late final GeneratedColumn<int> devedorId = GeneratedColumn<int>(
    'devedor_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _enviadoEmMeta = const VerificationMeta(
    'enviadoEm',
  );
  @override
  late final GeneratedColumn<DateTime> enviadoEm = GeneratedColumn<DateTime>(
    'enviado_em',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [grupoLocal, devedorId, enviadoEm];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'lembretes';
  @override
  VerificationContext validateIntegrity(
    Insertable<LembreteLinha> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('grupo_local')) {
      context.handle(
        _grupoLocalMeta,
        grupoLocal.isAcceptableOrUnknown(data['grupo_local']!, _grupoLocalMeta),
      );
    } else if (isInserting) {
      context.missing(_grupoLocalMeta);
    }
    if (data.containsKey('devedor_id')) {
      context.handle(
        _devedorIdMeta,
        devedorId.isAcceptableOrUnknown(data['devedor_id']!, _devedorIdMeta),
      );
    } else if (isInserting) {
      context.missing(_devedorIdMeta);
    }
    if (data.containsKey('enviado_em')) {
      context.handle(
        _enviadoEmMeta,
        enviadoEm.isAcceptableOrUnknown(data['enviado_em']!, _enviadoEmMeta),
      );
    } else if (isInserting) {
      context.missing(_enviadoEmMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {grupoLocal, devedorId};
  @override
  LembreteLinha map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LembreteLinha(
      grupoLocal: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}grupo_local'],
      )!,
      devedorId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}devedor_id'],
      )!,
      enviadoEm: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}enviado_em'],
      )!,
    );
  }

  @override
  $LembretesTable createAlias(String alias) {
    return $LembretesTable(attachedDatabase, alias);
  }
}

class LembreteLinha extends DataClass implements Insertable<LembreteLinha> {
  final int grupoLocal;
  final int devedorId;
  final DateTime enviadoEm;
  const LembreteLinha({
    required this.grupoLocal,
    required this.devedorId,
    required this.enviadoEm,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['grupo_local'] = Variable<int>(grupoLocal);
    map['devedor_id'] = Variable<int>(devedorId);
    map['enviado_em'] = Variable<DateTime>(enviadoEm);
    return map;
  }

  LembretesCompanion toCompanion(bool nullToAbsent) {
    return LembretesCompanion(
      grupoLocal: Value(grupoLocal),
      devedorId: Value(devedorId),
      enviadoEm: Value(enviadoEm),
    );
  }

  factory LembreteLinha.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LembreteLinha(
      grupoLocal: serializer.fromJson<int>(json['grupoLocal']),
      devedorId: serializer.fromJson<int>(json['devedorId']),
      enviadoEm: serializer.fromJson<DateTime>(json['enviadoEm']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'grupoLocal': serializer.toJson<int>(grupoLocal),
      'devedorId': serializer.toJson<int>(devedorId),
      'enviadoEm': serializer.toJson<DateTime>(enviadoEm),
    };
  }

  LembreteLinha copyWith({
    int? grupoLocal,
    int? devedorId,
    DateTime? enviadoEm,
  }) => LembreteLinha(
    grupoLocal: grupoLocal ?? this.grupoLocal,
    devedorId: devedorId ?? this.devedorId,
    enviadoEm: enviadoEm ?? this.enviadoEm,
  );
  LembreteLinha copyWithCompanion(LembretesCompanion data) {
    return LembreteLinha(
      grupoLocal: data.grupoLocal.present
          ? data.grupoLocal.value
          : this.grupoLocal,
      devedorId: data.devedorId.present ? data.devedorId.value : this.devedorId,
      enviadoEm: data.enviadoEm.present ? data.enviadoEm.value : this.enviadoEm,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LembreteLinha(')
          ..write('grupoLocal: $grupoLocal, ')
          ..write('devedorId: $devedorId, ')
          ..write('enviadoEm: $enviadoEm')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(grupoLocal, devedorId, enviadoEm);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LembreteLinha &&
          other.grupoLocal == this.grupoLocal &&
          other.devedorId == this.devedorId &&
          other.enviadoEm == this.enviadoEm);
}

class LembretesCompanion extends UpdateCompanion<LembreteLinha> {
  final Value<int> grupoLocal;
  final Value<int> devedorId;
  final Value<DateTime> enviadoEm;
  final Value<int> rowid;
  const LembretesCompanion({
    this.grupoLocal = const Value.absent(),
    this.devedorId = const Value.absent(),
    this.enviadoEm = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LembretesCompanion.insert({
    required int grupoLocal,
    required int devedorId,
    required DateTime enviadoEm,
    this.rowid = const Value.absent(),
  }) : grupoLocal = Value(grupoLocal),
       devedorId = Value(devedorId),
       enviadoEm = Value(enviadoEm);
  static Insertable<LembreteLinha> custom({
    Expression<int>? grupoLocal,
    Expression<int>? devedorId,
    Expression<DateTime>? enviadoEm,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (grupoLocal != null) 'grupo_local': grupoLocal,
      if (devedorId != null) 'devedor_id': devedorId,
      if (enviadoEm != null) 'enviado_em': enviadoEm,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LembretesCompanion copyWith({
    Value<int>? grupoLocal,
    Value<int>? devedorId,
    Value<DateTime>? enviadoEm,
    Value<int>? rowid,
  }) {
    return LembretesCompanion(
      grupoLocal: grupoLocal ?? this.grupoLocal,
      devedorId: devedorId ?? this.devedorId,
      enviadoEm: enviadoEm ?? this.enviadoEm,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (grupoLocal.present) {
      map['grupo_local'] = Variable<int>(grupoLocal.value);
    }
    if (devedorId.present) {
      map['devedor_id'] = Variable<int>(devedorId.value);
    }
    if (enviadoEm.present) {
      map['enviado_em'] = Variable<DateTime>(enviadoEm.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LembretesCompanion(')
          ..write('grupoLocal: $grupoLocal, ')
          ..write('devedorId: $devedorId, ')
          ..write('enviadoEm: $enviadoEm, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $GruposTable grupos = $GruposTable(this);
  late final $ParticipantesTable participantes = $ParticipantesTable(this);
  late final $DespesasTable despesas = $DespesasTable(this);
  late final $DespesaParticipantesTable despesaParticipantes =
      $DespesaParticipantesTable(this);
  late final $PagamentosTable pagamentos = $PagamentosTable(this);
  late final $LembretesTable lembretes = $LembretesTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    grupos,
    participantes,
    despesas,
    despesaParticipantes,
    pagamentos,
    lembretes,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'grupos',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('participantes', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'despesas',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('despesa_participantes', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'grupos',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('lembretes', kind: UpdateKind.delete)],
    ),
  ]);
}

typedef $$GruposTableCreateCompanionBuilder =
    GruposCompanion Function({
      Value<int> idLocal,
      Value<int?> idRemoto,
      required int usuarioId,
      required String nomeGrupo,
      Value<int?> donoId,
      Value<String?> donoNome,
      required EstadoSync estadoSync,
      Value<String?> chaveIdempotencia,
    });
typedef $$GruposTableUpdateCompanionBuilder =
    GruposCompanion Function({
      Value<int> idLocal,
      Value<int?> idRemoto,
      Value<int> usuarioId,
      Value<String> nomeGrupo,
      Value<int?> donoId,
      Value<String?> donoNome,
      Value<EstadoSync> estadoSync,
      Value<String?> chaveIdempotencia,
    });

final class $$GruposTableReferences
    extends BaseReferences<_$AppDatabase, $GruposTable, GrupoLinha> {
  $$GruposTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$ParticipantesTable, List<ParticipanteLinha>>
  _participantesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.participantes,
    aliasName: 'grupos__id_local__participantes__grupo_local',
  );

  $$ParticipantesTableProcessedTableManager get participantesRefs {
    final manager = $$ParticipantesTableTableManager($_db, $_db.participantes)
        .filter(
          (f) => f.grupoLocal.idLocal.sqlEquals($_itemColumn<int>('id_local')!),
        );

    final cache = $_typedResult.readTableOrNull(_participantesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$LembretesTable, List<LembreteLinha>>
  _lembretesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.lembretes,
    aliasName: 'grupos__id_local__lembretes__grupo_local',
  );

  $$LembretesTableProcessedTableManager get lembretesRefs {
    final manager = $$LembretesTableTableManager($_db, $_db.lembretes).filter(
      (f) => f.grupoLocal.idLocal.sqlEquals($_itemColumn<int>('id_local')!),
    );

    final cache = $_typedResult.readTableOrNull(_lembretesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$GruposTableFilterComposer
    extends Composer<_$AppDatabase, $GruposTable> {
  $$GruposTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get idLocal => $composableBuilder(
    column: $table.idLocal,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get idRemoto => $composableBuilder(
    column: $table.idRemoto,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get usuarioId => $composableBuilder(
    column: $table.usuarioId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nomeGrupo => $composableBuilder(
    column: $table.nomeGrupo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get donoId => $composableBuilder(
    column: $table.donoId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get donoNome => $composableBuilder(
    column: $table.donoNome,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<EstadoSync, EstadoSync, String>
  get estadoSync => $composableBuilder(
    column: $table.estadoSync,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get chaveIdempotencia => $composableBuilder(
    column: $table.chaveIdempotencia,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> participantesRefs(
    Expression<bool> Function($$ParticipantesTableFilterComposer f) f,
  ) {
    final $$ParticipantesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.idLocal,
      referencedTable: $db.participantes,
      getReferencedColumn: (t) => t.grupoLocal,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ParticipantesTableFilterComposer(
            $db: $db,
            $table: $db.participantes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> lembretesRefs(
    Expression<bool> Function($$LembretesTableFilterComposer f) f,
  ) {
    final $$LembretesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.idLocal,
      referencedTable: $db.lembretes,
      getReferencedColumn: (t) => t.grupoLocal,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LembretesTableFilterComposer(
            $db: $db,
            $table: $db.lembretes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$GruposTableOrderingComposer
    extends Composer<_$AppDatabase, $GruposTable> {
  $$GruposTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get idLocal => $composableBuilder(
    column: $table.idLocal,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get idRemoto => $composableBuilder(
    column: $table.idRemoto,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get usuarioId => $composableBuilder(
    column: $table.usuarioId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nomeGrupo => $composableBuilder(
    column: $table.nomeGrupo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get donoId => $composableBuilder(
    column: $table.donoId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get donoNome => $composableBuilder(
    column: $table.donoNome,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get estadoSync => $composableBuilder(
    column: $table.estadoSync,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get chaveIdempotencia => $composableBuilder(
    column: $table.chaveIdempotencia,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$GruposTableAnnotationComposer
    extends Composer<_$AppDatabase, $GruposTable> {
  $$GruposTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get idLocal =>
      $composableBuilder(column: $table.idLocal, builder: (column) => column);

  GeneratedColumn<int> get idRemoto =>
      $composableBuilder(column: $table.idRemoto, builder: (column) => column);

  GeneratedColumn<int> get usuarioId =>
      $composableBuilder(column: $table.usuarioId, builder: (column) => column);

  GeneratedColumn<String> get nomeGrupo =>
      $composableBuilder(column: $table.nomeGrupo, builder: (column) => column);

  GeneratedColumn<int> get donoId =>
      $composableBuilder(column: $table.donoId, builder: (column) => column);

  GeneratedColumn<String> get donoNome =>
      $composableBuilder(column: $table.donoNome, builder: (column) => column);

  GeneratedColumnWithTypeConverter<EstadoSync, String> get estadoSync =>
      $composableBuilder(
        column: $table.estadoSync,
        builder: (column) => column,
      );

  GeneratedColumn<String> get chaveIdempotencia => $composableBuilder(
    column: $table.chaveIdempotencia,
    builder: (column) => column,
  );

  Expression<T> participantesRefs<T extends Object>(
    Expression<T> Function($$ParticipantesTableAnnotationComposer a) f,
  ) {
    final $$ParticipantesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.idLocal,
      referencedTable: $db.participantes,
      getReferencedColumn: (t) => t.grupoLocal,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ParticipantesTableAnnotationComposer(
            $db: $db,
            $table: $db.participantes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> lembretesRefs<T extends Object>(
    Expression<T> Function($$LembretesTableAnnotationComposer a) f,
  ) {
    final $$LembretesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.idLocal,
      referencedTable: $db.lembretes,
      getReferencedColumn: (t) => t.grupoLocal,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LembretesTableAnnotationComposer(
            $db: $db,
            $table: $db.lembretes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$GruposTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $GruposTable,
          GrupoLinha,
          $$GruposTableFilterComposer,
          $$GruposTableOrderingComposer,
          $$GruposTableAnnotationComposer,
          $$GruposTableCreateCompanionBuilder,
          $$GruposTableUpdateCompanionBuilder,
          (GrupoLinha, $$GruposTableReferences),
          GrupoLinha,
          PrefetchHooks Function({bool participantesRefs, bool lembretesRefs})
        > {
  $$GruposTableTableManager(_$AppDatabase db, $GruposTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$GruposTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$GruposTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$GruposTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> idLocal = const Value.absent(),
                Value<int?> idRemoto = const Value.absent(),
                Value<int> usuarioId = const Value.absent(),
                Value<String> nomeGrupo = const Value.absent(),
                Value<int?> donoId = const Value.absent(),
                Value<String?> donoNome = const Value.absent(),
                Value<EstadoSync> estadoSync = const Value.absent(),
                Value<String?> chaveIdempotencia = const Value.absent(),
              }) => GruposCompanion(
                idLocal: idLocal,
                idRemoto: idRemoto,
                usuarioId: usuarioId,
                nomeGrupo: nomeGrupo,
                donoId: donoId,
                donoNome: donoNome,
                estadoSync: estadoSync,
                chaveIdempotencia: chaveIdempotencia,
              ),
          createCompanionCallback:
              ({
                Value<int> idLocal = const Value.absent(),
                Value<int?> idRemoto = const Value.absent(),
                required int usuarioId,
                required String nomeGrupo,
                Value<int?> donoId = const Value.absent(),
                Value<String?> donoNome = const Value.absent(),
                required EstadoSync estadoSync,
                Value<String?> chaveIdempotencia = const Value.absent(),
              }) => GruposCompanion.insert(
                idLocal: idLocal,
                idRemoto: idRemoto,
                usuarioId: usuarioId,
                nomeGrupo: nomeGrupo,
                donoId: donoId,
                donoNome: donoNome,
                estadoSync: estadoSync,
                chaveIdempotencia: chaveIdempotencia,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) =>
                    (e.readTable(table), $$GruposTableReferences(db, table, e)),
              )
              .toList(),
          prefetchHooksCallback:
              ({participantesRefs = false, lembretesRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (participantesRefs) db.participantes,
                    if (lembretesRefs) db.lembretes,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (participantesRefs)
                        await $_getPrefetchedData<
                          GrupoLinha,
                          $GruposTable,
                          ParticipanteLinha
                        >(
                          currentTable: table,
                          referencedTable: $$GruposTableReferences
                              ._participantesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$GruposTableReferences(
                                db,
                                table,
                                p0,
                              ).participantesRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.grupoLocal == item.idLocal,
                              ),
                          typedResults: items,
                        ),
                      if (lembretesRefs)
                        await $_getPrefetchedData<
                          GrupoLinha,
                          $GruposTable,
                          LembreteLinha
                        >(
                          currentTable: table,
                          referencedTable: $$GruposTableReferences
                              ._lembretesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$GruposTableReferences(
                                db,
                                table,
                                p0,
                              ).lembretesRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.grupoLocal == item.idLocal,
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

typedef $$GruposTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $GruposTable,
      GrupoLinha,
      $$GruposTableFilterComposer,
      $$GruposTableOrderingComposer,
      $$GruposTableAnnotationComposer,
      $$GruposTableCreateCompanionBuilder,
      $$GruposTableUpdateCompanionBuilder,
      (GrupoLinha, $$GruposTableReferences),
      GrupoLinha,
      PrefetchHooks Function({bool participantesRefs, bool lembretesRefs})
    >;
typedef $$ParticipantesTableCreateCompanionBuilder =
    ParticipantesCompanion Function({
      required int grupoLocal,
      required int usuarioId,
      required String nome,
      Value<String?> fotoUrl,
      Value<bool> ativo,
      Value<int> rowid,
    });
typedef $$ParticipantesTableUpdateCompanionBuilder =
    ParticipantesCompanion Function({
      Value<int> grupoLocal,
      Value<int> usuarioId,
      Value<String> nome,
      Value<String?> fotoUrl,
      Value<bool> ativo,
      Value<int> rowid,
    });

final class $$ParticipantesTableReferences
    extends
        BaseReferences<_$AppDatabase, $ParticipantesTable, ParticipanteLinha> {
  $$ParticipantesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $GruposTable _grupoLocalTable(_$AppDatabase db) =>
      db.grupos.createAlias('participantes__grupo_local__grupos__id_local');

  $$GruposTableProcessedTableManager get grupoLocal {
    final $_column = $_itemColumn<int>('grupo_local')!;

    final manager = $$GruposTableTableManager(
      $_db,
      $_db.grupos,
    ).filter((f) => f.idLocal.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_grupoLocalTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ParticipantesTableFilterComposer
    extends Composer<_$AppDatabase, $ParticipantesTable> {
  $$ParticipantesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get usuarioId => $composableBuilder(
    column: $table.usuarioId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nome => $composableBuilder(
    column: $table.nome,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fotoUrl => $composableBuilder(
    column: $table.fotoUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get ativo => $composableBuilder(
    column: $table.ativo,
    builder: (column) => ColumnFilters(column),
  );

  $$GruposTableFilterComposer get grupoLocal {
    final $$GruposTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.grupoLocal,
      referencedTable: $db.grupos,
      getReferencedColumn: (t) => t.idLocal,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GruposTableFilterComposer(
            $db: $db,
            $table: $db.grupos,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ParticipantesTableOrderingComposer
    extends Composer<_$AppDatabase, $ParticipantesTable> {
  $$ParticipantesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get usuarioId => $composableBuilder(
    column: $table.usuarioId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nome => $composableBuilder(
    column: $table.nome,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fotoUrl => $composableBuilder(
    column: $table.fotoUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get ativo => $composableBuilder(
    column: $table.ativo,
    builder: (column) => ColumnOrderings(column),
  );

  $$GruposTableOrderingComposer get grupoLocal {
    final $$GruposTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.grupoLocal,
      referencedTable: $db.grupos,
      getReferencedColumn: (t) => t.idLocal,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GruposTableOrderingComposer(
            $db: $db,
            $table: $db.grupos,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ParticipantesTableAnnotationComposer
    extends Composer<_$AppDatabase, $ParticipantesTable> {
  $$ParticipantesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get usuarioId =>
      $composableBuilder(column: $table.usuarioId, builder: (column) => column);

  GeneratedColumn<String> get nome =>
      $composableBuilder(column: $table.nome, builder: (column) => column);

  GeneratedColumn<String> get fotoUrl =>
      $composableBuilder(column: $table.fotoUrl, builder: (column) => column);

  GeneratedColumn<bool> get ativo =>
      $composableBuilder(column: $table.ativo, builder: (column) => column);

  $$GruposTableAnnotationComposer get grupoLocal {
    final $$GruposTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.grupoLocal,
      referencedTable: $db.grupos,
      getReferencedColumn: (t) => t.idLocal,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GruposTableAnnotationComposer(
            $db: $db,
            $table: $db.grupos,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ParticipantesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ParticipantesTable,
          ParticipanteLinha,
          $$ParticipantesTableFilterComposer,
          $$ParticipantesTableOrderingComposer,
          $$ParticipantesTableAnnotationComposer,
          $$ParticipantesTableCreateCompanionBuilder,
          $$ParticipantesTableUpdateCompanionBuilder,
          (ParticipanteLinha, $$ParticipantesTableReferences),
          ParticipanteLinha,
          PrefetchHooks Function({bool grupoLocal})
        > {
  $$ParticipantesTableTableManager(_$AppDatabase db, $ParticipantesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ParticipantesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ParticipantesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ParticipantesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> grupoLocal = const Value.absent(),
                Value<int> usuarioId = const Value.absent(),
                Value<String> nome = const Value.absent(),
                Value<String?> fotoUrl = const Value.absent(),
                Value<bool> ativo = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ParticipantesCompanion(
                grupoLocal: grupoLocal,
                usuarioId: usuarioId,
                nome: nome,
                fotoUrl: fotoUrl,
                ativo: ativo,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required int grupoLocal,
                required int usuarioId,
                required String nome,
                Value<String?> fotoUrl = const Value.absent(),
                Value<bool> ativo = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ParticipantesCompanion.insert(
                grupoLocal: grupoLocal,
                usuarioId: usuarioId,
                nome: nome,
                fotoUrl: fotoUrl,
                ativo: ativo,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$ParticipantesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({grupoLocal = false}) {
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
                    if (grupoLocal) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.grupoLocal,
                                referencedTable: $$ParticipantesTableReferences
                                    ._grupoLocalTable(db),
                                referencedColumn: $$ParticipantesTableReferences
                                    ._grupoLocalTable(db)
                                    .idLocal,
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

typedef $$ParticipantesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ParticipantesTable,
      ParticipanteLinha,
      $$ParticipantesTableFilterComposer,
      $$ParticipantesTableOrderingComposer,
      $$ParticipantesTableAnnotationComposer,
      $$ParticipantesTableCreateCompanionBuilder,
      $$ParticipantesTableUpdateCompanionBuilder,
      (ParticipanteLinha, $$ParticipantesTableReferences),
      ParticipanteLinha,
      PrefetchHooks Function({bool grupoLocal})
    >;
typedef $$DespesasTableCreateCompanionBuilder =
    DespesasCompanion Function({
      Value<int> idLocal,
      Value<int?> idRemoto,
      required int grupoLocal,
      required String descricao,
      required double valor,
      required DateTime data,
      Value<String?> categoria,
      required int pagoPorId,
      required String pagoPorNome,
      required EstadoSync estadoSync,
      Value<String?> chaveIdempotencia,
    });
typedef $$DespesasTableUpdateCompanionBuilder =
    DespesasCompanion Function({
      Value<int> idLocal,
      Value<int?> idRemoto,
      Value<int> grupoLocal,
      Value<String> descricao,
      Value<double> valor,
      Value<DateTime> data,
      Value<String?> categoria,
      Value<int> pagoPorId,
      Value<String> pagoPorNome,
      Value<EstadoSync> estadoSync,
      Value<String?> chaveIdempotencia,
    });

final class $$DespesasTableReferences
    extends BaseReferences<_$AppDatabase, $DespesasTable, DespesaLinha> {
  $$DespesasTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<
    $DespesaParticipantesTable,
    List<DespesaParticipanteLinha>
  >
  _despesaParticipantesRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.despesaParticipantes,
        aliasName:
            'despesas__id_local__despesa_participantes__id_despesa_local',
      );

  $$DespesaParticipantesTableProcessedTableManager
  get despesaParticipantesRefs {
    final manager =
        $$DespesaParticipantesTableTableManager(
          $_db,
          $_db.despesaParticipantes,
        ).filter(
          (f) => f.idDespesaLocal.idLocal.sqlEquals(
            $_itemColumn<int>('id_local')!,
          ),
        );

    final cache = $_typedResult.readTableOrNull(
      _despesaParticipantesRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$DespesasTableFilterComposer
    extends Composer<_$AppDatabase, $DespesasTable> {
  $$DespesasTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get idLocal => $composableBuilder(
    column: $table.idLocal,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get idRemoto => $composableBuilder(
    column: $table.idRemoto,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get grupoLocal => $composableBuilder(
    column: $table.grupoLocal,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get descricao => $composableBuilder(
    column: $table.descricao,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get valor => $composableBuilder(
    column: $table.valor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get data => $composableBuilder(
    column: $table.data,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get categoria => $composableBuilder(
    column: $table.categoria,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get pagoPorId => $composableBuilder(
    column: $table.pagoPorId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pagoPorNome => $composableBuilder(
    column: $table.pagoPorNome,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<EstadoSync, EstadoSync, String>
  get estadoSync => $composableBuilder(
    column: $table.estadoSync,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get chaveIdempotencia => $composableBuilder(
    column: $table.chaveIdempotencia,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> despesaParticipantesRefs(
    Expression<bool> Function($$DespesaParticipantesTableFilterComposer f) f,
  ) {
    final $$DespesaParticipantesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.idLocal,
      referencedTable: $db.despesaParticipantes,
      getReferencedColumn: (t) => t.idDespesaLocal,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DespesaParticipantesTableFilterComposer(
            $db: $db,
            $table: $db.despesaParticipantes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$DespesasTableOrderingComposer
    extends Composer<_$AppDatabase, $DespesasTable> {
  $$DespesasTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get idLocal => $composableBuilder(
    column: $table.idLocal,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get idRemoto => $composableBuilder(
    column: $table.idRemoto,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get grupoLocal => $composableBuilder(
    column: $table.grupoLocal,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get descricao => $composableBuilder(
    column: $table.descricao,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get valor => $composableBuilder(
    column: $table.valor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get data => $composableBuilder(
    column: $table.data,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get categoria => $composableBuilder(
    column: $table.categoria,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get pagoPorId => $composableBuilder(
    column: $table.pagoPorId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pagoPorNome => $composableBuilder(
    column: $table.pagoPorNome,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get estadoSync => $composableBuilder(
    column: $table.estadoSync,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get chaveIdempotencia => $composableBuilder(
    column: $table.chaveIdempotencia,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DespesasTableAnnotationComposer
    extends Composer<_$AppDatabase, $DespesasTable> {
  $$DespesasTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get idLocal =>
      $composableBuilder(column: $table.idLocal, builder: (column) => column);

  GeneratedColumn<int> get idRemoto =>
      $composableBuilder(column: $table.idRemoto, builder: (column) => column);

  GeneratedColumn<int> get grupoLocal => $composableBuilder(
    column: $table.grupoLocal,
    builder: (column) => column,
  );

  GeneratedColumn<String> get descricao =>
      $composableBuilder(column: $table.descricao, builder: (column) => column);

  GeneratedColumn<double> get valor =>
      $composableBuilder(column: $table.valor, builder: (column) => column);

  GeneratedColumn<DateTime> get data =>
      $composableBuilder(column: $table.data, builder: (column) => column);

  GeneratedColumn<String> get categoria =>
      $composableBuilder(column: $table.categoria, builder: (column) => column);

  GeneratedColumn<int> get pagoPorId =>
      $composableBuilder(column: $table.pagoPorId, builder: (column) => column);

  GeneratedColumn<String> get pagoPorNome => $composableBuilder(
    column: $table.pagoPorNome,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<EstadoSync, String> get estadoSync =>
      $composableBuilder(
        column: $table.estadoSync,
        builder: (column) => column,
      );

  GeneratedColumn<String> get chaveIdempotencia => $composableBuilder(
    column: $table.chaveIdempotencia,
    builder: (column) => column,
  );

  Expression<T> despesaParticipantesRefs<T extends Object>(
    Expression<T> Function($$DespesaParticipantesTableAnnotationComposer a) f,
  ) {
    final $$DespesaParticipantesTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.idLocal,
          referencedTable: $db.despesaParticipantes,
          getReferencedColumn: (t) => t.idDespesaLocal,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$DespesaParticipantesTableAnnotationComposer(
                $db: $db,
                $table: $db.despesaParticipantes,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$DespesasTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DespesasTable,
          DespesaLinha,
          $$DespesasTableFilterComposer,
          $$DespesasTableOrderingComposer,
          $$DespesasTableAnnotationComposer,
          $$DespesasTableCreateCompanionBuilder,
          $$DespesasTableUpdateCompanionBuilder,
          (DespesaLinha, $$DespesasTableReferences),
          DespesaLinha,
          PrefetchHooks Function({bool despesaParticipantesRefs})
        > {
  $$DespesasTableTableManager(_$AppDatabase db, $DespesasTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DespesasTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DespesasTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DespesasTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> idLocal = const Value.absent(),
                Value<int?> idRemoto = const Value.absent(),
                Value<int> grupoLocal = const Value.absent(),
                Value<String> descricao = const Value.absent(),
                Value<double> valor = const Value.absent(),
                Value<DateTime> data = const Value.absent(),
                Value<String?> categoria = const Value.absent(),
                Value<int> pagoPorId = const Value.absent(),
                Value<String> pagoPorNome = const Value.absent(),
                Value<EstadoSync> estadoSync = const Value.absent(),
                Value<String?> chaveIdempotencia = const Value.absent(),
              }) => DespesasCompanion(
                idLocal: idLocal,
                idRemoto: idRemoto,
                grupoLocal: grupoLocal,
                descricao: descricao,
                valor: valor,
                data: data,
                categoria: categoria,
                pagoPorId: pagoPorId,
                pagoPorNome: pagoPorNome,
                estadoSync: estadoSync,
                chaveIdempotencia: chaveIdempotencia,
              ),
          createCompanionCallback:
              ({
                Value<int> idLocal = const Value.absent(),
                Value<int?> idRemoto = const Value.absent(),
                required int grupoLocal,
                required String descricao,
                required double valor,
                required DateTime data,
                Value<String?> categoria = const Value.absent(),
                required int pagoPorId,
                required String pagoPorNome,
                required EstadoSync estadoSync,
                Value<String?> chaveIdempotencia = const Value.absent(),
              }) => DespesasCompanion.insert(
                idLocal: idLocal,
                idRemoto: idRemoto,
                grupoLocal: grupoLocal,
                descricao: descricao,
                valor: valor,
                data: data,
                categoria: categoria,
                pagoPorId: pagoPorId,
                pagoPorNome: pagoPorNome,
                estadoSync: estadoSync,
                chaveIdempotencia: chaveIdempotencia,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$DespesasTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({despesaParticipantesRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (despesaParticipantesRefs) db.despesaParticipantes,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (despesaParticipantesRefs)
                    await $_getPrefetchedData<
                      DespesaLinha,
                      $DespesasTable,
                      DespesaParticipanteLinha
                    >(
                      currentTable: table,
                      referencedTable: $$DespesasTableReferences
                          ._despesaParticipantesRefsTable(db),
                      managerFromTypedResult: (p0) => $$DespesasTableReferences(
                        db,
                        table,
                        p0,
                      ).despesaParticipantesRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where(
                            (e) => e.idDespesaLocal == item.idLocal,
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

typedef $$DespesasTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DespesasTable,
      DespesaLinha,
      $$DespesasTableFilterComposer,
      $$DespesasTableOrderingComposer,
      $$DespesasTableAnnotationComposer,
      $$DespesasTableCreateCompanionBuilder,
      $$DespesasTableUpdateCompanionBuilder,
      (DespesaLinha, $$DespesasTableReferences),
      DespesaLinha,
      PrefetchHooks Function({bool despesaParticipantesRefs})
    >;
typedef $$DespesaParticipantesTableCreateCompanionBuilder =
    DespesaParticipantesCompanion Function({
      required int idDespesaLocal,
      required int usuarioId,
      Value<int> rowid,
    });
typedef $$DespesaParticipantesTableUpdateCompanionBuilder =
    DespesaParticipantesCompanion Function({
      Value<int> idDespesaLocal,
      Value<int> usuarioId,
      Value<int> rowid,
    });

final class $$DespesaParticipantesTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $DespesaParticipantesTable,
          DespesaParticipanteLinha
        > {
  $$DespesaParticipantesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $DespesasTable _idDespesaLocalTable(_$AppDatabase db) =>
      db.despesas.createAlias(
        'despesa_participantes__id_despesa_local__despesas__id_local',
      );

  $$DespesasTableProcessedTableManager get idDespesaLocal {
    final $_column = $_itemColumn<int>('id_despesa_local')!;

    final manager = $$DespesasTableTableManager(
      $_db,
      $_db.despesas,
    ).filter((f) => f.idLocal.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_idDespesaLocalTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$DespesaParticipantesTableFilterComposer
    extends Composer<_$AppDatabase, $DespesaParticipantesTable> {
  $$DespesaParticipantesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get usuarioId => $composableBuilder(
    column: $table.usuarioId,
    builder: (column) => ColumnFilters(column),
  );

  $$DespesasTableFilterComposer get idDespesaLocal {
    final $$DespesasTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.idDespesaLocal,
      referencedTable: $db.despesas,
      getReferencedColumn: (t) => t.idLocal,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DespesasTableFilterComposer(
            $db: $db,
            $table: $db.despesas,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DespesaParticipantesTableOrderingComposer
    extends Composer<_$AppDatabase, $DespesaParticipantesTable> {
  $$DespesaParticipantesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get usuarioId => $composableBuilder(
    column: $table.usuarioId,
    builder: (column) => ColumnOrderings(column),
  );

  $$DespesasTableOrderingComposer get idDespesaLocal {
    final $$DespesasTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.idDespesaLocal,
      referencedTable: $db.despesas,
      getReferencedColumn: (t) => t.idLocal,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DespesasTableOrderingComposer(
            $db: $db,
            $table: $db.despesas,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DespesaParticipantesTableAnnotationComposer
    extends Composer<_$AppDatabase, $DespesaParticipantesTable> {
  $$DespesaParticipantesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get usuarioId =>
      $composableBuilder(column: $table.usuarioId, builder: (column) => column);

  $$DespesasTableAnnotationComposer get idDespesaLocal {
    final $$DespesasTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.idDespesaLocal,
      referencedTable: $db.despesas,
      getReferencedColumn: (t) => t.idLocal,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DespesasTableAnnotationComposer(
            $db: $db,
            $table: $db.despesas,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DespesaParticipantesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DespesaParticipantesTable,
          DespesaParticipanteLinha,
          $$DespesaParticipantesTableFilterComposer,
          $$DespesaParticipantesTableOrderingComposer,
          $$DespesaParticipantesTableAnnotationComposer,
          $$DespesaParticipantesTableCreateCompanionBuilder,
          $$DespesaParticipantesTableUpdateCompanionBuilder,
          (DespesaParticipanteLinha, $$DespesaParticipantesTableReferences),
          DespesaParticipanteLinha,
          PrefetchHooks Function({bool idDespesaLocal})
        > {
  $$DespesaParticipantesTableTableManager(
    _$AppDatabase db,
    $DespesaParticipantesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DespesaParticipantesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DespesaParticipantesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$DespesaParticipantesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> idDespesaLocal = const Value.absent(),
                Value<int> usuarioId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DespesaParticipantesCompanion(
                idDespesaLocal: idDespesaLocal,
                usuarioId: usuarioId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required int idDespesaLocal,
                required int usuarioId,
                Value<int> rowid = const Value.absent(),
              }) => DespesaParticipantesCompanion.insert(
                idDespesaLocal: idDespesaLocal,
                usuarioId: usuarioId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$DespesaParticipantesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({idDespesaLocal = false}) {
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
                    if (idDespesaLocal) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.idDespesaLocal,
                                referencedTable:
                                    $$DespesaParticipantesTableReferences
                                        ._idDespesaLocalTable(db),
                                referencedColumn:
                                    $$DespesaParticipantesTableReferences
                                        ._idDespesaLocalTable(db)
                                        .idLocal,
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

typedef $$DespesaParticipantesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DespesaParticipantesTable,
      DespesaParticipanteLinha,
      $$DespesaParticipantesTableFilterComposer,
      $$DespesaParticipantesTableOrderingComposer,
      $$DespesaParticipantesTableAnnotationComposer,
      $$DespesaParticipantesTableCreateCompanionBuilder,
      $$DespesaParticipantesTableUpdateCompanionBuilder,
      (DespesaParticipanteLinha, $$DespesaParticipantesTableReferences),
      DespesaParticipanteLinha,
      PrefetchHooks Function({bool idDespesaLocal})
    >;
typedef $$PagamentosTableCreateCompanionBuilder =
    PagamentosCompanion Function({
      Value<int> idLocal,
      Value<int?> idRemoto,
      required int grupoLocal,
      required double valor,
      required DateTime data,
      required int pagadorId,
      required String pagadorNome,
      required int recebedorId,
      required String recebedorNome,
      Value<StatusPagamento> status,
      required EstadoSync estadoSync,
      Value<String?> chaveIdempotencia,
    });
typedef $$PagamentosTableUpdateCompanionBuilder =
    PagamentosCompanion Function({
      Value<int> idLocal,
      Value<int?> idRemoto,
      Value<int> grupoLocal,
      Value<double> valor,
      Value<DateTime> data,
      Value<int> pagadorId,
      Value<String> pagadorNome,
      Value<int> recebedorId,
      Value<String> recebedorNome,
      Value<StatusPagamento> status,
      Value<EstadoSync> estadoSync,
      Value<String?> chaveIdempotencia,
    });

class $$PagamentosTableFilterComposer
    extends Composer<_$AppDatabase, $PagamentosTable> {
  $$PagamentosTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get idLocal => $composableBuilder(
    column: $table.idLocal,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get idRemoto => $composableBuilder(
    column: $table.idRemoto,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get grupoLocal => $composableBuilder(
    column: $table.grupoLocal,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get valor => $composableBuilder(
    column: $table.valor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get data => $composableBuilder(
    column: $table.data,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get pagadorId => $composableBuilder(
    column: $table.pagadorId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pagadorNome => $composableBuilder(
    column: $table.pagadorNome,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get recebedorId => $composableBuilder(
    column: $table.recebedorId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get recebedorNome => $composableBuilder(
    column: $table.recebedorNome,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<StatusPagamento, StatusPagamento, String>
  get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<EstadoSync, EstadoSync, String>
  get estadoSync => $composableBuilder(
    column: $table.estadoSync,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get chaveIdempotencia => $composableBuilder(
    column: $table.chaveIdempotencia,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PagamentosTableOrderingComposer
    extends Composer<_$AppDatabase, $PagamentosTable> {
  $$PagamentosTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get idLocal => $composableBuilder(
    column: $table.idLocal,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get idRemoto => $composableBuilder(
    column: $table.idRemoto,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get grupoLocal => $composableBuilder(
    column: $table.grupoLocal,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get valor => $composableBuilder(
    column: $table.valor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get data => $composableBuilder(
    column: $table.data,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get pagadorId => $composableBuilder(
    column: $table.pagadorId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pagadorNome => $composableBuilder(
    column: $table.pagadorNome,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get recebedorId => $composableBuilder(
    column: $table.recebedorId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get recebedorNome => $composableBuilder(
    column: $table.recebedorNome,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get estadoSync => $composableBuilder(
    column: $table.estadoSync,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get chaveIdempotencia => $composableBuilder(
    column: $table.chaveIdempotencia,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PagamentosTableAnnotationComposer
    extends Composer<_$AppDatabase, $PagamentosTable> {
  $$PagamentosTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get idLocal =>
      $composableBuilder(column: $table.idLocal, builder: (column) => column);

  GeneratedColumn<int> get idRemoto =>
      $composableBuilder(column: $table.idRemoto, builder: (column) => column);

  GeneratedColumn<int> get grupoLocal => $composableBuilder(
    column: $table.grupoLocal,
    builder: (column) => column,
  );

  GeneratedColumn<double> get valor =>
      $composableBuilder(column: $table.valor, builder: (column) => column);

  GeneratedColumn<DateTime> get data =>
      $composableBuilder(column: $table.data, builder: (column) => column);

  GeneratedColumn<int> get pagadorId =>
      $composableBuilder(column: $table.pagadorId, builder: (column) => column);

  GeneratedColumn<String> get pagadorNome => $composableBuilder(
    column: $table.pagadorNome,
    builder: (column) => column,
  );

  GeneratedColumn<int> get recebedorId => $composableBuilder(
    column: $table.recebedorId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get recebedorNome => $composableBuilder(
    column: $table.recebedorNome,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<StatusPagamento, String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumnWithTypeConverter<EstadoSync, String> get estadoSync =>
      $composableBuilder(
        column: $table.estadoSync,
        builder: (column) => column,
      );

  GeneratedColumn<String> get chaveIdempotencia => $composableBuilder(
    column: $table.chaveIdempotencia,
    builder: (column) => column,
  );
}

class $$PagamentosTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PagamentosTable,
          PagamentoLinha,
          $$PagamentosTableFilterComposer,
          $$PagamentosTableOrderingComposer,
          $$PagamentosTableAnnotationComposer,
          $$PagamentosTableCreateCompanionBuilder,
          $$PagamentosTableUpdateCompanionBuilder,
          (
            PagamentoLinha,
            BaseReferences<_$AppDatabase, $PagamentosTable, PagamentoLinha>,
          ),
          PagamentoLinha,
          PrefetchHooks Function()
        > {
  $$PagamentosTableTableManager(_$AppDatabase db, $PagamentosTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PagamentosTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PagamentosTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PagamentosTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> idLocal = const Value.absent(),
                Value<int?> idRemoto = const Value.absent(),
                Value<int> grupoLocal = const Value.absent(),
                Value<double> valor = const Value.absent(),
                Value<DateTime> data = const Value.absent(),
                Value<int> pagadorId = const Value.absent(),
                Value<String> pagadorNome = const Value.absent(),
                Value<int> recebedorId = const Value.absent(),
                Value<String> recebedorNome = const Value.absent(),
                Value<StatusPagamento> status = const Value.absent(),
                Value<EstadoSync> estadoSync = const Value.absent(),
                Value<String?> chaveIdempotencia = const Value.absent(),
              }) => PagamentosCompanion(
                idLocal: idLocal,
                idRemoto: idRemoto,
                grupoLocal: grupoLocal,
                valor: valor,
                data: data,
                pagadorId: pagadorId,
                pagadorNome: pagadorNome,
                recebedorId: recebedorId,
                recebedorNome: recebedorNome,
                status: status,
                estadoSync: estadoSync,
                chaveIdempotencia: chaveIdempotencia,
              ),
          createCompanionCallback:
              ({
                Value<int> idLocal = const Value.absent(),
                Value<int?> idRemoto = const Value.absent(),
                required int grupoLocal,
                required double valor,
                required DateTime data,
                required int pagadorId,
                required String pagadorNome,
                required int recebedorId,
                required String recebedorNome,
                Value<StatusPagamento> status = const Value.absent(),
                required EstadoSync estadoSync,
                Value<String?> chaveIdempotencia = const Value.absent(),
              }) => PagamentosCompanion.insert(
                idLocal: idLocal,
                idRemoto: idRemoto,
                grupoLocal: grupoLocal,
                valor: valor,
                data: data,
                pagadorId: pagadorId,
                pagadorNome: pagadorNome,
                recebedorId: recebedorId,
                recebedorNome: recebedorNome,
                status: status,
                estadoSync: estadoSync,
                chaveIdempotencia: chaveIdempotencia,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PagamentosTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PagamentosTable,
      PagamentoLinha,
      $$PagamentosTableFilterComposer,
      $$PagamentosTableOrderingComposer,
      $$PagamentosTableAnnotationComposer,
      $$PagamentosTableCreateCompanionBuilder,
      $$PagamentosTableUpdateCompanionBuilder,
      (
        PagamentoLinha,
        BaseReferences<_$AppDatabase, $PagamentosTable, PagamentoLinha>,
      ),
      PagamentoLinha,
      PrefetchHooks Function()
    >;
typedef $$LembretesTableCreateCompanionBuilder =
    LembretesCompanion Function({
      required int grupoLocal,
      required int devedorId,
      required DateTime enviadoEm,
      Value<int> rowid,
    });
typedef $$LembretesTableUpdateCompanionBuilder =
    LembretesCompanion Function({
      Value<int> grupoLocal,
      Value<int> devedorId,
      Value<DateTime> enviadoEm,
      Value<int> rowid,
    });

final class $$LembretesTableReferences
    extends BaseReferences<_$AppDatabase, $LembretesTable, LembreteLinha> {
  $$LembretesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $GruposTable _grupoLocalTable(_$AppDatabase db) =>
      db.grupos.createAlias('lembretes__grupo_local__grupos__id_local');

  $$GruposTableProcessedTableManager get grupoLocal {
    final $_column = $_itemColumn<int>('grupo_local')!;

    final manager = $$GruposTableTableManager(
      $_db,
      $_db.grupos,
    ).filter((f) => f.idLocal.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_grupoLocalTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$LembretesTableFilterComposer
    extends Composer<_$AppDatabase, $LembretesTable> {
  $$LembretesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get devedorId => $composableBuilder(
    column: $table.devedorId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get enviadoEm => $composableBuilder(
    column: $table.enviadoEm,
    builder: (column) => ColumnFilters(column),
  );

  $$GruposTableFilterComposer get grupoLocal {
    final $$GruposTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.grupoLocal,
      referencedTable: $db.grupos,
      getReferencedColumn: (t) => t.idLocal,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GruposTableFilterComposer(
            $db: $db,
            $table: $db.grupos,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LembretesTableOrderingComposer
    extends Composer<_$AppDatabase, $LembretesTable> {
  $$LembretesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get devedorId => $composableBuilder(
    column: $table.devedorId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get enviadoEm => $composableBuilder(
    column: $table.enviadoEm,
    builder: (column) => ColumnOrderings(column),
  );

  $$GruposTableOrderingComposer get grupoLocal {
    final $$GruposTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.grupoLocal,
      referencedTable: $db.grupos,
      getReferencedColumn: (t) => t.idLocal,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GruposTableOrderingComposer(
            $db: $db,
            $table: $db.grupos,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LembretesTableAnnotationComposer
    extends Composer<_$AppDatabase, $LembretesTable> {
  $$LembretesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get devedorId =>
      $composableBuilder(column: $table.devedorId, builder: (column) => column);

  GeneratedColumn<DateTime> get enviadoEm =>
      $composableBuilder(column: $table.enviadoEm, builder: (column) => column);

  $$GruposTableAnnotationComposer get grupoLocal {
    final $$GruposTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.grupoLocal,
      referencedTable: $db.grupos,
      getReferencedColumn: (t) => t.idLocal,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GruposTableAnnotationComposer(
            $db: $db,
            $table: $db.grupos,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LembretesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LembretesTable,
          LembreteLinha,
          $$LembretesTableFilterComposer,
          $$LembretesTableOrderingComposer,
          $$LembretesTableAnnotationComposer,
          $$LembretesTableCreateCompanionBuilder,
          $$LembretesTableUpdateCompanionBuilder,
          (LembreteLinha, $$LembretesTableReferences),
          LembreteLinha,
          PrefetchHooks Function({bool grupoLocal})
        > {
  $$LembretesTableTableManager(_$AppDatabase db, $LembretesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LembretesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LembretesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LembretesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> grupoLocal = const Value.absent(),
                Value<int> devedorId = const Value.absent(),
                Value<DateTime> enviadoEm = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LembretesCompanion(
                grupoLocal: grupoLocal,
                devedorId: devedorId,
                enviadoEm: enviadoEm,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required int grupoLocal,
                required int devedorId,
                required DateTime enviadoEm,
                Value<int> rowid = const Value.absent(),
              }) => LembretesCompanion.insert(
                grupoLocal: grupoLocal,
                devedorId: devedorId,
                enviadoEm: enviadoEm,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$LembretesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({grupoLocal = false}) {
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
                    if (grupoLocal) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.grupoLocal,
                                referencedTable: $$LembretesTableReferences
                                    ._grupoLocalTable(db),
                                referencedColumn: $$LembretesTableReferences
                                    ._grupoLocalTable(db)
                                    .idLocal,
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

typedef $$LembretesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LembretesTable,
      LembreteLinha,
      $$LembretesTableFilterComposer,
      $$LembretesTableOrderingComposer,
      $$LembretesTableAnnotationComposer,
      $$LembretesTableCreateCompanionBuilder,
      $$LembretesTableUpdateCompanionBuilder,
      (LembreteLinha, $$LembretesTableReferences),
      LembreteLinha,
      PrefetchHooks Function({bool grupoLocal})
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$GruposTableTableManager get grupos =>
      $$GruposTableTableManager(_db, _db.grupos);
  $$ParticipantesTableTableManager get participantes =>
      $$ParticipantesTableTableManager(_db, _db.participantes);
  $$DespesasTableTableManager get despesas =>
      $$DespesasTableTableManager(_db, _db.despesas);
  $$DespesaParticipantesTableTableManager get despesaParticipantes =>
      $$DespesaParticipantesTableTableManager(_db, _db.despesaParticipantes);
  $$PagamentosTableTableManager get pagamentos =>
      $$PagamentosTableTableManager(_db, _db.pagamentos);
  $$LembretesTableTableManager get lembretes =>
      $$LembretesTableTableManager(_db, _db.lembretes);
}
