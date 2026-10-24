import "package:flutter/foundation.dart";

import "package:allypay_app/core/push/mensageria_push.dart";
import "package:allypay_app/model/notificacao/mensagem_push.dart";
import "package:allypay_app/model/notificacao/tipo_mensagem_push.dart";
import "package:allypay_app/service/api/dispositivo_api.dart";
import "package:allypay_app/service/despesa_service.dart";
import "package:allypay_app/service/grupo_service.dart";
import "package:allypay_app/service/pagamento_service.dart";

/// Quando o aparelho entra e sai da lista de envio do backend, e como uma
/// notificação vira um grupo do cache.
class NotificacaoService {
  const NotificacaoService(
    this._mensageria,
    this._dispositivoApi,
    this._grupoService,
    this._despesaService,
    this._pagamentoService,
  );

  final MensageriaPush _mensageria;
  final DispositivoApi _dispositivoApi;
  final GrupoService _grupoService;
  final DespesaService _despesaService;
  final PagamentoService _pagamentoService;

  /// Roda a cada entrada
  Future<void> registrarAparelho() async {
    await _mensageria.pedirPermissao();
    final token = await _mensageria.obterToken();
    if (token != null) {
      await registrarTokenRenovado(token);
    }
  }

  Future<void> registrarTokenRenovado(String token) {
    final plataforma = defaultTargetPlatform == TargetPlatform.iOS ? "ios" : "android";
    return _dispositivoApi.enviarRegistroDeDispositivo(token, plataforma: plataforma);
  }

  Future<void> removerAparelho() async {
    final token = await _mensageria.obterToken();
    if (token != null) {
      await _dispositivoApi.enviarRemocaoDeDispositivo(token);
    }
  }

  Future<void> esquecerAparelho() => _mensageria.invalidarToken();

  /// O push chega com o id do servidor; o grupo procurado é o da conta que
  /// está no aparelho agora.
  Future<int?> sincronizarGrupoDaMensagem(MensagemPush mensagem, int usuarioId) async {
    final remoto = mensagem.grupoRemoto;
    return remoto == null ? null : _grupoService.sincronizarIdLocal(remoto, usuarioId);
  }

  Future<void> sincronizarNovidadeDoGrupo(int idLocal, TipoMensagemPush tipo) async {
    switch (tipo) {
      case TipoMensagemPush.despesa:
        await _despesaService.sincronizarTudo(idLocal);
      case TipoMensagemPush.pagamento:
        await _pagamentoService.sincronizarTudo(idLocal);
      // Convite não chega aqui (não há grupo para sincronizar antes do aceite);
      // tipo novo que o app não conheça baixa os dois, que é o seguro.
      case TipoMensagemPush.convite:
      case TipoMensagemPush.desconhecido:
        await _despesaService.sincronizarTudo(idLocal);
        await _pagamentoService.sincronizarTudo(idLocal);
    }
  }
}
