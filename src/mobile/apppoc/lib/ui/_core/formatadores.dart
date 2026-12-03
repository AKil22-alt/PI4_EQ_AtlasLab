// Funções de formatação de datas usadas pelas telas.

String _doisDigitos(int valor) => valor.toString().padLeft(2, '0');

/// 14/09/2026
String formatarData(DateTime data) =>
    '${_doisDigitos(data.day)}/${_doisDigitos(data.month)}/${data.year}';

/// Tempo decorrido em formato curto: "40 s", "10 min", "2 h", "3 d".
String tempoDecorrido(DateTime data, {DateTime? agora}) {
  final diferenca = (agora ?? DateTime.now()).difference(data);
  if (diferenca.inSeconds < 60) return '${diferenca.inSeconds.clamp(0, 59)} s';
  if (diferenca.inMinutes < 60) return '${diferenca.inMinutes} min';
  if (diferenca.inHours < 24) return '${diferenca.inHours} h';
  return '${diferenca.inDays} d';
}

/// Saudação conforme o horário do dia.
String saudacao({DateTime? agora}) {
  final hora = (agora ?? DateTime.now()).hour;
  if (hora < 12) return 'Bom dia';
  if (hora < 18) return 'Boa tarde';
  return 'Boa noite';
}
