import 'package:flutter/material.dart';

import 'package:allypay_app/core/network/api_exception.dart';
import 'package:allypay_app/core/utils/formatters.dart';
import 'package:allypay_app/core/utils/validators.dart';
import 'package:allypay_app/model/despesa/categoria.dart';
import 'package:allypay_app/model/despesa/despesa.dart';
import 'package:allypay_app/widgets/error_message.dart';
import 'package:allypay_app/widgets/forms/app_text_field.dart';

/// O que o formulário devolve pronto para o service.
typedef DadosDespesa = ({
  String descricao,
  double valor,

  /// `null` = o usuário não escolheu data; quem decide é o back.
  DateTime? data,
  Categoria? categoria,
});

/// Bottom-sheet de despesa — o mesmo para lançar e para editar.
///
/// Como o [FormTextoSheet], ele só fecha quando a ação dá certo: o erro da API
/// aparece aqui dentro, com os campos ainda preenchidos.
class FormDespesaSheet extends StatefulWidget {
  const FormDespesaSheet({
    super.key,
    required this.titulo,
    required this.textoBotao,
    required this.aoConfirmar,
    this.despesa,
  });

  final String titulo;
  final String textoBotao;

  /// Preenche os campos para edição; `null` = despesa nova.
  final Despesa? despesa;

  final Future<void> Function(DadosDespesa dados) aoConfirmar;

  static Future<bool?> mostrar(
    BuildContext context, {
    required String titulo,
    required String textoBotao,
    required Future<void> Function(DadosDespesa dados) aoConfirmar,
    Despesa? despesa,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: FormDespesaSheet(
          titulo: titulo,
          textoBotao: textoBotao,
          aoConfirmar: aoConfirmar,
          despesa: despesa,
        ),
      ),
    );
  }

  @override
  State<FormDespesaSheet> createState() => _FormDespesaSheetState();
}

class _FormDespesaSheetState extends State<FormDespesaSheet> {
  final _formKey = GlobalKey<FormState>();
  final _valorFocus = FocusNode();

  late final TextEditingController _descricaoCtrl = TextEditingController(
    text: widget.despesa?.descricao,
  );
  late final TextEditingController _valorCtrl = TextEditingController(
    text: widget.despesa == null
        ? null
        : Formatters.valorParaEdicao(widget.despesa!.valor),
  );

  late DateTime _data = widget.despesa?.data ?? DateTime.now();
  late Categoria? _categoria = widget.despesa?.categoria;

  /// Despesa nova começa sem data escolhida: mandamos o campo vazio e o back
  /// usa a data **dele**. Se enviássemos o "hoje" do aparelho, um celular com
  /// fuso à frente do servidor levaria 400 de "data no futuro" sem o usuário
  /// ter escolhido nada. Ao editar, a data já existe e vai junto.
  late bool _dataEscolhida = widget.despesa != null;

  bool _salvando = false;
  String? _erro;

  @override
  void dispose() {
    _descricaoCtrl.dispose();
    _valorCtrl.dispose();
    _valorFocus.dispose();
    super.dispose();
  }

  Future<void> _escolherData() async {
    final hoje = DateTime.now();
    final escolhida = await showDatePicker(
      context: context,
      initialDate: _data,
      firstDate: DateTime(2000),
      // A API recusa data futura (`@PastOrPresent`): melhor não deixar escolher.
      lastDate: hoje,
    );
    if (escolhida == null) return;
    setState(() {
      _data = escolhida;
      _dataEscolhida = true;
    });
  }

  Future<void> _confirmar() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _salvando = true;
      _erro = null;
    });

    try {
      await widget.aoConfirmar((
        descricao: _descricaoCtrl.text.trim(),
        // O validator já garantiu que dá para ler.
        valor: Formatters.valorDeTexto(_valorCtrl.text)!,
        data: _dataEscolhida ? _data : null,
        categoria: _categoria,
      ));
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _erro = e.message;
        _salvando = false;
      });
    } on Exception catch (e) {
      debugPrint('Erro inesperado no formulário de despesa: $e');
      if (!mounted) return;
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
                Text(widget.titulo, style: theme.textTheme.titleLarge),
                const SizedBox(height: 16),

                AppTextField(
                  rotulo: 'Descrição',
                  controller: _descricaoCtrl,
                  icone: Icons.notes_outlined,
                  validator: (v) =>
                      Validators.obrigatorio(v, 'Descreva a despesa.'),
                  proximoFoco: _valorFocus,
                  autofocus: widget.despesa == null,
                ),
                const SizedBox(height: 16),

                AppTextField(
                  rotulo: 'Valor',
                  controller: _valorCtrl,
                  focusNode: _valorFocus,
                  dica: '0,00',
                  icone: Icons.attach_money,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  validator: Validators.valorMonetario,
                  aoEnviar: _confirmar,
                ),
                const SizedBox(height: 16),

                _CampoData(
                  data: _dataEscolhida ? _data : null,
                  aoTocar: _escolherData,
                ),
                const SizedBox(height: 20),

                Text('Categoria', style: theme.textTheme.labelLarge),
                const SizedBox(height: 8),
                _SeletorCategoria(
                  selecionada: _categoria,
                  aoSelecionar: (categoria) =>
                      setState(() => _categoria = categoria),
                ),

                if (_erro != null) ...[
                  const SizedBox(height: 16),
                  ErrorMessage(_erro!),
                ],

                const SizedBox(height: 20),
                FilledButton(
                  onPressed: _salvando ? null : _confirmar,
                  child: _salvando
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(widget.textoBotao),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CampoData extends StatelessWidget {
  const _CampoData({required this.data, required this.aoTocar});

  /// `null` = nenhuma data escolhida ainda.
  final DateTime? data;

  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final escolhida = data;
    return InkWell(
      onTap: aoTocar,
      borderRadius: BorderRadius.circular(12),
      child: InputDecorator(
        decoration: const InputDecoration(
          labelText: 'Data',
          prefixIcon: Icon(Icons.event_outlined),
        ),
        // Sem escolha, dizemos "Hoje" em vez de carimbar a data do aparelho —
        // quem define o dia nesse caso é o servidor.
        child: Text(
          escolhida == null ? 'Hoje' : Formatters.dataCompleta(escolhida),
        ),
      ),
    );
  }
}

/// Chips com o emoji de cada categoria. Tocar na selecionada desmarca — a
/// categoria é opcional na API.
class _SeletorCategoria extends StatelessWidget {
  const _SeletorCategoria({
    required this.selecionada,
    required this.aoSelecionar,
  });

  final Categoria? selecionada;
  final ValueChanged<Categoria?> aoSelecionar;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final categoria in Categoria.values)
          ChoiceChip(
            selected: categoria == selecionada,
            onSelected: (marcou) => aoSelecionar(marcou ? categoria : null),
            avatar: Text(categoria.emoji),
            label: Text(categoria.rotulo),
          ),
      ],
    );
  }
}
