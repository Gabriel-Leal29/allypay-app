import 'package:flutter/foundation.dart';

import 'package:allypay_app/core/push/mensageria_push.dart';
import 'package:allypay_app/model/notificacao/mensagem_push.dart';
import 'package:allypay_app/service/api/dispositivo_api.dart';
import 'package:allypay_app/service/despesa_service.dart';
import 'package:allypay_app/service/grupo_service.dart';

/// Quando o aparelho entra e sai da lista de envio do backend, e como uma
/// notificação vira um grupo do cache.
class NotificacaoService {
  const NotificacaoService(this._mensageria, this._dispositivoApi, this._grupoService, this._despesaService);

  final MensageriaPush _mensageria;
  final DispositivoApi _dispositivoApi;
  final GrupoService _grupoService;
  final DespesaService _despesaService;

  /// Roda a cada entrada
  Future<void> registrarAparelho() async {
    await _mensageria.pedirPermissao();
    final token = await _mensageria.obterToken();
    if (token != null) await registrarTokenRenovado(token);
  }

  Future<void> registrarTokenRenovado(String token) {
    final plataforma = defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android';
    return _dispositivoApi.enviarRegistroDeDispositivo(token, plataforma: plataforma);
  }

  Future<void> removerAparelho() async {
    final token = await _mensageria.obterToken();
    if (token != null) await _dispositivoApi.enviarRemocaoDeDispositivo(token);
  }

  Future<void> esquecerAparelho() => _mensageria.invalidarToken();

  Future<int?> sincronizarGrupoDaMensagem(MensagemPush mensagem) async {
    final remoto = mensagem.grupoRemoto;
    return remoto == null ? null : _grupoService.sincronizarIdLocal(remoto);
  }

  Future<int?> sincronizarDespesasDaMensagem(MensagemPush mensagem) async {
    final idLocal = await sincronizarGrupoDaMensagem(mensagem);
    if (idLocal != null) await _despesaService.sincronizarTudo(idLocal);
    return idLocal;
  }
}
