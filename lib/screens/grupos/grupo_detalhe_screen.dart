import "dart:async";

import "package:flutter/material.dart";
import "package:go_router/go_router.dart";
import "package:provider/provider.dart";

import "package:allypay_app/app/notificacoes_push.dart";
import "package:allypay_app/app/router.dart";
import "package:allypay_app/core/network/api_exception.dart";
import "package:allypay_app/core/utils/formatters.dart";
import "package:allypay_app/core/utils/validators.dart";
import "package:allypay_app/model/auth/usuario_resumo.dart";
import "package:allypay_app/model/despesa/despesa.dart";
import "package:allypay_app/model/grupo/divida.dart";
import "package:allypay_app/model/grupo/grupo.dart";
import "package:allypay_app/model/pagamento/pagamento.dart";
import "package:allypay_app/model/pagamento/status_pagamento.dart";
import "package:allypay_app/providers/auth_provider.dart";
import "package:allypay_app/service/convite_service.dart";
import "package:allypay_app/providers/dashboard_provider.dart";
import "package:allypay_app/providers/despesas_provider.dart";
import "package:allypay_app/providers/grupo_detalhe_provider.dart";
import "package:allypay_app/providers/grupos_provider.dart";
import "package:allypay_app/providers/pagamentos_provider.dart";
import "package:allypay_app/providers/resumo_provider.dart";
import "package:allypay_app/widgets/despesa/aba_despesas.dart";
import "package:allypay_app/widgets/despesa/acoes_despesa_sheet.dart";
import "package:allypay_app/widgets/despesa/form_despesa_sheet.dart";
import "package:allypay_app/widgets/dialogo_confirmacao.dart";
import "package:allypay_app/widgets/erro_carregamento.dart";
import "package:allypay_app/widgets/form_texto_sheet.dart";
import "package:allypay_app/widgets/grupo/aba_participantes.dart";
import "package:allypay_app/widgets/pagamento/aba_acertos.dart";
import "package:allypay_app/widgets/pagamento/form_acerto_sheet.dart";
import "package:allypay_app/widgets/resumo/aba_resumo.dart";

enum _AcaoGrupo { renomear, excluir, sair }

class GrupoDetalheScreen extends StatefulWidget {
  const GrupoDetalheScreen({super.key, this.aba});

  /// `?aba=` da URL: o push abre direto na aba do que avisou. Null é a de sempre.
  final String? aba;

  @override
  State<GrupoDetalheScreen> createState() => _GrupoDetalheScreenState();
}

class _GrupoDetalheScreenState extends State<GrupoDetalheScreen> with SingleTickerProviderStateMixin {
  static const _abaDespesas = 0;
  static const _abaAcertos = 2;

  late final TabController _abas = TabController(
    length: 4,
    vsync: this,
    initialIndex: _indiceDa(widget.aba) ?? _abaDespesas,
  )..addListener(_aoTrocarAba);

  late int _abaAtual = _abas.index;

  /// Qual acerto está com a decisão em voo, para o card certo mostrar o spinner.
  int? _decidindoIdLocal;

  StreamSubscription<int>? _novidades;

  @override
  void initState() {
    super.initState();
    // Push deste grupo com a tela aberta: a novidade já está no cache. Relê as
    // duas listas, porque ler do banco custa pouco.
    _novidades = context.read<NotificacoesPush>().gruposAtualizados.listen((idLocal) {
      if (!mounted) {
        return;
      }
      final despesas = context.read<DespesasProvider>();
      if (idLocal != despesas.grupoId) {
        return;
      }
      despesas.atualizarEmSegundoPlano();
      context.read<PagamentosProvider>().atualizarEmSegundoPlano();
      context.read<ResumoProvider>().atualizarEmSegundoPlano();
    });
  }

  @override
  void didUpdateWidget(GrupoDetalheScreen antigo) {
    super.didUpdateWidget(antigo);
    // "Ver" com este grupo já aberto: a rota é a mesma, então a tela não nasce de novo.
    final indice = _indiceDa(widget.aba);
    if (widget.aba != antigo.aba && indice != null) {
      _abas.animateTo(indice);
    }
  }

  @override
  void dispose() {
    _novidades?.cancel();
    _abas.dispose();
    super.dispose();
  }

  static int? _indiceDa(String? aba) => switch (aba) {
    AppRoutes.abaDespesas => _abaDespesas,
    AppRoutes.abaAcertos => _abaAcertos,
    _ => null,
  };

  // Cada aba tem (ou não) o seu FAB, então a troca precisa redesenhar a tela.
  void _aoTrocarAba() {
    if (_abas.index == _abaAtual) {
      return;
    }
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
        title: Text(grupo?.nomeGrupo ?? "Grupo"),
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
            ? _Abas(
                controller: _abas,
                acertosAguardando: context.watch<PagamentosProvider>().aguardandoDecisaoDe(usuarioId),
              )
            : null,
      ),
      floatingActionButton: pronto ? _fabDaAba() : null,
      body: switch (detalhe.status) {
        GrupoDetalheStatus.carregando => const Center(child: CircularProgressIndicator()),
        GrupoDetalheStatus.erro => ErroCarregamento(
          erro: detalhe.erro!,
          tituloPadrao: "Não foi possível abrir o grupo",
          aoTentarNovamente: () => context.read<GrupoDetalheProvider>().carregar(),
        ),
        GrupoDetalheStatus.pronto => TabBarView(
          controller: _abas,
          children: [
            AbaDespesas(
              usuarioId: usuarioId,
              aoLancar: _lancarDespesa,
              aoTocarDespesa: _abrirAcoesDaDespesa,
              aoReenviarDespesa: _reenviarDespesa,
            ),
            AbaResumo(
              usuarioId: usuarioId,
              aoLancarDespesa: _lancarDespesa,
              aoAcertar: (divida) => _registrarAcerto(divida: divida),
            ),
            AbaAcertos(
              usuarioId: usuarioId,
              aoRegistrar: _registrarAcerto,
              aoTocarPagamento: _estornarAcerto,
              aoReenviarPagamento: _reenviarAcerto,
              aoConfirmarPagamento: (pagamento) => _decidirAcerto(pagamento, confirmou: true),
              aoRejeitarPagamento: (pagamento) => _decidirAcerto(pagamento, confirmou: false),
              decidindoIdLocal: _decidindoIdLocal,
            ),
            RefreshIndicator(
              onRefresh: _atualizarGrupo,
              child: AbaParticipantes(
                grupo: grupo!,
                usuarioId: usuarioId,
                aoConvidar: _convidar,
                aoRemover: _removerParticipante,
              ),
            ),
          ],
        ),
      },
    );
  }

  Widget? _fabDaAba() => switch (_abaAtual) {
    _abaDespesas => FloatingActionButton.extended(
      onPressed: _lancarDespesa,
      icon: const Icon(Icons.add),
      label: const Text("Despesa"),
    ),
    _abaAcertos => FloatingActionButton.extended(
      onPressed: () => _registrarAcerto(),
      icon: const Icon(Icons.handshake_outlined),
      label: const Text("Acerto"),
    ),
    _ => null,
  };

  Future<void> _lancarDespesa() async {
    final despesas = context.read<DespesasProvider>();
    final resumo = context.read<ResumoProvider>();
    final dashboard = context.read<DashboardProvider>();

    final lancou = await FormDespesaSheet.mostrar(
      context,
      titulo: "Nova despesa",
      textoBotao: "Lançar despesa",
      aoConfirmar: (dados) =>
          despesas.criar(descricao: dados.descricao, valor: dados.valor, data: dados.data, categoria: dados.categoria),
    );

    // Uma despesa nova refaz o rateio do grupo e mexe nos saldos do Início.
    if (lancou == true) {
      resumo.atualizarEmSegundoPlano();
      dashboard.atualizarEmSegundoPlano();
    }
  }

  Future<void> _reenviarDespesa(Despesa despesa) async {
    final despesas = context.read<DespesasProvider>();
    final resumo = context.read<ResumoProvider>();
    final dashboard = context.read<DashboardProvider>();

    try {
      await despesas.reenviar(despesa);
      resumo.atualizarEmSegundoPlano();
      dashboard.atualizarEmSegundoPlano();
      _avisar("Despesa enviada.");
    } on ApiException catch (e) {
      _avisar(e.message);
    } on Exception catch (e) {
      debugPrint("Erro inesperado ao reenviar a despesa: $e");
      _avisar(ApiException.mensagemPadrao(TipoFalha.desconhecido));
    }
  }

  Future<void> _abrirAcoesDaDespesa(Despesa despesa) async {
    final usuarioId = context.read<AuthProvider>().usuario?.id;

    final acao = await AcoesDespesaSheet.mostrar(context, despesa: despesa, podeEditar: despesa.podeEditar(usuarioId));
    if (acao == null || !mounted) {
      return;
    }

    switch (acao) {
      case AcaoDespesa.editar:
        await _editarDespesa(despesa);
      case AcaoDespesa.excluir:
        await _excluirDespesa(despesa);
    }
  }

  Future<void> _editarDespesa(Despesa despesa) async {
    final despesas = context.read<DespesasProvider>();
    final resumo = context.read<ResumoProvider>();
    final dashboard = context.read<DashboardProvider>();

    final salvou = await FormDespesaSheet.mostrar(
      context,
      titulo: "Editar despesa",
      textoBotao: "Salvar",
      despesa: despesa,
      aoConfirmar: (dados) => despesas.editar(
        despesa,
        descricao: dados.descricao,
        valor: dados.valor,
        data: dados.data,
        categoria: dados.categoria,
      ),
    );

    // Mudar valor ou data mexe no rateio, e o Início mostra esse total.
    if (salvou == true) {
      resumo.atualizarEmSegundoPlano();
      dashboard.atualizarEmSegundoPlano();
    }
  }

  Future<void> _excluirDespesa(Despesa despesa) async {
    final confirmou = await confirmarAcao(
      context,
      titulo: "Excluir despesa?",
      mensagem:
          '"${despesa.descricao}", de ${Formatters.dinheiro(despesa.valor)}, '
          "sai do grupo e o rateio é recalculado. Não dá para desfazer.",
      textoConfirmar: "Excluir",
      perigoso: true,
    );
    if (!confirmou || !mounted) {
      return;
    }

    final despesas = context.read<DespesasProvider>();
    final resumo = context.read<ResumoProvider>();
    final dashboard = context.read<DashboardProvider>();

    try {
      await despesas.excluir(despesa);
      resumo.atualizarEmSegundoPlano();
      dashboard.atualizarEmSegundoPlano();
    } on ApiException catch (e) {
      _avisar(e.message);
    } on Exception catch (e) {
      debugPrint("Erro inesperado ao excluir despesa: $e");
      _avisar(ApiException.mensagemPadrao(TipoFalha.desconhecido));
    }
  }

  /// Vem do FAB (em branco) ou de uma dívida do resumo (já preenchido).
  Future<void> _registrarAcerto({Divida? divida}) async {
    final usuarioId = context.read<AuthProvider>().usuario?.id;
    final grupo = context.read<GrupoDetalheProvider>().grupo;
    if (grupo == null) {
      return;
    }

    // Quem saiu do app só aparece se houver dívida com ele: o servidor recusa
    // um acerto sem dívida, e não há ninguém do outro lado para contestar.
    final devoPara = {
      for (final divida in context.read<ResumoProvider>().dividas)
        if (divida.euPago(usuarioId)) divida.credor.id,
    };

    // Pagar a si mesmo é 400 na API: o usuário logado fica fora da lista.
    final candidatos = grupo.participantes
        .where((p) => p.id != usuarioId && (p.ativo || devoPara.contains(p.id)))
        .toList();
    if (candidatos.isEmpty) {
      _avisar(
        grupo.participantes.length <= 1
            ? "Você é o único participante — não há para quem pagar."
            : "Não há para quem registrar um acerto agora.",
      );
      return;
    }

    final pagamentos = context.read<PagamentosProvider>();
    final resumo = context.read<ResumoProvider>();
    final dashboard = context.read<DashboardProvider>();

    final registrou = await FormAcertoSheet.mostrar(
      context,
      candidatos: candidatos,
      recebedorInicial: divida?.credor,
      valorInicial: divida?.valor,
      aoConfirmar: (dados) => pagamentos.registrar(recebedor: dados.recebedor, valor: dados.valor, data: dados.data),
    );

    // O acerto abate os saldos: some (ou encolhe) a dívida no resumo.
    if (registrou == true) {
      resumo.atualizarEmSegundoPlano();
      dashboard.atualizarEmSegundoPlano();
    }
  }

  Future<void> _reenviarAcerto(Pagamento pagamento) async {
    final pagamentos = context.read<PagamentosProvider>();
    final resumo = context.read<ResumoProvider>();
    final dashboard = context.read<DashboardProvider>();

    try {
      await pagamentos.reenviar(pagamento);
      resumo.atualizarEmSegundoPlano();
      dashboard.atualizarEmSegundoPlano();
      _avisar("Acerto enviado.");
    } on ApiException catch (e) {
      _avisar(e.message);
    } on Exception catch (e) {
      debugPrint("Erro inesperado ao reenviar o acerto: $e");
      _avisar(ApiException.mensagemPadrao(TipoFalha.desconhecido));
    }
  }

  Future<void> _decidirAcerto(Pagamento pagamento, {required bool confirmou}) async {
    if (!confirmou) {
      final certeza = await confirmarAcao(
        context,
        titulo: "Não recebeu esse valor?",
        mensagem:
            "${pagamento.pagador.nome} registrou ter pago ${Formatters.dinheiro(pagamento.valor)} para você. "
            "Rejeitar mantém a dívida em aberto para os dois.",
        textoConfirmar: "Não recebi",
        perigoso: true,
      );
      if (!certeza || !mounted) {
        return;
      }
    }

    final pagamentos = context.read<PagamentosProvider>();
    final resumo = context.read<ResumoProvider>();
    final dashboard = context.read<DashboardProvider>();

    setState(() => _decidindoIdLocal = pagamento.idLocal);

    try {
      if (confirmou) {
        await pagamentos.confirmarPagamento(pagamento);
      } else {
        await pagamentos.rejeitarPagamento(pagamento);
      }
      // A decisão mexe no saldo: só confirmado abate.
      resumo.atualizarEmSegundoPlano();
      dashboard.atualizarEmSegundoPlano();
      _avisar(confirmou ? "Acerto confirmado." : "Acerto rejeitado.");
    } on ApiException catch (e) {
      _avisar(e.message);
    } on Exception catch (e) {
      debugPrint("Erro inesperado ao decidir o acerto: $e");
      _avisar(ApiException.mensagemPadrao(TipoFalha.desconhecido));
    } finally {
      if (mounted) {
        setState(() => _decidindoIdLocal = null);
      }
    }
  }

  bool _saiuDoApp(int usuarioId) {
    final grupo = context.read<GrupoDetalheProvider>().grupo;
    if (grupo == null) {
      return false;
    }
    return grupo.participantes.any((p) => p.id == usuarioId && !p.ativo);
  }

  Future<void> _estornarAcerto(Pagamento pagamento) async {
    final usuarioId = context.read<AuthProvider>().usuario?.id;
    if (!pagamento.podeEstornar(usuarioId, recebedorInativo: _saiuDoApp(pagamento.recebedor.id))) {
      // Dois motivos possíveis, e a mensagem certa muda o que o usuário faz.
      _avisar(
        pagamento.status == StatusPagamento.confirmado
            ? "Este acerto já foi confirmado por ${pagamento.recebedor.nome} e não pode mais ser estornado."
            : "Só quem registrou o acerto pode estorná-lo.",
      );
      return;
    }

    final confirmou = await confirmarAcao(
      context,
      titulo: "Estornar acerto?",
      mensagem:
          "O pagamento de ${Formatters.dinheiro(pagamento.valor)} para "
          "${pagamento.recebedor.nome} sai do grupo e a dívida volta a "
          "aparecer no resumo.",
      textoConfirmar: "Estornar",
      perigoso: true,
    );
    if (!confirmou || !mounted) {
      return;
    }

    final pagamentos = context.read<PagamentosProvider>();
    final resumo = context.read<ResumoProvider>();
    final dashboard = context.read<DashboardProvider>();

    try {
      await pagamentos.excluir(pagamento);
      resumo.atualizarEmSegundoPlano();
      dashboard.atualizarEmSegundoPlano();
    } on ApiException catch (e) {
      _avisar(e.message);
    } on Exception catch (e) {
      debugPrint("Erro inesperado ao estornar o acerto: $e");
      _avisar(ApiException.mensagemPadrao(TipoFalha.desconhecido));
    }
  }

  Future<void> _atualizarGrupo() async {
    try {
      await context.read<GrupoDetalheProvider>().atualizar();
    } on ApiException catch (e) {
      _avisar(e.message);
    } on Exception catch (e) {
      debugPrint("Erro inesperado ao atualizar o grupo: $e");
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
      titulo: "Renomear grupo",
      rotulo: "Nome do grupo",
      textoBotao: "Salvar",
      icone: Icons.groups_outlined,
      valorInicial: grupo.nomeGrupo,
      validator: (v) => Validators.obrigatorio(v, "Dê um nome ao grupo."),
      aoConfirmar: detalhe.renomear,
    );

    if (salvou == true) {
      _refletirAlteracao();
    }
  }

  Future<void> _convidar() async {
    final conviteService = context.read<ConviteService>();
    final grupoLocal = context.read<GrupoDetalheProvider>().grupoId;
    String? convidado;

    final enviou = await FormTextoSheet.mostrar(
      context,
      titulo: "Convidar para o grupo",
      rotulo: "E-mail",
      textoBotao: "Enviar convite",
      icone: Icons.mail_outline,
      validator: Validators.email,
      keyboardType: TextInputType.emailAddress,
      textCapitalization: TextCapitalization.none,
      aoConfirmar: (email) async {
        convidado = (await conviteService.convidar(grupoLocal, email)).convidado.nome;
      },
    );

    // O grupo não muda com o convite — ninguém entrou ainda. Só o aviso.
    if (enviou == true && mounted) {
      _avisar("Convite enviado para $convidado.");
    }
  }

  Future<void> _removerParticipante(UsuarioResumo participante) async {
    final confirmou = await confirmarAcao(
      context,
      titulo: "Remover ${participante.nome}?",
      mensagem:
          "Essa pessoa deixa de participar do grupo. Não é possível remover "
          "quem já tem despesas ou pagamentos aqui.",
      textoConfirmar: "Remover",
      perigoso: true,
    );
    if (!confirmou || !mounted) {
      return;
    }

    try {
      await context.read<GrupoDetalheProvider>().removerParticipante(participante.id);
      _refletirAlteracao();
    } on ApiException catch (e) {
      _avisar(e.message);
    } on Exception catch (e) {
      debugPrint("Erro inesperado ao remover participante: $e");
      _avisar(ApiException.mensagemPadrao(TipoFalha.desconhecido));
    }
  }

  Future<void> _sair(Grupo grupo) async {
    final usuarioId = context.read<AuthProvider>().usuario?.id;
    if (usuarioId == null) {
      return;
    }

    final confirmou = await confirmarAcao(
      context,
      titulo: "Sair de ${grupo.nomeGrupo}?",
      mensagem:
          "Você deixa de ver as despesas deste grupo. Não é possível sair "
          "se você já tem despesas ou pagamentos aqui.",
      textoConfirmar: "Sair do grupo",
      perigoso: true,
    );
    if (!confirmou || !mounted) {
      return;
    }

    await _sairDaTela(grupo, () => context.read<GrupoDetalheProvider>().removerParticipante(usuarioId));
  }

  Future<void> _excluir(Grupo grupo) async {
    final confirmou = await confirmarAcao(
      context,
      titulo: "Excluir ${grupo.nomeGrupo}?",
      mensagem:
          "O grupo some para todos os participantes, junto com todas as "
          "despesas e acertos dele. Não dá para desfazer.",
      textoConfirmar: "Excluir",
      perigoso: true,
    );
    if (!confirmou || !mounted) {
      return;
    }

    await _sairDaTela(grupo, () => context.read<GrupoDetalheProvider>().excluir());
  }

  /// Ações que terminam com o grupo fora da lista: some da lista, atualiza o
  /// Início e volta — a tela de detalhe não faz mais sentido.
  Future<void> _sairDaTela(Grupo grupo, Future<void> Function() acao) async {
    final grupos = context.read<GruposProvider>();
    final dashboard = context.read<DashboardProvider>();
    final router = GoRouter.of(context);

    try {
      await acao();
      grupos.remover(grupo.idLocal!);
      dashboard.atualizarEmSegundoPlano();
      router.pop();
    } on ApiException catch (e) {
      _avisar(e.message);
    } on Exception catch (e) {
      debugPrint("Erro inesperado ao sair do grupo: $e");
      _avisar(ApiException.mensagemPadrao(TipoFalha.desconhecido));
    }
  }

  /// Toda alteração aqui mexe na lista de grupos, no rateio e nos números do
  /// Início — quem entra ou sai muda o valor por pessoa.
  void _refletirAlteracao() {
    final atualizado = context.read<GrupoDetalheProvider>().grupo;
    if (atualizado != null) {
      context.read<GruposProvider>().substituir(atualizado);
    }
    context.read<ResumoProvider>().atualizarEmSegundoPlano();
    context.read<DashboardProvider>().atualizarEmSegundoPlano();
  }

  void _avisar(String mensagem) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(mensagem)));
  }
}

class _MenuAcoes extends StatelessWidget {
  const _MenuAcoes({required this.grupo, required this.usuarioId, required this.habilitado, required this.aoEscolher});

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
              title: Text("Renomear grupo"),
              contentPadding: EdgeInsets.zero,
            ),
          ),
        if (podeSair)
          const PopupMenuItem(
            value: _AcaoGrupo.sair,
            child: ListTile(leading: Icon(Icons.logout), title: Text("Sair do grupo"), contentPadding: EdgeInsets.zero),
          ),
        if (podeGerenciar)
          PopupMenuItem(
            value: _AcaoGrupo.excluir,
            child: ListTile(
              leading: Icon(Icons.delete_outline, color: Theme.of(context).colorScheme.error),
              title: Text("Excluir grupo", style: TextStyle(color: Theme.of(context).colorScheme.error)),
              contentPadding: EdgeInsets.zero,
            ),
          ),
      ],
    );
  }
}

class _Abas extends StatelessWidget implements PreferredSizeWidget {
  const _Abas({required this.controller, this.acertosAguardando = 0});

  final TabController controller;

  /// Quantos acertos deste grupo esperam a decisão do usuário.
  final int acertosAguardando;

  @override
  Size get preferredSize => const Size.fromHeight(56);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12),
        ),
        child: TabBar(
          controller: controller,
          indicator: BoxDecoration(
            color: theme.colorScheme.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(9),
          ),
          indicatorSize: TabBarIndicatorSize.tab,
          dividerColor: Colors.transparent,
          splashBorderRadius: BorderRadius.circular(9),
          labelColor: theme.colorScheme.onSurface,
          unselectedLabelColor: theme.colorScheme.onSurfaceVariant,
          labelStyle: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
          unselectedLabelStyle: theme.textTheme.labelLarge,
          labelPadding: EdgeInsets.zero,
          tabs: [
            const Tab(height: 36, text: "Despesas"),
            const Tab(height: 36, text: "Resumo"),
            Tab(
              height: 36,
              child: Badge.count(
                count: acertosAguardando,
                isLabelVisible: acertosAguardando > 0,
                offset: const Offset(6, -4),
                child: const Text("Acertos"),
              ),
            ),
            const Tab(height: 36, text: "Pessoas"),
          ],
        ),
      ),
    );
  }
}
