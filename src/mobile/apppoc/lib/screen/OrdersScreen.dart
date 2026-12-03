// ignore_for_file: file_names
import 'package:apppoc/models/ordem_servico_model.dart';
import 'package:apppoc/models/patrimonio_model.dart';
import 'package:apppoc/screen/LabsScreen.dart';
import 'package:apppoc/screen/ScannerScreen.dart';
import 'package:apppoc/services/api_service.dart';
import 'package:apppoc/ui/_core/app_colors.dart';
import 'package:apppoc/ui/_core/formatadores.dart';
import 'package:apppoc/ui/widgets/app_bottom_nav.dart';
import 'package:apppoc/ui/widgets/cabecalho_vermelho.dart';
import 'package:apppoc/ui/widgets/perfil_sheet.dart';
import 'package:flutter/material.dart';

enum FiltroOrdens {
  todas('Todas'),
  minhas('Minhas ordens'),
  criadasPorMim('Criadas por mim');

  final String rotulo;

  const FiltroOrdens(this.rotulo);
}

// =============================================================================
// Lista de Ordens de Serviço
// =============================================================================

class OrdersScreen extends StatefulWidget {
  final ApiService api;

  const OrdersScreen({super.key, required this.api});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  final _pesquisaController = TextEditingController();
  List<OrdemServico> _ordens = const [];
  FiltroOrdens _filtro = FiltroOrdens.todas;
  bool _carregando = true;
  String? _erro;

  ApiService get _api => widget.api;

  List<OrdemServico> get _ordensFiltradas {
    final termo = _pesquisaController.text.trim().toLowerCase();
    final usuarioId = _api.usuarioLogadoId;

    return _ordens.where((ordem) {
      final correspondeFiltro = switch (_filtro) {
        FiltroOrdens.todas => true,
        FiltroOrdens.minhas => ordem.usuariosIds.contains(usuarioId),
        FiltroOrdens.criadasPorMim => ordem.responsavelId == usuarioId,
      };
      final correspondeBusca = termo.isEmpty ||
          [ordem.numero, ordem.setor, ordem.laboratorio, ordem.status.rotulo]
              .any((campo) => campo.toLowerCase().contains(termo));
      return correspondeFiltro && correspondeBusca;
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    _carregarOrdens();
  }

  @override
  void dispose() {
    _pesquisaController.dispose();
    super.dispose();
  }

  Future<void> _carregarOrdens() async {
    setState(() {
      _carregando = true;
      _erro = null;
    });
    try {
      _ordens = await _api.listarOrdensServico();
    } on ApiException catch (e) {
      _erro = e.mensagem;
    } finally {
      if (mounted) setState(() => _carregando = false);
    }
  }

  Future<void> _abrirFormulario([OrdemServico? ordem]) async {
    final salvou = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => OrderFormScreen(api: _api, ordem: ordem),
      ),
    );
    if (salvou == true) _carregarOrdens();
  }

  Future<void> _abrirDetalhes(OrdemServico ordem) async {
    final acao = await showDialog<_AcaoOrdem>(
      context: context,
      builder: (_) => _DetalhesOrdemDialog(
        ordem: ordem,
        podeGerenciar: _api.podeGerenciarOrdens,
      ),
    );

    switch (acao) {
      case _AcaoOrdem.editar:
        await _abrirFormulario(ordem);
      case _AcaoOrdem.executar:
        await _alterarStatus(ordem, StatusOrdem.emAndamento);
      case _AcaoOrdem.finalizar:
        await _finalizar(ordem);
      case null:
        break;
    }
  }

  Future<void> _finalizar(OrdemServico ordem) async {
    final descricaoConclusao = await showDialog<String>(
      context: context,
      builder: (_) => const _ConfirmarFinalizacaoDialog(),
    );
    if (descricaoConclusao == null) return;
    await _alterarStatus(
      ordem,
      StatusOrdem.concluida,
      descricaoConclusao: descricaoConclusao,
    );
  }

  Future<void> _alterarStatus(
    OrdemServico ordem,
    StatusOrdem status, {
    String? descricaoConclusao,
  }) async {
    try {
      await _api.alterarStatusOrdem(
        ordem.id,
        status,
        descricaoConclusao: descricaoConclusao,
      );
      _mostrarMensagem('OS ${ordem.numero} atualizada: ${status.rotulo}.');
      await _carregarOrdens();
    } on ApiException catch (e) {
      _mostrarMensagem(e.mensagem);
    }
  }

  void _mostrarMensagem(String mensagem) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(mensagem)));
  }

  Future<void> _abrirAba(AbaApp aba) async {
    switch (aba) {
      case AbaApp.inicio:
        Navigator.maybePop(context);
      case AbaApp.ordens:
        return;
      case AbaApp.escanear:
        await Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => ScannerScreen(api: _api)),
        );
      case AbaApp.laboratorios:
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => LabsScreen(
              api: _api,
              onNavigate: (index) {
                Navigator.pop(context);
                _abrirAba(AbaApp.values[index]);
              },
            ),
          ),
        );
      case AbaApp.perfil:
        await mostrarPerfil(context, _api);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundColor,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _TituloCabecalho('Ordens de Serviço'),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _CampoPesquisaOrdem(
                    controller: _pesquisaController,
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 12),
                  _FiltrosOrdem(
                    selecionado: _filtro,
                    onSelecionar: (filtro) => setState(() => _filtro = filtro),
                  ),
                  const SizedBox(height: 10),
                  FilledButton.icon(
                    onPressed: _abrirFormulario,
                    style: _estiloBotaoPequeno,
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Criar Ordem'),
                  ),
                  const SizedBox(height: 12),
                  Expanded(child: _buildConteudo()),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: AppBottomNav(
        abaAtual: AbaApp.ordens,
        onSelecionar: _abrirAba,
      ),
    );
  }

  Widget _buildConteudo() {
    if (_carregando) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.mainColor),
      );
    }
    if (_erro != null) {
      return _EstadoVazio(
        mensagem: _erro!,
        acao: TextButton(
          onPressed: _carregarOrdens,
          child: const Text('Tentar novamente'),
        ),
      );
    }
    return RefreshIndicator(
      color: AppColors.mainColor,
      onRefresh: _carregarOrdens,
      child: _TabelaOrdens(
        ordens: _ordensFiltradas,
        onVisualizar: _abrirDetalhes,
      ),
    );
  }
}

class _TituloCabecalho extends StatelessWidget {
  final String titulo;
  final VoidCallback? onVoltar;

  const _TituloCabecalho(this.titulo, {this.onVoltar});

  @override
  Widget build(BuildContext context) {
    return CabecalhoVermelho(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 18),
      child: Row(
        children: [
          SizedBox(
            width: 48,
            child: onVoltar == null
                ? null
                : IconButton(
                    onPressed: onVoltar,
                    tooltip: 'Voltar',
                    icon: const Icon(Icons.arrow_back_rounded),
                    color: AppColors.white,
                  ),
          ),
          Expanded(
            child: Text(
              titulo,
              textAlign: onVoltar == null ? TextAlign.center : TextAlign.start,
              style: const TextStyle(
                color: AppColors.white,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 48),
        ],
      ),
    );
  }
}

class _CampoPesquisaOrdem extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  const _CampoPesquisaOrdem({required this.controller, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      decoration: _decoracaoCampo('Pesquisar ordem').copyWith(
        fillColor: AppColors.fundoCardsClaro,
        suffixIcon: const Icon(Icons.search_rounded, color: AppColors.mainColor),
      ),
    );
  }
}

class _FiltrosOrdem extends StatelessWidget {
  final FiltroOrdens selecionado;
  final ValueChanged<FiltroOrdens> onSelecionar;

  const _FiltrosOrdem({required this.selecionado, required this.onSelecionar});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      children: [
        for (final filtro in FiltroOrdens.values)
          ChoiceChip(
            label: Text(filtro.rotulo),
            selected: filtro == selecionado,
            onSelected: (_) => onSelecionar(filtro),
            showCheckmark: false,
            visualDensity: VisualDensity.compact,
            labelStyle: TextStyle(
              fontSize: 12,
              color: filtro == selecionado
                  ? AppColors.mainColor
                  : AppColors.textSecondary,
              fontWeight:
                  filtro == selecionado ? FontWeight.bold : FontWeight.normal,
            ),
            backgroundColor: AppColors.backgroundColor,
            selectedColor: AppColors.fundoRosa,
            side: BorderSide.none,
            shape: const StadiumBorder(),
          ),
      ],
    );
  }
}

class _TabelaOrdens extends StatelessWidget {
  final List<OrdemServico> ordens;
  final ValueChanged<OrdemServico> onVisualizar;

  const _TabelaOrdens({required this.ordens, required this.onVisualizar});

  static const _estiloCabecalho = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.bold,
    color: AppColors.mainColor,
  );

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.fundoCardsClaro,
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Column(
        children: [
          const _LinhaTabela(
            os: Text('OS', style: _estiloCabecalho),
            setor: Text('Setor', style: _estiloCabecalho),
            status: Text('Status', style: _estiloCabecalho),
          ),
          const Divider(color: AppColors.borderCard, height: 12),
          Expanded(
            child: ordens.isEmpty
                ? ListView(
                    children: const [
                      _EstadoVazio(mensagem: 'Nenhuma ordem encontrada.'),
                    ],
                  )
                : ListView.builder(
                    itemCount: ordens.length,
                    itemBuilder: (_, index) => _buildLinha(ordens[index]),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildLinha(OrdemServico ordem) {
    const estilo = TextStyle(fontSize: 12, color: AppColors.textPrimary);
    return InkWell(
      onTap: () => onVisualizar(ordem),
      child: _LinhaTabela(
        os: Text(ordem.numero, style: estilo),
        setor: Text(ordem.setor, style: estilo, overflow: TextOverflow.ellipsis),
        status: Text(ordem.status.rotulo, style: estilo),
        acao: const Icon(
          Icons.visibility_outlined,
          color: AppColors.mainColor,
          size: 18,
        ),
      ),
    );
  }
}

class _LinhaTabela extends StatelessWidget {
  final Widget os;
  final Widget setor;
  final Widget status;
  final Widget? acao;

  const _LinhaTabela({
    required this.os,
    required this.setor,
    required this.status,
    this.acao,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(flex: 2, child: os),
          Expanded(flex: 4, child: setor),
          Expanded(flex: 4, child: status),
          SizedBox(width: 24, child: acao),
        ],
      ),
    );
  }
}

class _EstadoVazio extends StatelessWidget {
  final String mensagem;
  final Widget? acao;

  const _EstadoVazio({required this.mensagem, this.acao});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            mensagem,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textSecondary),
          ),
          if (acao != null) acao!,
        ],
      ),
    );
  }
}

// =============================================================================
// Detalhes e finalização da OS
// =============================================================================

enum _AcaoOrdem { editar, executar, finalizar }

class _DetalhesOrdemDialog extends StatelessWidget {
  final OrdemServico ordem;
  final bool podeGerenciar;

  const _DetalhesOrdemDialog({required this.ordem, required this.podeGerenciar});

  _AcaoOrdem? get _proximaAcao => switch (ordem.status) {
        StatusOrdem.aberta => _AcaoOrdem.executar,
        StatusOrdem.emAndamento => _AcaoOrdem.finalizar,
        _ => null,
      };

  @override
  Widget build(BuildContext context) {
    final proximaAcao = _proximaAcao;
    final mostrarAcoes = podeGerenciar && proximaAcao != null;

    return _DialogBase(
      titulo: 'Detalhes da OS',
      children: [
        _LinhaDetalhe('Nº da OS', ordem.numero),
        _LinhaDetalhe('Data de Abertura', formatarData(ordem.dataAbertura)),
        _LinhaDetalhe(
          'Data de Conclusão',
          ordem.dataConclusao == null ? '-' : formatarData(ordem.dataConclusao!),
        ),
        _LinhaDetalhe('Setor', ordem.setor),
        _LinhaDetalhe(
          'Laboratório',
          ordem.laboratorio.isEmpty ? '-' : ordem.laboratorio,
        ),
        _LinhaDetalhe('Status', ordem.status.rotulo),
        const SizedBox(height: 6),
        const Text(
          'Descrição',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 4),
        Text(
          ordem.descricao,
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
        if (mostrarAcoes) ...[
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              OutlinedButton.icon(
                onPressed: () => Navigator.pop(context, _AcaoOrdem.editar),
                style: _estiloBotaoContorno,
                icon: const Icon(Icons.edit_outlined, size: 16),
                label: const Text('Editar'),
              ),
              FilledButton.icon(
                onPressed: () => Navigator.pop(context, proximaAcao),
                style: _estiloBotaoPequeno,
                icon: const Icon(Icons.play_arrow_rounded, size: 18),
                label: Text(
                  proximaAcao == _AcaoOrdem.executar ? 'Executar' : 'Finalizar',
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _LinhaDetalhe extends StatelessWidget {
  final String rotulo;
  final String valor;

  const _LinhaDetalhe(this.rotulo, this.valor);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(rotulo, style: const TextStyle(fontSize: 13)),
          Flexible(
            child: Text(
              valor,
              textAlign: TextAlign.end,
              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

/// Confirma a finalização e coleta a descrição exigida pelo backend.
class _ConfirmarFinalizacaoDialog extends StatefulWidget {
  const _ConfirmarFinalizacaoDialog();

  @override
  State<_ConfirmarFinalizacaoDialog> createState() =>
      _ConfirmarFinalizacaoDialogState();
}

class _ConfirmarFinalizacaoDialogState
    extends State<_ConfirmarFinalizacaoDialog> {
  final _descricaoController = TextEditingController();

  @override
  void dispose() {
    _descricaoController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final podeFinalizar = _descricaoController.text.trim().isNotEmpty;

    return _DialogBase(
      children: [
        const Text(
          'Tem certeza que deseja finalizar essa Ordem de Serviço?',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        const Text(
          'Essa ação não pode ser revertida.',
          style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _descricaoController,
          maxLines: 3,
          onChanged: (_) => setState(() {}),
          decoration: _decoracaoCampo('Descreva o serviço realizado'),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            OutlinedButton(
              onPressed: () => Navigator.pop(context),
              style: _estiloBotaoContorno,
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: podeFinalizar
                  ? () => Navigator.pop(context, _descricaoController.text)
                  : null,
              style: _estiloBotaoPequeno,
              child: const Text('Finalizar'),
            ),
          ],
        ),
      ],
    );
  }
}

/// Moldura comum dos diálogos: cantos arredondados, título e linha vermelha.
class _DialogBase extends StatelessWidget {
  final String? titulo;
  final List<Widget> children;

  const _DialogBase({this.titulo, required this.children});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (titulo != null) ...[
              Row(
                children: [
                  Expanded(
                    child: Text(
                      titulo!,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    tooltip: 'Fechar',
                    icon: const Icon(Icons.close_rounded, size: 18),
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
              const Divider(color: AppColors.mainColor, height: 8),
              const SizedBox(height: 6),
            ],
            ...children,
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// Criar / Editar Ordem de Serviço
// =============================================================================

class OrderFormScreen extends StatefulWidget {
  final ApiService api;

  /// Quando informado, a tela edita esta OS em vez de criar uma nova.
  final OrdemServico? ordem;

  const OrderFormScreen({super.key, required this.api, this.ordem});

  @override
  State<OrderFormScreen> createState() => _OrderFormScreenState();
}

class _OrderFormScreenState extends State<OrderFormScreen> {
  /// Usados quando ainda não há grupos com setor cadastrados no backend.
  static const _setoresPadrao = [
    'Eletroeletrônica',
    'Informática',
    'Mecânica',
    'Mecatrônica',
    'Química',
  ];

  final _formKey = GlobalKey<FormState>();
  final _descricaoController = TextEditingController();

  List<String> _setores = const [];
  List<SalaLabDetalhes> _salas = const [];
  late DateTime _dataAbertura;
  DateTime? _dataConclusao;
  String? _setor;
  int? _salaId;
  StatusOrdem _status = StatusOrdem.aberta;
  bool _carregando = true;
  bool _salvando = false;

  bool get _editando => widget.ordem != null;

  @override
  void initState() {
    super.initState();
    final ordem = widget.ordem;
    _dataAbertura = ordem?.dataAbertura ?? DateTime.now();
    _dataConclusao = ordem?.dataConclusao;
    _setor = ordem?.setor;
    _salaId = ordem?.salaId;
    _status = ordem?.status ?? StatusOrdem.aberta;
    _descricaoController.text = ordem?.descricao ?? '';
    _carregarOpcoes();
  }

  @override
  void dispose() {
    _descricaoController.dispose();
    super.dispose();
  }

  Future<void> _carregarOpcoes() async {
    try {
      final (setores, salas) =
          await (widget.api.listarSetores(), widget.api.listarSalas()).wait;
      _setores = {
        ...(setores.isEmpty ? _setoresPadrao : setores),
        if (_setor != null && _setor!.isNotEmpty) _setor!,
      }.toList();
      _salas = salas.where((sala) => sala.idSala != null).toList();
    } on ParallelWaitError {
      _setores = _setoresPadrao;
      _mostrarMensagem('Não foi possível carregar setores e laboratórios.');
    } finally {
      if (mounted) setState(() => _carregando = false);
    }
  }

  Future<void> _selecionarDataConclusao() async {
    final data = await showDatePicker(
      context: context,
      initialDate: _dataConclusao ?? DateTime.now(),
      firstDate: DateTime(_dataAbertura.year, _dataAbertura.month, _dataAbertura.day),
      lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
    );
    if (data != null) setState(() => _dataConclusao = data);
  }

  Future<void> _salvar() async {
    if (!_formKey.currentState!.validate()) return;

    final form = OrdemServicoForm(
      setor: _setor!,
      descricao: _descricaoController.text,
      salaId: _salaId!,
      status: _status,
      dataAbertura: _dataAbertura,
      dataConclusao: _dataConclusao,
      usuarioId: _editando ? null : widget.api.usuarioLogadoId,
    );

    setState(() => _salvando = true);
    try {
      final ordem = _editando
          ? await widget.api.editarOrdemServico(widget.ordem!.id, form)
          : await widget.api.criarOrdemServico(form);
      if (!mounted) return;
      _mostrarMensagem(
        _editando
            ? 'OS ${ordem.numero} atualizada com sucesso!'
            : 'OS ${ordem.numero} criada com sucesso!',
      );
      Navigator.pop(context, true);
    } on ApiException catch (e) {
      _mostrarMensagem(e.mensagem);
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  void _mostrarMensagem(String mensagem) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(mensagem)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _TituloCabecalho(
            _editando ? 'Editar Ordem de Serviço' : 'Criar Ordem de Serviço',
            onVoltar: () => Navigator.pop(context),
          ),
          Expanded(
            child: _carregando
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.mainColor),
                  )
                : _buildFormulario(),
          ),
        ],
      ),
    );
  }

  Widget _buildFormulario() {
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        children: [
          _CampoRotulado(
            rotulo: 'Nº da OS',
            child: _CampoSomenteLeitura(
              _editando ? widget.ordem!.numero : 'Gerado automaticamente',
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _CampoRotulado(
                  rotulo: 'Data de abertura',
                  obrigatorio: true,
                  child: _CampoSomenteLeitura(
                    formatarData(_dataAbertura),
                    icone: Icons.calendar_today_outlined,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _CampoRotulado(
                  rotulo: 'Data de conclusão',
                  child: _CampoData(
                    data: _dataConclusao,
                    onTap: _selecionarDataConclusao,
                  ),
                ),
              ),
            ],
          ),
          _CampoRotulado(
            rotulo: 'Setor',
            obrigatorio: true,
            child: _Seletor<String>(
              valor: _setor,
              opcoes: {for (final setor in _setores) setor: setor},
              onChanged: (setor) => setState(() => _setor = setor),
            ),
          ),
          _CampoRotulado(
            rotulo: 'Laboratório',
            obrigatorio: true,
            child: _Seletor<int>(
              valor: _salaId,
              opcoes: {for (final sala in _salas) sala.idSala!: sala.nome},
              onChanged: (id) => setState(() => _salaId = id),
            ),
          ),
          _CampoRotulado(
            rotulo: 'Status',
            obrigatorio: true,
            child: _Seletor<StatusOrdem>(
              valor: _status,
              opcoes: {
                for (final status in StatusOrdem.values)
                  if (status != StatusOrdem.concluida || _status == status)
                    status: status.rotulo,
              },
              onChanged: (status) => setState(() => _status = status!),
            ),
          ),
          _CampoRotulado(
            rotulo: 'Descrição',
            obrigatorio: true,
            child: TextFormField(
              controller: _descricaoController,
              minLines: 5,
              maxLines: 8,
              decoration: _decoracaoCampo('Descreva com detalhes o serviço'),
              validator: (valor) => (valor == null || valor.trim().isEmpty)
                  ? 'Informe a descrição'
                  : null,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              OutlinedButton(
                onPressed: _salvando ? null : () => Navigator.pop(context),
                style: _estiloBotaoContorno,
                child: const Text('Cancelar'),
              ),
              FilledButton(
                onPressed: _salvando ? null : _salvar,
                style: _estiloBotaoPequeno,
                child: Text(
                  _salvando ? 'Salvando...' : (_editando ? 'Salvar' : 'Criar'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CampoRotulado extends StatelessWidget {
  final String rotulo;
  final bool obrigatorio;
  final Widget child;

  const _CampoRotulado({
    required this.rotulo,
    required this.child,
    this.obrigatorio = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              text: rotulo,
              children: [
                if (obrigatorio)
                  const TextSpan(
                    text: ' *',
                    style: TextStyle(color: AppColors.mainColor),
                  ),
              ],
            ),
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 6),
          child,
        ],
      ),
    );
  }
}

class _CampoSomenteLeitura extends StatelessWidget {
  final String texto;
  final IconData? icone;

  const _CampoSomenteLeitura(this.texto, {this.icone});

  @override
  Widget build(BuildContext context) {
    return InputDecorator(
      decoration: _decoracaoCampo().copyWith(
        fillColor: const Color(0xFFD9D9DC),
        suffixIcon: icone == null ? null : Icon(icone, size: 18),
      ),
      child: Text(texto, style: const TextStyle(fontSize: 13)),
    );
  }
}

class _CampoData extends StatelessWidget {
  final DateTime? data;
  final VoidCallback onTap;

  const _CampoData({required this.data, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: InputDecorator(
        decoration: _decoracaoCampo().copyWith(
          suffixIcon: const Icon(Icons.calendar_today_outlined, size: 18),
        ),
        child: Text(
          data == null ? 'dd/mm/aaaa' : formatarData(data!),
          style: TextStyle(
            fontSize: 13,
            color: data == null ? AppColors.textSecondary : AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}

class _Seletor<T> extends StatelessWidget {
  final T? valor;
  final Map<T, String> opcoes;
  final ValueChanged<T?> onChanged;

  const _Seletor({
    required this.valor,
    required this.opcoes,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<T>(
      value: opcoes.containsKey(valor) ? valor : null,
      isExpanded: true,
      decoration: _decoracaoCampo('Selecione'),
      icon: const Icon(Icons.keyboard_arrow_down_rounded),
      items: [
        for (final MapEntry(:key, :value) in opcoes.entries)
          DropdownMenuItem(value: key, child: Text(value)),
      ],
      onChanged: onChanged,
      validator: (valor) => valor == null ? 'Selecione uma opção' : null,
    );
  }
}

// =============================================================================
// Estilos compartilhados da tela
// =============================================================================

InputDecoration _decoracaoCampo([String? dica]) {
  final borda = OutlineInputBorder(
    borderRadius: BorderRadius.circular(8),
    borderSide: BorderSide.none,
  );
  return InputDecoration(
    hintText: dica,
    hintStyle: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
    isDense: true,
    filled: true,
    fillColor: AppColors.inputFundo,
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    border: borda,
    enabledBorder: borda,
    focusedBorder: borda.copyWith(
      borderSide: const BorderSide(color: AppColors.mainColor),
    ),
  );
}

final _estiloBotaoPequeno = FilledButton.styleFrom(
  backgroundColor: AppColors.mainColor,
  foregroundColor: AppColors.white,
  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
  minimumSize: const Size(0, 34),
  shape: const StadiumBorder(),
  textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
);

final _estiloBotaoContorno = OutlinedButton.styleFrom(
  foregroundColor: AppColors.mainColor,
  side: const BorderSide(color: AppColors.mainColor),
  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
  minimumSize: const Size(0, 34),
  shape: const StadiumBorder(),
  textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
);
