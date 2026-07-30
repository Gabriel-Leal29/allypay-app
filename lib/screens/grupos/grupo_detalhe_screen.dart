import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:allypay_app/core/network/api_exception.dart';
import 'package:allypay_app/core/utils/formatters.dart';
import 'package:allypay_app/core/utils/validators.dart';
import 'package:allypay_app/model/auth/usuario_resumo.dart';
import 'package:allypay_app/model/despesa/despesa.dart';
import 'package:allypay_app/model/grupo/grupo.dart';
import 'package:allypay_app/providers/auth_provider.dart';
import 'package:allypay_app/providers/dashboard_provider.dart';
import 'package:allypay_app/providers/despesas_provider.dart';
import 'package:allypay_app/providers/grupo_detalhe_provider.dart';
import 'package:allypay_app/providers/grupos_provider.dart';
import 'package:allypay_app/widgets/despesa/aba_despesas.dart';
import 'package:allypay_app/widgets/despesa/acoes_despesa_sheet.dart';
import 'package:allypay_app/widgets/despesa/form_despesa_sheet.dart';
import 'package:allypay_app/widgets/dialogo_confirmacao.dart';
import 'package:allypay_app/widgets/erro_carregamento.dart';
import 'package:allypay_app/widgets/form_texto_sheet.dart';
import 'package:allypay_app/widgets/grupo/aba_participantes.dart';

enum _AcaoGrupo { renomear, excluir, sair }

class GrupoDetalheScreen extends StatefulWidget {
  const GrupoDetalheScreen({super.key});

  @override
  State<GrupoDetalheScreen> createState() => _GrupoDetalheScreenState();
}

class _GrupoDetalheScreenState extends State<GrupoDetalheScreen>
    with SingleTickerProviderStateMixin {
  static const _abaDespesas = 0;

  late final TabController _abas = TabController(length: 2, vsync: this)
    ..addListener(_aoTrocarAba);

  int _abaAtual = _abaDespesas;

  @override
  void dispose() {
    _abas.dispose();
    super.dispose();
  }

  // O FAB é "＋ Despesa": some quando a aba é a de participantes.
  void _aoTrocarAba() {
    if (_abas.index == _abaAtual) return;
    setState(() => _abaAtual = _abas.index);
  }

  @override
  Widget build(BuildContext context) {
    final detalhe = context.watch<GrupoDetalheProvider>();
    final usuarioId = context.watch<AuthProvider>().usuario?.id;
    final grupo = detalhe.grupo;
    final pronto = detalhe.status == GrupoDetalheStatus.pronto;

    return Scaffold(
      appBar: AppBar(
        title: Text(grupo?.nomeGrupo ?? 'Grupo'),
        actions: [
          if (grupo != null)
            _MenuAcoes(
              grupo: grupo,
              usuarioId: usuarioId,
              habilitado: !detalhe.emAcao,
              aoEscolher: (acao) => _executarAcaoDoMenu(acao, grupo),
            ),
        ],
        bottom: pronto
            ? TabBar(
                controller: _abas,
                tabs: const [
                  Tab(text: 'Despesas'),
                  Tab(text: 'Participantes'),
                ],
              )
            : null,
      ),
      floatingActionButton: pronto && _abaAtual == _abaDespesas
          ? FloatingActionButton.extended(
              onPressed: _lancarDespesa,
              icon: const Icon(Icons.add),
              label: const Text('Despesa'),
            )
          : null,
      body: switch (detalhe.status) {
        GrupoDetalheStatus.carregando => const Center(
          child: CircularProgressIndicator(),
        ),
        GrupoDetalheStatus.erro => ErroCarregamento(
          erro: detalhe.erro!,
          tituloPadrao: 'Não foi possível abrir o grupo',
          aoTentarNovamente: () =>
              context.read<GrupoDetalheProvider>().carregar(),
        ),
        GrupoDetalheStatus.pronto => TabBarView(
          controller: _abas,
          children: [
            AbaDespesas(
              usuarioId: usuarioId,
              aoLancar: _lancarDespesa,
              aoTocarDespesa: _abrirAcoesDaDespesa,
            ),
            RefreshIndicator(
              onRefresh: _atualizarGrupo,
              child: AbaParticipantes(
                grupo: grupo!,
                usuarioId: usuarioId,
                aoAdicionar: _adicionarParticipante,
                aoRemover: _removerParticipante,
              ),
            ),
          ],
        ),
      },
    );
  }

  Future<void> _lancarDespesa() async {
    final despesas = context.read<DespesasProvider>();
    final dashboard = context.read<DashboardProvider>();

    final lancou = await FormDespesaSheet.mostrar(
      context,
      titulo: 'Nova despesa',
      textoBotao: 'Lançar despesa',
      aoConfirmar: (dados) => despesas.criar(
        descricao: dados.descricao,
        valor: dados.valor,
        data: dados.data,
        categoria: dados.categoria,
      ),
    );

    // Uma despesa nova mexe no total gasto e nos saldos do Início.
    if (lancou == true) dashboard.atualizarEmSegundoPlano();
  }

  Future<void> _abrirAcoesDaDespesa(Despesa despesa) async {
    final usuarioId = context.read<AuthProvider>().usuario?.id;

    final acao = await AcoesDespesaSheet.mostrar(
      context,
      despesa: despesa,
      podeEditar: despesa.pagoPor.id == usuarioId,
    );
    if (acao == null || !mounted) return;

    switch (acao) {
      case AcaoDespesa.editar:
        await _editarDespesa(despesa);
      case AcaoDespesa.excluir:
        await _excluirDespesa(despesa);
    }
  }

  Future<void> _editarDespesa(Despesa despesa) async {
    final despesas = context.read<DespesasProvider>();
    final dashboard = context.read<DashboardProvider>();

    final salvou = await FormDespesaSheet.mostrar(
      context,
      titulo: 'Editar despesa',
      textoBotao: 'Salvar',
      despesa: despesa,
      aoConfirmar: (dados) => despesas.editar(
        despesa.id,
        descricao: dados.descricao,
        valor: dados.valor,
        data: dados.data,
        categoria: dados.categoria,
      ),
    );

    // Mudar valor ou data mexe no rateio, e o Início mostra esse total.
    if (salvou == true) dashboard.atualizarEmSegundoPlano();
  }

  Future<void> _excluirDespesa(Despesa despesa) async {
    final confirmou = await confirmarAcao(
      context,
      titulo: 'Excluir despesa?',
      mensagem:
          '"${despesa.descricao}", de ${Formatters.dinheiro(despesa.valor)}, '
          'sai do grupo e o rateio é recalculado. Não dá para desfazer.',
      textoConfirmar: 'Excluir',
      perigoso: true,
    );
    if (!confirmou || !mounted) return;

    final despesas = context.read<DespesasProvider>();
    final dashboard = context.read<DashboardProvider>();

    try {
      await despesas.excluir(despesa.id);
      dashboard.atualizarEmSegundoPlano();
    } on ApiException catch (e) {
      _avisar(e.message);
    } on Exception catch (e) {
      debugPrint('Erro inesperado ao excluir despesa: $e');
      _avisar(ApiException.mensagemPadrao(TipoFalha.desconhecido));
    }
  }

  Future<void> _atualizarGrupo() async {
    try {
      await context.read<GrupoDetalheProvider>().atualizar();
    } on ApiException catch (e) {
      _avisar(e.message);
    } on Exception catch (e) {
      debugPrint('Erro inesperado ao atualizar o grupo: $e');
      _avisar(ApiException.mensagemPadrao(TipoFalha.desconhecido));
    }
  }

  Future<void> _executarAcaoDoMenu(_AcaoGrupo acao, Grupo grupo) {
    return switch (acao) {
      _AcaoGrupo.renomear => _renomear(grupo),
      _AcaoGrupo.excluir => _excluir(grupo),
      _AcaoGrupo.sair => _sair(grupo),
    };
  }

  Future<void> _renomear(Grupo grupo) async {
    final detalhe = context.read<GrupoDetalheProvider>();

    final salvou = await FormTextoSheet.mostrar(
      context,
      titulo: 'Renomear grupo',
      rotulo: 'Nome do grupo',
      textoBotao: 'Salvar',
      icone: Icons.groups_outlined,
      valorInicial: grupo.nomeGrupo,
      validator: (v) => Validators.obrigatorio(v, 'Dê um nome ao grupo.'),
      aoConfirmar: detalhe.renomear,
    );

    if (salvou == true) _refletirAlteracao();
  }

  Future<void> _adicionarParticipante() async {
    final detalhe = context.read<GrupoDetalheProvider>();

    final adicionou = await FormTextoSheet.mostrar(
      context,
      titulo: 'Adicionar participante',
      rotulo: 'E-mail',
      textoBotao: 'Adicionar',
      icone: Icons.mail_outline,
      validator: Validators.email,
      keyboardType: TextInputType.emailAddress,
      textCapitalization: TextCapitalization.none,
      aoConfirmar: detalhe.adicionarParticipante,
    );

    if (adicionou == true) _refletirAlteracao();
  }

  Future<void> _removerParticipante(UsuarioResumo participante) async {
    final confirmou = await confirmarAcao(
      context,
      titulo: 'Remover ${participante.nome}?',
      mensagem:
          'Essa pessoa deixa de participar do grupo. Não é possível remover '
          'quem já tem despesas ou pagamentos aqui.',
      textoConfirmar: 'Remover',
      perigoso: true,
    );
    if (!confirmou || !mounted) return;

    try {
      await context.read<GrupoDetalheProvider>().removerParticipante(
        participante.id,
      );
      _refletirAlteracao();
    } on ApiException catch (e) {
      _avisar(e.message);
    } on Exception catch (e) {
      debugPrint('Erro inesperado ao remover participante: $e');
      _avisar(ApiException.mensagemPadrao(TipoFalha.desconhecido));
    }
  }

  Future<void> _sair(Grupo grupo) async {
    final usuarioId = context.read<AuthProvider>().usuario?.id;
    if (usuarioId == null) return;

    final confirmou = await confirmarAcao(
      context,
      titulo: 'Sair de ${grupo.nomeGrupo}?',
      mensagem:
          'Você deixa de ver as despesas deste grupo. Não é possível sair '
          'se você já tem despesas ou pagamentos aqui.',
      textoConfirmar: 'Sair do grupo',
      perigoso: true,
    );
    if (!confirmou || !mounted) return;

    await _sairDaTela(
      grupo,
      () => context.read<GrupoDetalheProvider>().removerParticipante(usuarioId),
    );
  }

  Future<void> _excluir(Grupo grupo) async {
    final confirmou = await confirmarAcao(
      context,
      titulo: 'Excluir ${grupo.nomeGrupo}?',
      mensagem:
          'O grupo some para todos os participantes, junto com todas as '
          'despesas e acertos dele. Não dá para desfazer.',
      textoConfirmar: 'Excluir',
      perigoso: true,
    );
    if (!confirmou || !mounted) return;

    await _sairDaTela(
      grupo,
      () => context.read<GrupoDetalheProvider>().excluir(),
    );
  }

  /// Ações que terminam com o grupo fora da lista: some da lista, atualiza o
  /// Início e volta — a tela de detalhe não faz mais sentido.
  Future<void> _sairDaTela(Grupo grupo, Future<void> Function() acao) async {
    final grupos = context.read<GruposProvider>();
    final dashboard = context.read<DashboardProvider>();
    final router = GoRouter.of(context);

    try {
      await acao();
      grupos.remover(grupo.id);
      dashboard.atualizarEmSegundoPlano();
      router.pop();
    } on ApiException catch (e) {
      _avisar(e.message);
    } on Exception catch (e) {
      debugPrint('Erro inesperado ao sair do grupo: $e');
      _avisar(ApiException.mensagemPadrao(TipoFalha.desconhecido));
    }
  }

  /// Toda alteração aqui mexe na lista de grupos (nome, nº de participantes) e
  /// nos números do Início (o rateio muda com quem entra ou sai).
  void _refletirAlteracao() {
    final atualizado = context.read<GrupoDetalheProvider>().grupo;
    if (atualizado != null) {
      context.read<GruposProvider>().substituir(atualizado);
    }
    context.read<DashboardProvider>().atualizarEmSegundoPlano();
  }

  void _avisar(String mensagem) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(mensagem)));
  }
}

class _MenuAcoes extends StatelessWidget {
  const _MenuAcoes({
    required this.grupo,
    required this.usuarioId,
    required this.habilitado,
    required this.aoEscolher,
  });

  final Grupo grupo;
  final int? usuarioId;
  final bool habilitado;
  final ValueChanged<_AcaoGrupo> aoEscolher;

  @override
  Widget build(BuildContext context) {
    final podeGerenciar = grupo.podeGerenciar(usuarioId);
    // O dono não pode sair do próprio grupo (o back devolve 400) — então nem
    // oferecemos a opção.
    final podeSair = !grupo.ehDono(usuarioId);

    return PopupMenuButton<_AcaoGrupo>(
      enabled: habilitado,
      onSelected: aoEscolher,
      itemBuilder: (context) => [
        if (podeGerenciar)
          const PopupMenuItem(
            value: _AcaoGrupo.renomear,
            child: ListTile(
              leading: Icon(Icons.edit_outlined),
              title: Text('Renomear grupo'),
              contentPadding: EdgeInsets.zero,
            ),
          ),
        if (podeSair)
          const PopupMenuItem(
            value: _AcaoGrupo.sair,
            child: ListTile(
              leading: Icon(Icons.logout),
              title: Text('Sair do grupo'),
              contentPadding: EdgeInsets.zero,
            ),
          ),
        if (podeGerenciar)
          PopupMenuItem(
            value: _AcaoGrupo.excluir,
            child: ListTile(
              leading: Icon(
                Icons.delete_outline,
                color: Theme.of(context).colorScheme.error,
              ),
              title: Text(
                'Excluir grupo',
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
              contentPadding: EdgeInsets.zero,
            ),
          ),
      ],
    );
  }
}
