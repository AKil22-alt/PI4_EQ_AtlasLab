// Modelos de Ordem de Serviço e Atividades recentes, mapeados do backend Django.

/// Status aceitos por `OrdemServico.Status` no backend.
enum StatusOrdem {
  aberta('ABERTA', 'Aberto'),
  emAndamento('EM_ANDAMENTO', 'Em andamento'),
  concluida('CONCLUIDA', 'Concluído'),
  cancelada('CANCELADA', 'Cancelado');

  final String valorApi;
  final String rotulo;

  const StatusOrdem(this.valorApi, this.rotulo);

  static StatusOrdem fromApi(String? valor) => StatusOrdem.values.firstWhere(
        (status) => status.valorApi == valor,
        orElse: () => StatusOrdem.aberta,
      );
}

class OrdemServico {
  final int id;

  /// O backend não possui campo "setor": ele é salvo no `titulo` da OS.
  final String setor;
  final String descricao;
  final DateTime dataAbertura;
  final DateTime? dataConclusao;
  final StatusOrdem status;
  final int? salaId;
  final String laboratorio;
  final int? responsavelId;
  final String responsavelNome;
  final List<int> usuariosIds;

  const OrdemServico({
    required this.id,
    required this.setor,
    required this.descricao,
    required this.dataAbertura,
    required this.status,
    this.dataConclusao,
    this.salaId,
    this.laboratorio = '',
    this.responsavelId,
    this.responsavelNome = '',
    this.usuariosIds = const [],
  });

  /// Número formatado como no protótipo: 00001
  String get numero => formatarNumero(id);

  static String formatarNumero(int id) => id.toString().padLeft(5, '0');

  factory OrdemServico.fromJson(Map<String, dynamic> json) {
    final salas = _listaDeMapas(json['salas_detalhes']);
    final sala = salas.isEmpty ? null : salas.first;
    final responsavel = json['responsavel_detalhes'];

    return OrdemServico(
      id: _inteiro(json['id_ordem']) ?? 0,
      setor: json['titulo']?.toString() ?? '',
      descricao: json['descricao']?.toString() ?? '',
      dataAbertura: DateTime.tryParse(json['data_hora']?.toString() ?? '')
              ?.toLocal() ??
          DateTime.now(),
      dataConclusao: DateTime.tryParse(json['data_termino']?.toString() ?? ''),
      status: StatusOrdem.fromApi(json['status']?.toString()),
      salaId: _inteiro(sala?['id_sala']),
      laboratorio: sala?['nome']?.toString() ?? '',
      responsavelId: responsavel is Map ? _inteiro(responsavel['id_user']) : null,
      responsavelNome:
          responsavel is Map ? responsavel['nome']?.toString() ?? '' : '',
      usuariosIds: _listaDeMapas(json['usuarios_detalhes'])
          .map((usuario) => _inteiro(usuario['id_user']))
          .whereType<int>()
          .toList(),
    );
  }
}

/// Dados enviados ao criar/editar uma OS (`POST`/`PATCH /api/ordens-servico/`).
class OrdemServicoForm {
  final String setor;
  final String descricao;
  final int salaId;
  final StatusOrdem status;
  final DateTime dataAbertura;
  final DateTime? dataConclusao;
  final int? usuarioId;

  const OrdemServicoForm({
    required this.setor,
    required this.descricao,
    required this.salaId,
    required this.status,
    required this.dataAbertura,
    this.dataConclusao,
    this.usuarioId,
  });

  Map<String, dynamic> toJson() => {
        'titulo': setor,
        'descricao': descricao.trim(),
        'status': status.valorApi,
        'data_hora': dataAbertura.toUtc().toIso8601String(),
        'data_termino': dataConclusao == null ? null : _apenasData(dataConclusao!),
        'sala_ids': [salaId],
        if (usuarioId != null) ...{
          'responsavel': usuarioId,
          'usuario_ids': [usuarioId],
        },
      };

  static String _apenasData(DateTime data) =>
      '${data.year.toString().padLeft(4, '0')}-'
      '${data.month.toString().padLeft(2, '0')}-'
      '${data.day.toString().padLeft(2, '0')}';
}

enum TipoAtividade { movimentacao, ordemCriada, ordemConcluida }

/// Item exibido em "Últimas Atividades" na Home.
class Atividade {
  final String titulo;
  final DateTime dataHora;
  final TipoAtividade tipo;

  const Atividade({
    required this.titulo,
    required this.dataHora,
    required this.tipo,
  });

  factory Atividade.daOrdem(OrdemServico ordem) {
    final autor =
        ordem.responsavelNome.isEmpty ? 'Alguém' : ordem.responsavelNome;
    final concluida = ordem.status == StatusOrdem.concluida;
    return Atividade(
      titulo: concluida
          ? '$autor completou a OS ${ordem.numero}'
          : '$autor criou a OS ${ordem.numero}',
      dataHora: ordem.dataAbertura,
      tipo: concluida ? TipoAtividade.ordemConcluida : TipoAtividade.ordemCriada,
    );
  }

  factory Atividade.daMovimentacao(Map<String, dynamic> json) {
    final usuario = json['usuario_detalhes'];
    final ativo = json['ativo_detalhes'];
    final autor = usuario is Map ? usuario['nome']?.toString() : null;
    final nomeAtivo = ativo is Map ? ativo['nome']?.toString() : null;
    return Atividade(
      titulo: '${autor ?? 'Alguém'} movimentou ${nomeAtivo ?? 'um ativo'}',
      dataHora:
          DateTime.tryParse(json['data_hora']?.toString() ?? '')?.toLocal() ??
              DateTime.now(),
      tipo: TipoAtividade.movimentacao,
    );
  }
}

int? _inteiro(dynamic valor) =>
    valor is int ? valor : int.tryParse(valor?.toString() ?? '');

List<Map<String, dynamic>> _listaDeMapas(dynamic valor) => valor is List
    ? valor.whereType<Map>().map(Map<String, dynamic>.from).toList()
    : const [];
