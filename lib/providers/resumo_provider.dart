import 'package:flutter/foundation.dart';

import 'package:allypay_app/core/network/api_exception.dart';
import 'package:allypay_app/model/grupo/divida.dart';
import 'package:allypay_app/model/grupo/resumo_grupo.dart';
import 'package:allypay_app/service/grupo_service.dart';

enum ResumoStatus { carregando, pronto, erro }

class ResumoProvider extends ChangeNotifier {
  ResumoProvider(this._service, this.grupoId);

  final GrupoService _service;
  final int grupoId;

  ResumoStatus _status = ResumoStatus.carregando;
  ResumoGrupo? _resumo;
  List<Divida> _dividas = const [];
  ApiException? _erro;

  ResumoStatus get status => _status;
  ResumoGrupo? get resumo => _resumo;
  List<Divida> get dividas => List.unmodifiable(_dividas);
  ApiException? get erro => _erro;

  bool get semDividas => _dividas.isEmpty;

  Future<void> carregar() async {
    _status = ResumoStatus.carregando;
    _erro = null;
    notifyListeners();

    try {
      await _buscar();
      _status = ResumoStatus.pronto;
    } on ApiException catch (e) {
      _erro = e;
      _status = ResumoStatus.erro;
    } on Exception catch (e) {
      _erro = ApiException.inesperada(e);
      _status = ResumoStatus.erro;
    }
    notifyListeners();
  }

  Future<void> atualizar() async {
    try {
      await _buscar();
      _status = ResumoStatus.pronto;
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

  // Chamado depois de mexer em despesa ou acerto, com o usuário em outra aba:
  // recarrega calado, sem loading e sem transformar falha em aviso.
  void atualizarEmSegundoPlano() {
    atualizar().catchError(
      (Object erro) => debugPrint('Resumo não recarregou: $erro'),
    );
  }

  // As duas chamadas saem juntas: a aba espera a mais lenta, não a soma das
  // duas. Future.wait devolve na ordem da lista — daí os casts.
  Future<void> _buscar() async {
    final respostas = await Future.wait([
      _service.resumo(grupoId),
      _service.dividas(grupoId),
    ]);
    _resumo = respostas[0] as ResumoGrupo;
    _dividas = respostas[1] as List<Divida>;
  }

  void _guardarSeNaoHaDados(ApiException erro) {
    if (_resumo != null) return;
    _erro = erro;
    _status = ResumoStatus.erro;
    notifyListeners();
  }
}
