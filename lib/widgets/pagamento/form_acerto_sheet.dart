import "package:flutter/material.dart";

import "package:allypay_app/core/network/api_exception.dart";
import "package:allypay_app/core/utils/formatters.dart";
import "package:allypay_app/model/auth/usuario_resumo.dart";
import "package:allypay_app/widgets/error_message.dart";
import "package:allypay_app/widgets/forms/app_text_field.dart";
import "package:allypay_app/widgets/forms/campo_data.dart";

/// O que o formulário devolve pronto para o service.
typedef DadosAcerto = ({UsuarioResumo recebedor, double valor, DateTime? data});

/// Bottom-sheet de "registrar acerto". Só fecha quando a API aceita: o erro
/// aparece aqui dentro, com os campos preenchidos.
class FormAcertoSheet extends StatefulWidget {
  const FormAcertoSheet({
    super.key,
    required this.candidatos,
    required this.aoConfirmar,
    this.recebedorInicial,
    this.valorInicial,
  });

  /// Participantes do grupo menos o usuário logado: pagar a si mesmo é 400.
  final List<UsuarioResumo> candidatos;

  /// Vêm preenchidos quando o acerto nasce de uma dívida do resumo.
  final UsuarioResumo? recebedorInicial;
  final double? valorInicial;

  final Future<void> Function(DadosAcerto dados) aoConfirmar;

  static Future<bool?> mostrar(
    BuildContext context, {
    required List<UsuarioResumo> candidatos,
    required Future<void> Function(DadosAcerto dados) aoConfirmar,
    UsuarioResumo? recebedorInicial,
    double? valorInicial,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (context) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: FormAcertoSheet(
          candidatos: candidatos,
          aoConfirmar: aoConfirmar,
          recebedorInicial: recebedorInicial,
          valorInicial: valorInicial,
        ),
      ),
    );
  }

  @override
  State<FormAcertoSheet> createState() => _FormAcertoSheetState();
}

class _FormAcertoSheetState extends State<FormAcertoSheet> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _valorCtrl = TextEditingController(
    text: widget.valorInicial == null ? null : Formatters.valorParaEdicao(widget.valorInicial!),
  );

  // O objeto da dívida não é o mesmo da lista de participantes, então casamos
  // por id — o Dropdown compara por identidade.
  late UsuarioResumo? _recebedor = _candidatoInicial();

  DateTime _data = DateTime.now();

  // Sem escolha, o campo vai vazio e o back carimba a data dele — evita 400
  // de "data no futuro" num aparelho com fuso à frente do servidor.
  bool _dataEscolhida = false;

  bool _salvando = false;
  String? _erro;

  UsuarioResumo? _candidatoInicial() {
    final inicial = widget.recebedorInicial;
    if (inicial == null) {
      return null;
    }
    for (final candidato in widget.candidatos) {
      if (candidato.id == inicial.id) {
        return candidato;
      }
    }
    return null;
  }

  @override
  void dispose() {
    _valorCtrl.dispose();
    super.dispose();
  }

  Future<void> _escolherData() async {
    final hoje = DateTime.now();
    final escolhida = await showDatePicker(
      context: context,
      initialDate: _data,
      firstDate: DateTime(2000),
      lastDate: hoje,
    );
    if (escolhida == null) {
      return;
    }
    setState(() {
      _data = escolhida;
      _dataEscolhida = true;
    });
  }

  Future<void> _confirmar() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _salvando = true;
      _erro = null;
    });

    try {
      await widget.aoConfirmar((
        // Os validators já garantiram os dois.
        recebedor: _recebedor!,
        valor: Formatters.valorDeTexto(_valorCtrl.text)!,
        data: _dataEscolhida ? _data : null,
      ));
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) {
        return;
      }
      setState(() {
        _erro = e.message;
        _salvando = false;
      });
    } on Exception catch (e) {
      debugPrint("Erro inesperado no formulário de acerto: $e");
      if (!mounted) {
        return;
      }
      setState(() {
        _erro = ApiException.mensagemPadrao(TipoFalha.desconhecido);
        _salvando = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.outlineVariant,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text("Registrar acerto", style: theme.textTheme.titleLarge),
                const SizedBox(height: 4),
                Text(
                  "Quem paga é você. Registre o que já saiu da sua mão.",
                  style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  textAlign: TextAlign.justify,
                ),
                const SizedBox(height: 16),

                DropdownButtonFormField<UsuarioResumo>(
                  initialValue: _recebedor,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: "Quem recebeu", prefixIcon: Icon(Icons.person_outline)),
                  items: [
                    for (final candidato in widget.candidatos)
                      DropdownMenuItem(
                        value: candidato,
                        child: Text(candidato.nome, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: (escolhido) => setState(() => _recebedor = escolhido),
                  validator: (v) => v == null ? "Escolha quem recebeu." : null,
                ),
                // Sem ninguém para confirmar do outro lado, o servidor registra
                // o acerto já confirmado — é assim que a dívida com quem saiu
                // consegue ser quitada.
                if (_recebedor?.ativo == false) ...[const SizedBox(height: 12), const _AvisoContaExcluida()],
                const SizedBox(height: 16),

                AppTextField.dinheiro(
                  controller: _valorCtrl,
                  aoEnviar: _confirmar,
                  autofocus: widget.valorInicial == null,
                ),
                const SizedBox(height: 16),

                CampoData(data: _dataEscolhida ? _data : null, aoTocar: _escolherData),

                if (_erro != null) ...[const SizedBox(height: 16), ErrorMessage(_erro!)],

                const SizedBox(height: 20),
                FilledButton(
                  onPressed: _salvando ? null : _confirmar,
                  child: _salvando
                      ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text("Registrar"),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Acerto com quem saiu do app: não há do outro lado quem confirme, então o
/// servidor já registra como confirmado.
class _AvisoContaExcluida extends StatelessWidget {
  const _AvisoContaExcluida();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cor = theme.colorScheme.primary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: cor.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: cor.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline, size: 18, color: cor),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              "Esta pessoa saiu do AllyPay. O acerto entra já confirmado, sem esperar resposta.",
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurface),
              textAlign: TextAlign.justify,
            ),
          ),
        ],
      ),
    );
  }
}
