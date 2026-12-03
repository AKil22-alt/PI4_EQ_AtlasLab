import 'package:apppoc/screen/login_screen.dart';
import 'package:apppoc/services/api_service.dart';
import 'package:apppoc/ui/_core/app_colors.dart';
import 'package:apppoc/ui/widgets/auth_layout.dart';
import 'package:flutter/material.dart';

class CadastroScreen extends StatefulWidget {
  final ApiService? api;

  const CadastroScreen({super.key, this.api});

  @override
  State<CadastroScreen> createState() => _CadastroScreenState();
}

class _CadastroScreenState extends State<CadastroScreen> {
  static const _mensagemPadrao =
      'Solicitação enviada! Aguarde a aprovação de um administrador no painel web para acessar o app.';

  final _formKey = GlobalKey<FormState>();
  final _nome = TextEditingController();
  final _email = TextEditingController();
  final _senha = TextEditingController();
  final _confirmarSenha = TextEditingController();

  late final ApiService _api;
  bool _carregando = false;
  bool _senhaOculta = true;
  bool _confirmacaoOculta = true;

  @override
  void initState() {
    super.initState();
    _api = widget.api ?? ApiService();
  }

  @override
  void dispose() {
    _nome.dispose();
    _email.dispose();
    _senha.dispose();
    _confirmarSenha.dispose();
    super.dispose();
  }

  /// Envia a solicitação de cadastro, que fica pendente de aprovação no painel web.
  Future<void> _cadastrar() async {
    if (_carregando || !_formKey.currentState!.validate()) return;
    setState(() => _carregando = true);

    try {
      final email = _email.text.trim().toLowerCase();
      final mensagem = await _api.cadastrar(
        nome: _nome.text.trim(),
        email: email,
        senha: _senha.text,
      );
      if (!mounted) return;
      setState(() => _carregando = false);

      await _mostrarConfirmacao(mensagem.isNotEmpty ? mensagem : _mensagemPadrao);
      if (mounted) _voltarParaLogin(email);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e is ApiException ? e.mensagem : 'Erro ao cadastrar: $e'),
          backgroundColor: AppColors.statusInativo,
        ),
      );
    } finally {
      if (mounted) setState(() => _carregando = false);
    }
  }

  Future<void> _mostrarConfirmacao(String mensagem) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.check_circle_rounded, color: AppColors.statusAtivo, size: 28),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Solicitação Enviada',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(mensagem, style: const TextStyle(fontSize: 15, height: 1.4)),
            const SizedBox(height: 10),
            const Text(
              'Um administrador precisa aprovar seu pedido na aba "Solicitações de entrada" do painel web antes do seu primeiro login.',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Entendi'),
          ),
        ],
      ),
    );
  }

  void _voltarParaLogin(String email) {
    if (Navigator.canPop(context)) {
      Navigator.pop(context, email);
      return;
    }
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => LoginScreen(api: _api, initialEmail: email),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AuthLayout(
      titulo: 'Cadastro',
      subtitulo: 'Preencha os dados para solicitar seu acesso',
      fracaoOnda: 0.74,
      formulario: Form(
        key: _formKey,
        child: Column(
          children: [
            TextFormField(
              controller: _nome,
              textInputAction: TextInputAction.next,
              textCapitalization: TextCapitalization.words,
              decoration: decoracaoCampoAuth(
                rotulo: 'Nome Completo',
                dica: 'Digite seu nome completo',
                icone: Icons.badge_outlined,
              ),
              validator: _validarNome,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _email,
              textInputAction: TextInputAction.next,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              decoration: decoracaoCampoAuth(
                rotulo: 'E-mail',
                dica: 'Digite seu e-mail',
                icone: Icons.email_outlined,
              ),
              validator: (v) =>
                  validarEmail(v, mensagemVazio: 'Informe seu e-mail'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _senha,
              obscureText: _senhaOculta,
              textInputAction: TextInputAction.next,
              decoration: decoracaoCampoAuth(
                rotulo: 'Senha',
                dica: 'Crie uma senha (mínimo 8 caracteres)',
                icone: Icons.lock_outline_rounded,
                sufixo: BotaoVisibilidadeSenha(
                  oculta: _senhaOculta,
                  onPressed: () => setState(() => _senhaOculta = !_senhaOculta),
                ),
              ),
              validator: _validarSenha,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _confirmarSenha,
              obscureText: _confirmacaoOculta,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _cadastrar(),
              decoration: decoracaoCampoAuth(
                rotulo: 'Confirmar Senha',
                dica: 'Repita sua senha',
                icone: Icons.lock_outline_rounded,
                sufixo: BotaoVisibilidadeSenha(
                  oculta: _confirmacaoOculta,
                  onPressed: () =>
                      setState(() => _confirmacaoOculta = !_confirmacaoOculta),
                ),
              ),
              validator: _validarConfirmacao,
            ),
          ],
        ),
      ),
      acoes: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BotaoAuth(
            texto: 'Cadastrar',
            textoCarregando: 'Enviando solicitação...',
            icone: Icons.person_add_rounded,
            carregando: _carregando,
            onPressed: _cadastrar,
          ),
          const SizedBox(height: 14),
          LinkAuth(
            pergunta: 'Já tem uma conta?',
            acao: 'Entrar',
            onTap: () => Navigator.maybePop(context),
          ),
        ],
      ),
    );
  }

  String? _validarNome(String? valor) {
    final nome = valor?.trim() ?? '';
    if (nome.isEmpty) return 'Informe seu nome completo';
    if (nome.length < 3) return 'O nome deve ter pelo menos 3 caracteres';
    return null;
  }

  String? _validarSenha(String? valor) {
    if (valor == null || valor.isEmpty) return 'Crie uma senha';
    if (valor.length < 8) return 'A senha deve ter pelo menos 8 caracteres';
    return null;
  }

  String? _validarConfirmacao(String? valor) {
    if (valor == null || valor.isEmpty) return 'Confirme sua senha';
    if (valor != _senha.text) return 'As senhas não coincidem';
    return null;
  }
}
