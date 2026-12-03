// Arquivo para estilizar as cores do aplicativo

import 'package:flutter/material.dart';

// Classe abstrata com as cores padrão do aplicativo
abstract class AppColors {
  // Cores base do projeto (vermelho bordô do protótipo)
  static const Color backgroundColor = Color(0xFFF7F7F8);
  static const Color mainColor = Color(0xFFA8121C);
  static const Color fundoCards = Color(0xFFC62828);

  // Variações e cores complementares para padronização
  static const Color mainColorDark = Color(0xFF6E0A12);
  static const Color mainColorLight = Color(0xFFD32F3A);
  static const Color fundoCardsClaro = Color(0xFFFDEDEF);
  static const Color fundoRosa = Color(0xFFFBE3E6);
  static const Color borderCard = Color(0xFFF3C7CC);
  static const Color inputFundo = Color(0xFFEDEDEF);

  /// Degradê usado nos cabeçalhos das telas
  static const LinearGradient gradienteCabecalho = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [mainColorDark, Color(0xFF8E0F18), mainColor],
  );

  // Cores de texto
  static const Color textPrimary = Color(0xFF1F1F24);
  static const Color textSecondary = Color(0xFF6C6C75);
  static const Color textOnMain = Colors.white;

  // Status e destaques
  static const Color statusAtivo = Color(0xFF2E7D32);
  static const Color statusAtivoFundo = Color(0xFFE8F5E9);
  static const Color statusInativo = Color(0xFFC62828);
  static const Color statusInativoFundo = Color(0xFFFFEBEE);
  static const Color statusAndamento = Color(0xFFE65100);
  static const Color statusAndamentoFundo = Color(0xFFFFF3E0);

  // Cores neutras
  static const Color white = Colors.white;
  static const Color divider = Color(0xFFEEEEEE);
}
