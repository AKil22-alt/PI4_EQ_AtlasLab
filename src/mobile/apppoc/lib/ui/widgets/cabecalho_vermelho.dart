import 'package:apppoc/ui/_core/app_colors.dart';
import 'package:flutter/material.dart';

/// Cabeçalho em degradê bordô com cantos inferiores arredondados.
class CabecalhoVermelho extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const CabecalhoVermelho({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(20, 14, 20, 22),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: AppColors.gradienteCabecalho,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(22)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}
