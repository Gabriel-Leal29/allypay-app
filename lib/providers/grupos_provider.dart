import "package:flutter/foundation.dart";

import "package:allypay_app/core/network/api_exception.dart";
import "package:allypay_app/service/grupo_service.dart";
import "package:allypay_app/service/resumo_service.dart";
import "package:allypay_app/model/auth/usuario_resumo.dart";
import "package:allypay_app/model/grupo/grupo.dart";

enum GruposStatus { carregando, pronto, erro }

class GruposProvider extends ChangeNotifier {
  GruposProvider(this._grupoService, this._resumoService, this.dono);

  final GrupoService _grupoService;
  final ResumoService _resumoService;

  /// Sem servidor para carimbar, o app já grava o criador como dono e
  /// primeiro participante.
  final UsuarioResumo dono;

  GruposStatus _status = GruposStatus.carregando;
  final List<Grupo> _grupos = [];

  /// Saldo do usuário em cada grupo, por `idLocal` — o chip do card.
  Map<int, double> _saldos = const {};
  ApiException? _erro;
  int? _proximaPagina;
  bool _carregandoMais = false;

  GruposStatus get status => _status;
  List<Grupo> get grupos => List.unmodifiable(_grupos);
  ApiException? get erro => _erro;
  bool get vazio => _grupos.isEmpty;
  bool get carregandoMais => _carregandoMais;
  bool get temMais => _proximaPagina != null;

  /// `null` enquanto a conta não terminou — o card não mostra chip nenhum em
  /// vez de piscar "R$ 0,00" e depois corrigir.
  double? saldoDe(int? idLocal) => idLocal == null ? null : _saldos[idLocal];

  /// Cache primeiro, rede depois — a falha só ocupa a tela sem nada em cache.
  Future<void> carregar() async {
    _status = GruposStatus.carregando;
    _erro = null;
    notifyListeners();

    await _lerDoBanco();
    if (_grupos.isNotEmpty) {
      notifyListeners();
    }

    try {
      await _sincronizarPrimeiraPagina();
      _status = GruposStatus.pronto;
      _erro = null;
    } on ApiException catch (e) {
      _guardarSeNaoHaDados(e);
    } on Exception catch (e) {
      _guardarSeNaoHaDados(ApiException.inesperada(e));
    }
    notifyListeners();
  }

  /// Pull-to-refresh: baixa a lista inteira e a falha sobe para a tela.
  Future<void> atualizar() async {
    try {
      await _sincronizarTudo();
      _status = GruposStatus.pronto;
      _erro = null;
      notifyListeners();
    } on ApiException catch (e) {
      _guardarSeNaoHaDados(e);
      rethrow;
    } on Exception catch (e) {
      _guardarSeNaoHaDados(ApiException.inesperada(e));
      rethrow;
    }
  }

  Future<void> carregarMais() async {
    final pagina = _proximaPagina;
    if (pagina == null || _carregandoMais) {
      return;
    }

    _carregandoMais = true;
    notifyListeners();

    try {
      _proximaPagina = (await _grupoService.sincronizar(dono.id, page: pagina)).proximaPagina;
      await _lerDoBanco();
    } finally {
      _carregandoMais = false;
      notifyListeners();
    }
  }

  /// O grupo nasce no aparelho e entra na lista na hora, com ou sem rede.
  Future<Grupo> criar(String nomeGrupo) async {
    final grupo = await _grupoService.criar(nomeGrupo, dono: dono);
    await _lerDoBanco();
    notifyListeners();
    return grupo;
  }

  void substituir(Grupo grupo) {
    final indice = _grupos.indexWhere((g) => g.idLocal == grupo.idLocal);
    if (indice == -1) {
      return;
    }
    _grupos[indice] = grupo;
    _grupos.sort(_porNome);
    notifyListeners();
  }

  /// Quem apagou do banco foi o repositório; aqui é só tirar da lista em
  /// memória.
  void remover(int idLocal) {
    _grupos.removeWhere((g) => g.idLocal == idLocal);
    notifyListeners();
  }

  /// Reenvio manual de um grupo que ficou para trás.
  Future<void> reenviar(Grupo grupo) async {
    final idLocal = grupo.idLocal;
    if (idLocal == null) {
      return;
    }
    try {
      await _grupoService.enviarPendentePorId(idLocal);
    } finally {
      await _lerDoBanco();
      notifyListeners();
    }
  }

  /// Despesa nova chegou por push e já está no cache: o chip de saldo muda, e o
  /// grupo pode ser novo no aparelho. Não vai à rede.
  void atualizarEmSegundoPlano() {
    _recarregarDoBanco().catchError((Object erro) => debugPrint("Grupos não recarregaram: $erro"));
  }

  Future<void> _recarregarDoBanco() async {
    await _lerDoBanco();
    notifyListeners();
  }

  /// Abrir a tela traz uma página só: ela precisa pintar rápido e o resto vem
  /// no rolar da lista.
  Future<void> _sincronizarPrimeiraPagina() async {
    // Sobe os grupos criados offline antes de baixar: senão a listagem nova
    // chegaria sem eles.
    await _grupoService.enviarPendentes(dono.id);
    _proximaPagina = (await _grupoService.sincronizar(dono.id)).proximaPagina;
    await _lerDoBanco();
  }

  /// Atualizar baixa todas as páginas: só com a lista inteira vista o que foi
  /// apagado no servidor sai do cache. Com tudo baixado não sobra o que
  /// carregar.
  Future<void> _sincronizarTudo() async {
    await _grupoService.enviarPendentes(dono.id);
    await _grupoService.sincronizarTudo(dono.id);
    _proximaPagina = null;
    await _lerDoBanco();
  }

  Future<void> _lerDoBanco() async {
    final cache = await _grupoService.lerCache(dono.id);
    _grupos
      ..clear()
      ..addAll(cache);

    // Depois da lista, porque o saldo é calculado sobre ela. Tudo local: são
    // duas consultas por grupo no SQLite, sem rede.
    _saldos = await _resumoService.lerSaldosPorGrupo(dono.id);

    if (_grupos.isNotEmpty) {
      _status = GruposStatus.pronto;
      _erro = null;
    }
  }

  // Mesma ordenação da API, para o grupo novo cair no lugar certo da lista.
  int _porNome(Grupo a, Grupo b) => a.nomeGrupo.toLowerCase().compareTo(b.nomeGrupo.toLowerCase());

  void _guardarSeNaoHaDados(ApiException erro) {
    if (_grupos.isNotEmpty) {
      return;
    }
    _erro = erro;
    _status = GruposStatus.erro;
    notifyListeners();
  }
}
