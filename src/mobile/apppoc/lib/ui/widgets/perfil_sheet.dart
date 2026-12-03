import 'package:apppoc/screen/login_screen.dart';
import 'package:apppoc/services/api_service.dart';
import 'package:apppoc/ui/_core/app_colors.dart';
import 'package:flutter/material.dart';

const _cargos = {'ADM': 'Administrador', 'TEC': 'Técnico', 'CLB': 'Colaborador'};

/// Exibe os dados do usuário logado e a opção de sair da conta.
Future<void> mostrarPerfil(BuildContext context, ApiService? api) {
  final usuario = api?.usuarioLogado ?? const {};
  final nome = usuario['nome']?.toString() ?? 'Usuário AtlasLab';
  final email = usuario['email']?.toString();
  final cargo = usuario['cargo']?.toString();

  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (sheetContext) => Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircleAvatar(
            radius: 30,
            backgroundColor: AppColors.fundoRosa,
            child: Icon(Icons.person_rounded, color: AppColors.mainColor, size: 32),
          ),
          const SizedBox(height: 12),
          Text(
            nome,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          if (email != null) _InfoSecundaria(email),
          if (cargo != null) _InfoSecundaria(_cargos[cargo] ?? cargo),
          const SizedBox(height: 20),
          if (api != null)
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.mainColor,
                  side: const BorderSide(color: AppColors.mainColor),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                icon: const Icon(Icons.logout_rounded),
                label: const Text('Sair da conta'),
                onPressed: () => _sair(sheetContext, api),
              ),
            ),
        ],
      ),
    ),
  );
}

Future<void> _sair(BuildContext context, ApiService api) async {
  final navigator = Navigator.of(context);
  await api.logout();
  navigator.pushAndRemoveUntil(
    MaterialPageRoute(builder: (_) => LoginScreen(api: api)),
    (_) => false,
  );
}

class _InfoSecundaria extends StatelessWidget {
  final String texto;

  const _InfoSecundaria(this.texto);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text(texto, style: const TextStyle(color: AppColors.textSecondary)),
      );
}
