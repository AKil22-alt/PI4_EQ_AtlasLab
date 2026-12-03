// ignore_for_file: file_names
import 'package:apppoc/models/ordem_servico_model.dart';
import 'package:apppoc/screen/LabsScreen.dart';
import 'package:apppoc/screen/OrdersScreen.dart';
import 'package:apppoc/screen/ScannerScreen.dart';
import 'package:apppoc/screen/login_screen.dart';
import 'package:apppoc/services/api_service.dart';
import 'package:apppoc/ui/_core/app_colors.dart';
import 'package:apppoc/ui/_core/formatadores.dart';
import 'package:apppoc/ui/widgets/app_bottom_nav.dart';
import 'package:apppoc/ui/widgets/perfil_sheet.dart';
import 'package:flutter/material.dart';

export 'package:apppoc/screen/ScannerScreen.dart';

const _cargos = {'ADM': 'Administrador', 'TEC': 'Técnico', 'CLB': 'Colaborador'};

class TelaHome extends StatefulWidget {
  final String? nomeUsuario;
  final ApiService? api;

  const TelaHome({super.key, this.nomeUsuario, this.api});

  @override
  State<TelaHome> createState() => _TelaHomeState();
}

class _TelaHomeState extends State<TelaHome> {
  static const _limiteAtividades = 10;

  final _pesquisaController = TextEditingController();
  List<OrdemServico> _ordens = const [];
  List<Atividade> _atividades = const [];
  bool _carregando = false;
  String? _erro;

  ApiService? get _api => widget.api;

  String get _nomeCompleto =>
      (widget.nomeUsuario ?? _api?.usuarioLogado?['nome']?.toString() ?? '')
          .trim();

  String? get _cargo => _cargos[_api?.cargoUsuarioLogado];

  List<Atividade> get _atividadesFiltradas {
    final termo = _pesquisaController.text.trim().toLowerCase();
    if (termo.isEmpty) return _atividades;
    return _atividades
        .where((atividade) => atividade.titulo.toLowerCase().contains(termo))
        .toList();
  }

  int _contarOrdens(StatusOrdem status) =>
      _ordens.where((ordem) => ordem.status == status).length;

  @override
  void initState() {
    super.initState();
    _inicializar();
  }

  @override
  void dispose() {
    _pesquisaController.dispose();
    super.dispose();
  }

  Future<void> _inicializar() async {
    await _validarSessao();
    await _carregarDados();
  }

  /// Garante que o token salvo ainda é válido; caso contrário volta ao login.
  Future<void> _validarSessao() async {
    final api = _api;
    if (api == null || !api.isAutenticado || api.usuarioLogado != null) return;
    try {
      await api.obterUsuarioAtual();
      if (mounted) setState(() {});
    } on ApiException catch (e) {
      if (e.statusCode != 401 && e.statusCode != 403) return;
      await api.logout();
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => LoginScreen(api: api)),
        (_) => false,
      );
    }
  }

  /// Carrega as ordens (para o resumo) e monta a linha do tempo de atividades.
  Future<void> _carregarDados() async {
    final api = _api;
    if (api == null || !api.isAutenticado) return;

    setState(() {
      _carregando = true;
      _erro = null;
    });
    try {
      final (ordens, movimentacoes) = await (
        api.listarOrdensServico(),
        api.listarMovimentacoesRecentes(),
      ).wait;
      final atividades = [
        ...ordens.map(Atividade.daOrdem),
        ...movimentacoes.map(Atividade.daMovimentacao),
      ]..sort((a, b) => b.dataHora.compareTo(a.dataHora));
      _ordens = ordens;
      _atividades = atividades.take(_limiteAtividades).toList();
    } on ParallelWaitError catch (e) {
      _erro = _mensagemDeErro(e.errors.$1?.error ?? e.errors.$2?.error);
    } catch (e) {
      _erro = _mensagemDeErro(e);
    } finally {
      if (mounted) setState(() => _carregando = false);
    }
  }

  String _mensagemDeErro(Object? erro) => erro is ApiException
      ? erro.mensagem
      : 'Não foi possível carregar as atividades.';

  // ---------------------------------------------------------------------------
  // Navegação
  // ---------------------------------------------------------------------------

  Future<void> _abrirAba(AbaApp aba) async {
    switch (aba) {
      case AbaApp.inicio:
        return;
      case AbaApp.ordens:
        await _abrirTela(OrdersScreen(api: _api ?? ApiService()));
        _carregarDados();
      case AbaApp.escanear:
        await _abrirTela(ScannerScreen(api: _api));
      case AbaApp.laboratorios:
        await _abrirTela(
          LabsScreen(
            api: _api ?? ApiService(),
            onNavigate: (index) {
              Navigator.pop(context);
              _abrirAba(AbaApp.values[index]);
            },
          ),
        );
      case AbaApp.perfil:
        await mostrarPerfil(context, _api);
    }
  }

  Future<void> _abrirTela(Widget tela) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => tela));

  void _abrirReporte() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _ReporteSheet(api: _api),
    );
  }

  // ---------------------------------------------------------------------------
  // Layout
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundColor,
      body: RefreshIndicator(
        color: AppColors.mainColor,
        onRefresh: _carregarDados,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            _CabecalhoHome(
              nome: _nomeCompleto,
              cargo: _cargo,
              onPerfil: () => _abrirAba(AbaApp.perfil),
              resumo: _ResumoOrdens(
                abertas: _contarOrdens(StatusOrdem.aberta),
                emAndamento: _contarOrdens(StatusOrdem.emAndamento),
                concluidas: _contarOrdens(StatusOrdem.concluida),
                onTap: () => _abrirAba(AbaApp.ordens),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _TituloSecao('Acesso rápido'),
                  _AtalhosRapidos(
                    onOrdens: () => _abrirAba(AbaApp.ordens),
                    onLaboratorios: () => _abrirAba(AbaApp.laboratorios),
                    onEscanear: () => _abrirAba(AbaApp.escanear),
                    onReporte: _abrirReporte,
                  ),
                  const SizedBox(height: 28),
                  const _TituloSecao('Últimas Atividades'),
                  _CampoPesquisa(
                    controller: _pesquisaController,
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 14),
                  ..._buildAtividades(),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: AppBottomNav(
        abaAtual: AbaApp.inicio,
        onSelecionar: _abrirAba,
      ),
    );
  }

  List<Widget> _buildAtividades() {
    if (_carregando) {
      return const [
        Padding(
          padding: EdgeInsets.all(24),
          child: Center(
            child: CircularProgressIndicator(color: AppColors.mainColor),
          ),
        ),
      ];
    }
    if (_erro != null) return [_MensagemVazia(_erro!)];

    final atividades = _atividadesFiltradas;
    if (atividades.isEmpty) {
      final termo = _pesquisaController.text.trim();
      return [
        _MensagemVazia(
          termo.isEmpty
              ? 'Nenhuma atividade recente.'
              : 'Nenhuma atividade encontrada com "$termo"',
        ),
      ];
    }

    return [
      for (final atividade in atividades)
        _CardAtividade(
          atividade: atividade,
          onTap: () => _abrirAba(
            atividade.tipo == TipoAtividade.movimentacao
                ? AbaApp.laboratorios
                : AbaApp.ordens,
          ),
        ),
    ];
  }
}

// =============================================================================
// Cabeçalho
// =============================================================================

/// Cabeçalho em degradê com logo, usuário e o card de resumo sobreposto.
class _CabecalhoHome extends StatelessWidget {
  static const _sobreposicaoResumo = 44.0;

  final String nome;
  final String? cargo;
  final VoidCallback onPerfil;
  final Widget resumo;

  const _CabecalhoHome({
    required this.nome,
    required this.cargo,
    required this.onPerfil,
    required this.resumo,
  });

  String get _primeiroNome => nome.split(' ').first;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned(
          top: 0,
          left: 0,
          right: 0,
          bottom: _sobreposicaoResumo,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: AppColors.gradienteCabecalho,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
            ),
          ),
        ),
        SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Image.asset(
                      'assets/images/logo-atlaslab-semfundo.png',
                      height: 30,
                      semanticLabel: 'AtlasLab',
                    ),
                    const Spacer(),
                    _AvatarUsuario(nome: nome, onTap: onPerfil),
                  ],
                ),
                const SizedBox(height: 22),
                Text(
                  '${saudacao()},',
                  style: TextStyle(
                    color: AppColors.white.withValues(alpha: 0.8),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _primeiroNome.isEmpty ? 'Bem-vindo!' : _primeiroNome,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.2,
                  ),
                ),
                if (cargo != null) ...[
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: _ChipCargo(cargo!),
                  ),
                ],
                const SizedBox(height: 22),
                resumo,
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _AvatarUsuario extends StatelessWidget {
  final String nome;
  final VoidCallback onTap;

  const _AvatarUsuario({required this.nome, required this.onTap});

  String get _iniciais {
    final partes = nome.split(' ').where((parte) => parte.isNotEmpty).toList();
    if (partes.isEmpty) return '';
    final ultima = partes.length > 1 ? partes.last[0] : '';
    return (partes.first[0] + ultima).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Perfil',
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: CircleAvatar(
          radius: 20,
          backgroundColor: AppColors.white.withValues(alpha: 0.18),
          child: _iniciais.isEmpty
              ? const Icon(Icons.person_rounded, color: AppColors.white)
              : Text(
                  _iniciais,
                  style: const TextStyle(
                    color: AppColors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
        ),
      ),
    );
  }
}

class _ChipCargo extends StatelessWidget {
  final String cargo;

  const _ChipCargo(this.cargo);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.verified_user_outlined,
              color: AppColors.white, size: 13),
          const SizedBox(width: 5),
          Text(
            cargo,
            style: const TextStyle(
              color: AppColors.white,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

/// Card branco com a contagem de ordens de serviço por status.
class _ResumoOrdens extends StatelessWidget {
  final int abertas;
  final int emAndamento;
  final int concluidas;
  final VoidCallback onTap;

  const _ResumoOrdens({
    required this.abertas,
    required this.emAndamento,
    required this.concluidas,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      elevation: 6,
      shadowColor: Colors.black.withValues(alpha: 0.25),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: IntrinsicHeight(
            child: Row(
              children: [
                _Indicador('$abertas', 'Abertas', AppColors.mainColor),
                const VerticalDivider(color: AppColors.divider, width: 1),
                _Indicador(
                  '$emAndamento',
                  'Em andamento',
                  AppColors.statusAndamento,
                ),
                const VerticalDivider(color: AppColors.divider, width: 1),
                _Indicador('$concluidas', 'Concluídas', AppColors.statusAtivo),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Indicador extends StatelessWidget {
  final String valor;
  final String rotulo;
  final Color cor;

  const _Indicador(this.valor, this.rotulo, this.cor);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            valor,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: cor,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            rotulo,
            style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// Conteúdo
// =============================================================================

class _TituloSecao extends StatelessWidget {
  final String titulo;

  const _TituloSecao(this.titulo);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(left: 2, bottom: 12),
        child: Text(
          titulo,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
      );
}

class _AtalhosRapidos extends StatelessWidget {
  final VoidCallback onOrdens;
  final VoidCallback onLaboratorios;
  final VoidCallback onEscanear;
  final VoidCallback onReporte;

  const _AtalhosRapidos({
    required this.onOrdens,
    required this.onLaboratorios,
    required this.onEscanear,
    required this.onReporte,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _Atalho(Icons.assignment_outlined, 'Minhas ordens', onOrdens),
        _Atalho(Icons.science_outlined, 'Laboratórios', onLaboratorios),
        _Atalho(Icons.qr_code_scanner_rounded, 'Escanear', onEscanear),
        _Atalho(Icons.warning_amber_rounded, 'Reporte', onReporte),
      ],
    );
  }
}

class _Atalho extends StatelessWidget {
  final IconData icone;
  final String rotulo;
  final VoidCallback onTap;

  const _Atalho(this.icone, this.rotulo, this.onTap);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.fundoRosa),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.mainColor.withValues(alpha: 0.08),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Icon(icone, color: AppColors.mainColor, size: 26),
              ),
              const SizedBox(height: 8),
              Text(
                rotulo,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CampoPesquisa extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  const _CampoPesquisa({required this.controller, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final borda = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AppColors.divider),
    );
    return TextField(
      controller: controller,
      onChanged: onChanged,
      decoration: InputDecoration(
        hintText: 'Pesquisar atividades',
        hintStyle: const TextStyle(fontSize: 14, color: AppColors.textSecondary),
        isDense: true,
        filled: true,
        fillColor: AppColors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        prefixIcon: const Icon(Icons.search_rounded, color: AppColors.textSecondary),
        border: borda,
        enabledBorder: borda,
        focusedBorder: borda.copyWith(
          borderSide: const BorderSide(color: AppColors.mainColor),
        ),
      ),
    );
  }
}

class _CardAtividade extends StatelessWidget {
  final Atividade atividade;
  final VoidCallback onTap;

  const _CardAtividade({required this.atividade, required this.onTap});

  (IconData, Color) get _estilo => switch (atividade.tipo) {
        TipoAtividade.movimentacao => (
            Icons.swap_horiz_rounded,
            const Color(0xFF1565C0),
          ),
        TipoAtividade.ordemCriada => (
            Icons.assignment_outlined,
            AppColors.mainColor,
          ),
        TipoAtividade.ordemConcluida => (
            Icons.task_alt_rounded,
            AppColors.statusAtivo,
          ),
      };

  @override
  Widget build(BuildContext context) {
    final (icone, cor) = _estilo;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.divider),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: cor.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icone, color: cor, size: 20),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        atividade.titulo,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'há ${tempoDecorrido(atividade.dataHora)} · '
                        '${formatarData(atividade.dataHora)}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textSecondary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MensagemVazia extends StatelessWidget {
  final String mensagem;

  const _MensagemVazia(this.mensagem);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Text(
          mensagem,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.textSecondary),
        ),
      );
}

/// Formulário de reporte de defeito, enviado para `POST /api/denuncias/`.
class _ReporteSheet extends StatefulWidget {
  final ApiService? api;

  const _ReporteSheet({required this.api});

  @override
  State<_ReporteSheet> createState() => _ReporteSheetState();
}

class _ReporteSheetState extends State<_ReporteSheet> {
  final _descricaoController = TextEditingController();
  bool _enviando = false;

  @override
  void dispose() {
    _descricaoController.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    final descricao = _descricaoController.text.trim();
    final api = widget.api;
    if (descricao.isEmpty || api == null) return;

    final messenger = ScaffoldMessenger.of(context);
    setState(() => _enviando = true);
    try {
      await api.enviarReporte(descricao: descricao);
      if (!mounted) return;
      Navigator.pop(context);
      messenger.showSnackBar(
        const SnackBar(content: Text('Reporte enviado com sucesso!')),
      );
    } on ApiException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.mensagem)));
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Reportar ocorrência',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _descricaoController,
            maxLines: 4,
            decoration: InputDecoration(
              hintText: 'Descreva o problema encontrado...',
              filled: true,
              fillColor: AppColors.inputFundo,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: _enviando ? null : _enviar,
            icon: const Icon(Icons.send_rounded, size: 18),
            label: Text(_enviando ? 'Enviando...' : 'Enviar reporte'),
          ),
        ],
      ),
    );
  }
}

/// Aliases para facilitar compatibilidade
typedef Home = TelaHome;
typedef HomeScreen = TelaHome;
