import 'package:apppoc/ui/_core/app_colors.dart';
import 'package:flutter/material.dart';

/// Abas da barra inferior, na mesma ordem usada pela LabsScreen.
enum AbaApp { inicio, ordens, escanear, laboratorios, perfil }

/// Barra de navegação inferior comum às telas principais.
class AppBottomNav extends StatelessWidget {
  final AbaApp abaAtual;
  final ValueChanged<AbaApp> onSelecionar;

  const AppBottomNav({
    super.key,
    required this.abaAtual,
    required this.onSelecionar,
  });

  static const _itens = [
    (Icons.home_outlined, Icons.home_rounded, 'Início'),
    (Icons.assignment_outlined, Icons.assignment_rounded, 'Ordens'),
    (Icons.qr_code_scanner_rounded, Icons.qr_code_scanner_rounded, 'Escanear'),
    (Icons.inventory_2_outlined, Icons.inventory_2_rounded, 'Labs'),
    (Icons.person_outline_rounded, Icons.person_rounded, 'Perfil'),
  ];

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: BottomNavigationBar(
        currentIndex: abaAtual.index,
        onTap: (index) => onSelecionar(AbaApp.values[index]),
        type: BottomNavigationBarType.fixed,
        backgroundColor: AppColors.white,
        elevation: 0,
        selectedItemColor: AppColors.mainColor,
        unselectedItemColor: AppColors.textPrimary,
        selectedFontSize: 11,
        unselectedFontSize: 11,
        showUnselectedLabels: false,
        selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold),
        items: [
          for (final (icone, iconeAtivo, rotulo) in _itens)
            BottomNavigationBarItem(
              icon: Icon(icone),
              activeIcon: Icon(iconeAtivo),
              label: rotulo,
            ),
        ],
      ),
    );
  }
}
