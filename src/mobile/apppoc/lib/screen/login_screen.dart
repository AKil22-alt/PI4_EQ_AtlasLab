import 'package:apppoc/screen/Home.dart';
import 'package:apppoc/screen/cadastro_screen.dart';
import 'package:apppoc/services/api_service.dart';
import 'package:apppoc/ui/_core/app_colors.dart';
import 'package:apppoc/ui/widgets/auth_layout.dart';
import 'package:flutter/material.dart';

class LoginScreen extends StatefulWidget {
  final ApiService? api;
  final String? initialEmail;

  const LoginScreen({super.key, this.api, this.initialEmail});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _senha = TextEditingController();

  late final ApiService _api;
  bool _carregando = false;
  bool _senhaOculta = true;

  @override
  void initState() {
    super.initState();
    _api = widget.api ?? ApiService();
    _email.text = widget.initialEmail ?? '';
  }

  @override
  void dispose() {
    _email.dispose();
    _senha.dispose();
    super.dispose();
  }

  Future<void> _entrar() async {
    if (_carregando || !_formKey.currentState!.validate()) return;
    setState(() => _carregando = true);

    try {
      final resposta = await _api.login(_email.text.trim(), _senha.text);
      if (!mounted) return;

      final usuario = resposta['usuario'] as Map<String, dynamic>?;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => TelaHome(
            nomeUsuario: usuario?['nome'] as String?,
            api: _api,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e is ApiException ? e.mensagem : 'Falha no Login: $e'),
          backgroundColor: AppColors.statusInativo,
        ),
      );
    } finally {
      if (mounted) setState(() => _carregando = false);
    }
  }

  Future<void> _irParaCadastro() async {
    final emailCadastrado = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => CadastroScreen(api: _api)),
    );
    // Pré-preenche o e-mail de quem acabou de solicitar cadastro
    if (emailCadastrado != null && emailCadastrado.isNotEmpty) {
      _email.text = emailCadastrado;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthLayout(
      titulo: 'Login',
      subtitulo: 'Acesse com sua conta para continuar',
      formulario: Form(
        key: _formKey,
        child: Column(
          children: [
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              textInputAction: TextInputAction.next,
              decoration: decoracaoCampoAuth(
                rotulo: 'E-mail',
                dica: 'Digite seu e-mail',
                icone: Icons.email_outlined,
              ),
              validator: (v) => validarEmail(v, mensagemVazio: 'Informe o e-mail'),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _senha,
              obscureText: _senhaOculta,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _entrar(),
              decoration: decoracaoCampoAuth(
                rotulo: 'Senha',
                dica: 'Digite sua senha',
                icone: Icons.lock_outline_rounded,
                sufixo: BotaoVisibilidadeSenha(
                  oculta: _senhaOculta,
                  onPressed: () => setState(() => _senhaOculta = !_senhaOculta),
                ),
              ),
              validator: (v) => v == null || v.isEmpty ? 'Informe a senha' : null,
            ),
          ],
        ),
      ),
      acoes: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BotaoAuth(
            texto: 'Entrar',
            textoCarregando: 'Entrando...',
            icone: Icons.login_rounded,
            carregando: _carregando,
            onPressed: _entrar,
          ),
          const SizedBox(height: 14),
          LinkAuth(
            pergunta: 'Não tem uma conta?',
            acao: 'Cadastre-se',
            onTap: _irParaCadastro,
          ),
        ],
      ),
    );
  }
}
