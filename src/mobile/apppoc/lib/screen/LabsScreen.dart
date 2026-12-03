// ignore_for_file: file_names
import 'package:apppoc/models/patrimonio_model.dart';
import 'package:apppoc/services/api_service.dart';
import 'package:flutter/material.dart';

class LabsScreen extends StatefulWidget {
  final ApiService api;
  final ValueChanged<int>? onNavigate;

  const LabsScreen({
    super.key,
    required this.api,
    this.onNavigate,
  });

  @override
  State<LabsScreen> createState() => _LabsScreenState();
}

class _LabsScreenState extends State<LabsScreen> {
  static const _vermelho = Color(0xFFB71C1C);
  static const _fundo = Color(0xFFFFF3F4);

  final _pesquisaController = TextEditingController();
  final _justificativaController = TextEditingController();
  final Set<int> _ativosSelecionados = {};

  List<SalaLabDetalhes> _laboratorios = [];
  List<PatrimonioModel> _ativos = [];
  SalaLabDetalhes? _laboratorioAtual;
  bool _carregando = true;
  bool _enviando = false;
  String? _erro;
  String _filtroStatus = 'Todos';
  int? _destinoSalaId;
  DateTime _dataMovimentacao = DateTime.now();
  int _pagina = 0;

  @override
  void initState() {
    super.initState();
    _carregarLaboratorios();
  }

  @override
  void dispose() {
    _pesquisaController.dispose();
    _justificativaController.dispose();
    super.dispose();
  }

  Future<void> _carregarLaboratorios() async {
    setState(() {
      _carregando = true;
      _erro = null;
    });
    try {
      final laboratorios = await widget.api.listarSalas();
      if (!mounted) return;
      setState(() {
        _laboratorios = laboratorios;
        _carregando = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _erro = error.mensagem;
        _carregando = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _erro = 'Erro ao carregar laboratórios: $error';
        _carregando = false;
      });
    }
  }

  Future<void> _abrirLaboratorio(SalaLabDetalhes laboratorio) async {
    setState(() {
      _laboratorioAtual = laboratorio;
      _pagina = 1;
      _filtroStatus = 'Todos';
      _pesquisaController.clear();
      _ativosSelecionados.clear();
      _carregando = true;
      _erro = null;
    });
    await _carregarAtivos();
  }

  Future<void> _carregarAtivos() async {
    final laboratorio = _laboratorioAtual;
    if (laboratorio?.idSala == null) return;
    setState(() {
      _carregando = true;
      _erro = null;
    });
    try {
      final ativos = await widget.api.listarAtivos(salaId: laboratorio!.idSala);
      if (!mounted) return;
      setState(() {
        _ativos = ativos;
        _carregando = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _erro = error.mensagem;
        _carregando = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _erro = 'Erro ao carregar ativos: $error';
        _carregando = false;
      });
    }
  }

  void _voltarParaLaboratorios() {
    setState(() {
      _pagina = 0;
      _laboratorioAtual = null;
      _ativos.clear();
      _ativosSelecionados.clear();
      _pesquisaController.clear();
      _erro = null;
    });
  }

  void _abrirFormularioMovimentacao([PatrimonioModel? ativo]) {
    if (ativo != null && ativo.idAtivos != null) {
      _ativosSelecionados
        ..clear()
        ..add(ativo.idAtivos!);
    }
    if (_ativosSelecionados.isEmpty) return;

    final destinos = _laboratorios
        .where((lab) => lab.idSala != _laboratorioAtual?.idSala)
        .toList();
    _destinoSalaId = destinos.isEmpty ? null : destinos.first.idSala;
    _dataMovimentacao = DateTime.now();
    _justificativaController.clear();
    setState(() {
      _pagina = 2;
      _erro = null;
    });
  }

  Future<void> _enviarMovimentacao() async {
    final destinoId = _destinoSalaId;
    final justificativa = _justificativaController.text.trim();
    if (_ativosSelecionados.isEmpty ||
        destinoId == null ||
        justificativa.isEmpty) {
      setState(() => _erro = 'Selecione ativos e um laboratório e informe a justificativa.');
      return;
    }

    setState(() {
      _enviando = true;
      _erro = null;
    });
    var enviados = 0;
    String? falha;
    final selecionados = _ativos
        .where((ativo) =>
            ativo.idAtivos != null &&
            _ativosSelecionados.contains(ativo.idAtivos))
        .toList();

    for (final ativo in selecionados) {
      try {
        await widget.api.movimentarAtivo(
          ativoId: ativo.idAtivos!,
          salaId: destinoId,
          dataMovimentacao: _dataMovimentacao,
          justificativa: justificativa,
        );
        enviados++;
      } on ApiException catch (error) {
        falha = error.mensagem;
        break;
      } catch (error) {
        falha = 'Erro ao movimentar ${ativo.nome}: $error';
        break;
      }
    }

    if (!mounted) return;
    setState(() {
      _enviando = false;
      if (falha != null) {
        _erro = enviados > 0
            ? '$enviados ativo(s) movimentado(s). Falha no próximo: $falha'
            : falha;
      } else {
        _pagina = 1;
        _ativosSelecionados.clear();
      }
    });

    if (enviados > 0) {
      await _carregarAtivos();
      if (!mounted) return;
      if (falha == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$enviados ativo(s) movimentado(s) com sucesso.')),
        );
      }
    }
  }

  List<SalaLabDetalhes> get _laboratoriosFiltrados {
    final termo = _pesquisaController.text.trim().toLowerCase();
    if (termo.isEmpty) return _laboratorios;
    return _laboratorios.where((lab) {
      return lab.nome.toLowerCase().contains(termo) ||
          lab.localizacao.toLowerCase().contains(termo);
    }).toList();
  }

  List<PatrimonioModel> get _ativosFiltrados {
    final termo = _pesquisaController.text.trim().toLowerCase();
    return _ativos.where((ativo) {
      final correspondeBusca = termo.isEmpty ||
          ativo.nome.toLowerCase().contains(termo) ||
          ativo.codigoQr.toLowerCase().contains(termo);
      final correspondeStatus = switch (_filtroStatus) {
        'Ativo' => ativo.isAtivo,
        'Inativo' => !ativo.isAtivo,
        'Manutenção' => ativo.manutencao.isNotEmpty,
        _ => true,
      };
      return correspondeBusca && correspondeStatus;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final titulo = _pagina == 0
        ? 'Laboratórios'
        : _pagina == 1
            ? 'Ativos'
            : 'Movimentar ativo';

    return Scaffold(
      backgroundColor: const Color(0xFFF6F7F9),
      appBar: AppBar(
        backgroundColor: _vermelho,
        foregroundColor: Colors.white,
        title: Text(titulo, style: const TextStyle(fontSize: 18)),
        leading: _pagina == 0
            ? null
            : IconButton(
                tooltip: 'Voltar',
                icon: const Icon(Icons.arrow_back),
                onPressed: _pagina == 2
                    ? () => setState(() => _pagina = 1)
                    : _voltarParaLaboratorios,
              ),
      ),
      body: SafeArea(
        child: _pagina == 0
            ? _buildLaboratorios()
            : _pagina == 1
                ? _buildAtivos()
                : _buildMovimentacao(),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: 3,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: _vermelho,
        unselectedItemColor: Colors.black54,
        onTap: (index) {
          if (index != 3) widget.onNavigate?.call(index);
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            label: 'Início',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.assignment_outlined),
            label: 'Ordens',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.qr_code_scanner),
            label: 'Escanear',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.inventory_2_outlined),
            label: 'Labs',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            label: 'Perfil',
          ),
        ],
      ),
    );
  }

  Widget _buildLaboratorios() {
    return Column(
      children: [
        _campoPesquisa('Pesquisar laboratório'),
        Expanded(
          child: _buildConteudo(
            vazio: 'Nenhum laboratório cadastrado.',
            children: _laboratoriosFiltrados
                .map(_cartaoLaboratorio)
                .toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildAtivos() {
    final laboratorio = _laboratorioAtual!;
    final ativos = _ativosFiltrados;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 6),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              laboratorio.nome,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
          ),
        ),
        _campoPesquisa('Pesquisar ativo'),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            children: ['Todos', 'Ativo', 'Inativo', 'Manutenção'].map((status) {
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  label: Text(status),
                  selected: _filtroStatus == status,
                  onSelected: (_) => setState(() => _filtroStatus = status),
                  selectedColor: const Color(0xFFFFCDD2),
                  visualDensity: VisualDensity.compact,
                ),
              );
            }).toList(),
          ),
        ),
        Expanded(
          child: _buildConteudo(
            vazio: 'Nenhum ativo encontrado neste laboratório.',
            children: ativos.map(_linhaAtivo).toList(),
          ),
        ),
        if (_ativosSelecionados.isNotEmpty && _pagina == 1)
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: _vermelho),
                  onPressed: () => _abrirFormularioMovimentacao(),
                  icon: const Icon(Icons.swap_horiz),
                  label: Text('Movimentar (${_ativosSelecionados.length})'),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildMovimentacao() {
    final destinos = _laboratorios
        .where((lab) => lab.idSala != _laboratorioAtual?.idSala)
        .toList();
    final ativosSelecionados = _ativos
        .where((ativo) =>
            ativo.idAtivos != null &&
            _ativosSelecionados.contains(ativo.idAtivos))
        .toList();

    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        _campoData(),
        const SizedBox(height: 16),
        const Text('Ativos selecionados *'),
        const SizedBox(height: 6),
        ...ativosSelecionados.map(
          (ativo) => Container(
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _fundo,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text('${ativo.codigoQr}  ${ativo.nome}'),
          ),
        ),
        const SizedBox(height: 10),
        const Text('Novo local *'),
        const SizedBox(height: 6),
        DropdownButtonFormField<int>(
          value: _destinoSalaId,
          decoration: _decoracaoCampo('Selecione o laboratório'),
          items: destinos
              .where((lab) => lab.idSala != null)
              .map(
                (lab) => DropdownMenuItem(
                  value: lab.idSala!,
                  child: Text('${lab.nome} • ${lab.localizacao}'),
                ),
              )
              .toList(),
          onChanged: _enviando
              ? null
              : (value) => setState(() => _destinoSalaId = value),
        ),
        const SizedBox(height: 16),
        const Text('Justificativa *'),
        const SizedBox(height: 6),
        TextField(
          controller: _justificativaController,
          enabled: !_enviando,
          maxLines: 5,
          decoration: _decoracaoCampo('Descreva o motivo da movimentação'),
        ),
        if (_erro != null) ...[
          const SizedBox(height: 12),
          Text(_erro!, style: const TextStyle(color: Colors.red)),
        ],
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _enviando
                    ? null
                    : () => setState(() {
                          _pagina = 1;
                          _erro = null;
                        }),
                child: const Text('Cancelar'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: _vermelho),
                onPressed: _enviando ? null : _enviarMovimentacao,
                child: _enviando
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Enviar'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _campoData() {
    final data = _dataMovimentacao;
    final dataTexto =
        '${data.day.toString().padLeft(2, '0')}/${data.month.toString().padLeft(2, '0')}/${data.year}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Data da movimentação *'),
        const SizedBox(height: 6),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            alignment: Alignment.centerLeft,
            foregroundColor: Colors.black87,
            side: const BorderSide(color: Color(0xFFDDDDDD)),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          ),
          onPressed: _enviando
              ? null
              : () async {
                  final selecionada = await showDatePicker(
                    context: context,
                    initialDate: _dataMovimentacao,
                    firstDate: DateTime(2000),
                    lastDate: DateTime(2100),
                  );
                  if (selecionada != null) {
                    setState(() => _dataMovimentacao = selecionada);
                  }
                },
          icon: const Icon(Icons.calendar_today_outlined, size: 18),
          label: Text(dataTexto),
        ),
      ],
    );
  }

  Widget _campoPesquisa(String dica) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      child: TextField(
        controller: _pesquisaController,
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          hintText: dica,
          prefixIcon: const Icon(Icons.search, size: 20),
          filled: true,
          fillColor: _fundo,
          contentPadding: const EdgeInsets.symmetric(vertical: 10),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(22),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  Widget _buildConteudo({
    required String vazio,
    required List<Widget> children,
  }) {
    if (_carregando) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_erro != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_erro!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _pagina == 0 ? _carregarLaboratorios : _carregarAtivos,
                icon: const Icon(Icons.refresh),
                label: const Text('Tentar novamente'),
              ),
            ],
          ),
        ),
      );
    }
    if (children.isEmpty) return Center(child: Text(vazio));
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      children: children,
    );
  }

  Widget _cartaoLaboratorio(SalaLabDetalhes laboratorio) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _fundo,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            laboratorio.nome,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          Text(laboratorio.localizacao),
          if (laboratorio.responsavelNome.isNotEmpty)
            Text(
              'Responsável: ${laboratorio.responsavelNome}',
              style: const TextStyle(fontSize: 12, color: Colors.black54),
            ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              style: FilledButton.styleFrom(backgroundColor: _vermelho),
              onPressed: () => _abrirLaboratorio(laboratorio),
              child: const Text('Ver Ativos'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _linhaAtivo(PatrimonioModel ativo) {
    final id = ativo.idAtivos;
    final status = ativo.manutencao.isNotEmpty
        ? 'MNT'
        : ativo.isAtivo
            ? 'ATV'
            : 'INAT';
    final statusCor = ativo.manutencao.isNotEmpty
        ? Colors.orange
        : ativo.isAtivo
            ? Colors.green
            : _vermelho;
    return Card(
      margin: const EdgeInsets.only(bottom: 4),
      color: _fundo,
      elevation: 0,
      child: ListTile(
        onTap: () => _mostrarDetalhes(ativo),
        leading: id == null
            ? null
            : Checkbox(
                value: _ativosSelecionados.contains(id),
                activeColor: _vermelho,
                onChanged: (selecionado) => setState(() {
                  if (selecionado == true) {
                    _ativosSelecionados.add(id);
                  } else {
                    _ativosSelecionados.remove(id);
                  }
                }),
              ),
        title: Text(
          ativo.codigoQr,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
        ),
        subtitle: Text(ativo.nome, maxLines: 1, overflow: TextOverflow.ellipsis),
        trailing: Chip(
          label: Text(status, style: const TextStyle(fontSize: 10)),
          backgroundColor: statusCor.withValues(alpha: 0.15),
          visualDensity: VisualDensity.compact,
        ),
      ),
    );
  }

  Future<void> _mostrarDetalhes(PatrimonioModel ativo) async {
    await showDialog<void>(
      context: context,
      builder: (contexto) => AlertDialog(
        title: const Text('Detalhes do ativo'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _detalhe('NI', ativo.codigoQr),
            _detalhe('Nome', ativo.nome),
            _detalhe('Local de origem', ativo.salaOrigemNome),
            _detalhe('Local atual', ativo.salaAtualNome),
            _detalhe('Status', ativo.status),
            if (ativo.descricao.isNotEmpty) _detalhe('Descrição', ativo.descricao),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(contexto),
            child: const Text('Fechar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _vermelho),
            onPressed: ativo.idAtivos == null
                ? null
                : () {
                    Navigator.pop(contexto);
                    setState(() {
                      _ativosSelecionados
                        ..clear()
                        ..add(ativo.idAtivos!);
                    });
                    _abrirFormularioMovimentacao(ativo);
                  },
            child: const Text('Movimentar'),
          ),
        ],
      ),
    );
  }

  Widget _detalhe(String rotulo, String valor) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text(rotulo)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(valor, textAlign: TextAlign.end),
          ),
        ],
      ),
    );
  }

  InputDecoration _decoracaoCampo(String dica) {
    return InputDecoration(
      hintText: dica,
      filled: true,
      fillColor: const Color(0xFFF1F1F1),
      contentPadding: const EdgeInsets.all(12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide.none,
      ),
    );
  }
}