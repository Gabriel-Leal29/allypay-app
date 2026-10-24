import "package:flutter_test/flutter_test.dart";

import "package:allypay_app/model/notificacao/mensagem_push.dart";
import "package:allypay_app/model/notificacao/tipo_mensagem_push.dart";

void main() {
  test("o push de convite é reconhecido pelo tipo", () {
    // Payload exatamente como o backend monta.
    final mensagem = MensagemPush.fromData(
      titulo: "Convite para um grupo",
      corpo: "Gabriel convidou você para o grupo Viagem.",
      data: const {"tipo": "convite", "grupoId": "10", "conviteId": "99"},
    );

    // Se cair em `desconhecido`, o app tenta abrir o grupo — e quem foi
    // convidado ainda não pode vê-lo (403).
    expect(mensagem.tipo, TipoMensagemPush.convite);
    expect(mensagem.grupoRemoto, 10);
  });

  test("despesa e acerto continuam com o tipo de sempre", () {
    expect(MensagemPush.fromData(data: const {"tipo": "despesa", "grupoId": "10"}).tipo, TipoMensagemPush.despesa);
    expect(MensagemPush.fromData(data: const {"tipo": "pagamento", "grupoId": "10"}).tipo, TipoMensagemPush.pagamento);
  });

  test("tipo que o app não conhece não quebra o push", () {
    final mensagem = MensagemPush.fromData(data: const {"tipo": "lembrete", "grupoId": "10"});

    expect(mensagem.tipo, TipoMensagemPush.desconhecido);
    expect(mensagem.grupoRemoto, 10);
  });
}
