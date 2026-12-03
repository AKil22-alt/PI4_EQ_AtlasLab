import 'package:apppoc/ui/_core/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Estrutura visual comum às telas de Login e Cadastro: fundo vermelho,
/// onda branca com o formulário, logo e botão de voltar.
///
/// Com o teclado aberto a logo encolhe e a onda passa a começar logo abaixo
/// dela, evitando que os campos fiquem sobrepostos à logo.
class AuthLayout extends StatelessWidget {
  final String titulo;
  final String subtitulo;
  final Widget formulario;
  final Widget acoes;

  /// Fração da altura da tela ocupada pela onda com o teclado fechado.
  final double fracaoOnda;

  const AuthLayout({
    super.key,
    required this.titulo,
    required this.subtitulo,
    required this.formulario,
    required this.acoes,
    this.fracaoOnda = 0.66,
  });

  static const _duracao = Duration(milliseconds: 250);
  static const _margemTopo = 12.0;
  static const _logoNormal = 85.0;
  static const _logoCompacta = 48.0;

  @override
  Widget build(BuildContext context) {
    final alturaTela = MediaQuery.sizeOf(context).height;
    final topoSeguro = MediaQuery.paddingOf(context).top;
    final tecladoAberto = MediaQuery.viewInsetsOf(context).bottom > 0;

    final alturaOnda = (alturaTela * fracaoOnda).clamp(520.0, 720.0);
    final topoOnda = tecladoAberto
        ? topoSeguro + _margemTopo + _logoCompacta + 8
        : alturaTela - alturaOnda;
    final espacoCurva =
        tecladoAberto ? 44.0 : (alturaOnda * 0.17 + 35).clamp(100.0, 140.0);

    return Scaffold(
      backgroundColor: AppColors.backgroundColor,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: -alturaTela * 0.16,
            left: 0,
            right: 0,
            height: alturaTela * 1.16,
            child: Image.asset(
              'assets/images/splash.png',
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
            ),
          ),
          AnimatedPositioned(
            duration: _duracao,
            curve: Curves.easeOutQuad,
            left: 0,
            right: 0,
            top: topoOnda,
            bottom: 0,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  'assets/images/rectangle_splash.png',
                  fit: BoxFit.fill,
                ),
                SafeArea(
                  top: false,
                  child: _ConteudoRolavel(
                    espacoTopo: espacoCurva,
                    titulo: titulo,
                    subtitulo: tecladoAberto ? null : subtitulo,
                    formulario: formulario,
                    acoes: acoes,
                  ),
                ),
              ],
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, _margemTopo, 20, 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (Navigator.canPop(context)) const _BotaoVoltar(),
                  const Spacer(),
                  _Logo(tamanho: tecladoAberto ? _logoCompacta : _logoNormal),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ConteudoRolavel extends StatelessWidget {
  final double espacoTopo;
  final String titulo;
  final String? subtitulo;
  final Widget formulario;
  final Widget acoes;

  const _ConteudoRolavel({
    required this.espacoTopo,
    required this.titulo,
    required this.subtitulo,
    required this.formulario,
    required this.acoes,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const ClampingScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: IntrinsicHeight(
            child: Padding(
              padding: EdgeInsets.fromLTRB(28, espacoTopo, 28, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    titulo,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (subtitulo != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      subtitulo!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 15,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                  const SizedBox(height: 22),
                  formulario,
                  const Spacer(),
                  const SizedBox(height: 18),
                  acoes,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Logo extends StatelessWidget {
  final double tamanho;

  const _Logo({required this.tamanho});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: AuthLayout._duracao,
      curve: Curves.easeOutQuad,
      width: tamanho,
      height: tamanho,
      child: SvgPicture.asset('assets/images/logo.svg', fit: BoxFit.contain),
    );
  }
}

class _BotaoVoltar extends StatelessWidget {
  const _BotaoVoltar();

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Voltar',
      style: IconButton.styleFrom(
        backgroundColor: AppColors.white.withValues(alpha: 0.85),
        padding: const EdgeInsets.all(10),
      ),
      icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textPrimary),
      onPressed: () => Navigator.maybePop(context),
    );
  }
}

/// Decoração padrão dos campos de texto das telas de autenticação.
InputDecoration decoracaoCampoAuth({
  required String rotulo,
  required String dica,
  required IconData icone,
  Widget? sufixo,
}) {
  OutlineInputBorder borda(Color cor, [double largura = 1]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: cor, width: largura),
      );

  return InputDecoration(
    labelText: rotulo,
    hintText: dica,
    prefixIcon: Icon(icone, color: AppColors.mainColor),
    suffixIcon: sufixo,
    filled: true,
    fillColor: AppColors.white.withValues(alpha: 0.9),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    border: borda(AppColors.borderCard),
    enabledBorder: borda(AppColors.borderCard),
    focusedBorder: borda(AppColors.mainColor, 2),
  );
}

/// Botão de visibilidade usado nos campos de senha.
class BotaoVisibilidadeSenha extends StatelessWidget {
  final bool oculta;
  final VoidCallback onPressed;

  const BotaoVisibilidadeSenha({
    super.key,
    required this.oculta,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: oculta ? 'Mostrar senha' : 'Ocultar senha',
        icon: Icon(
          oculta ? Icons.visibility_off_outlined : Icons.visibility_outlined,
          color: AppColors.textSecondary,
        ),
        onPressed: onPressed,
      );
}

/// Botão principal das telas de autenticação com estado de carregamento.
class BotaoAuth extends StatelessWidget {
  final String texto;
  final String textoCarregando;
  final IconData icone;
  final bool carregando;
  final VoidCallback onPressed;

  const BotaoAuth({
    super.key,
    required this.texto,
    required this.textoCarregando,
    required this.icone,
    required this.carregando,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.mainColor,
        foregroundColor: AppColors.textOnMain,
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        elevation: 4,
      ),
      onPressed: carregando ? null : onPressed,
      icon: carregando
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: AppColors.white,
              ),
            )
          : Icon(icone),
      label: Text(
        carregando ? textoCarregando : texto,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      ),
    );
  }
}

/// Linha "Pergunta? Ação" exibida abaixo do botão principal.
class LinkAuth extends StatelessWidget {
  final String pergunta;
  final String acao;
  final VoidCallback onTap;

  const LinkAuth({
    super.key,
    required this.pergunta,
    required this.acao,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      children: [
        Text(
          '$pergunta ',
          style: const TextStyle(fontSize: 15, color: AppColors.textSecondary),
        ),
        GestureDetector(
          onTap: onTap,
          child: Text(
            acao,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: AppColors.mainColor,
            ),
          ),
        ),
      ],
    );
  }
}

final _regexEmail = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

/// Valida o e-mail, usando [mensagemVazio] quando o campo estiver em branco.
String? validarEmail(String? valor, {required String mensagemVazio}) {
  if (valor == null || valor.trim().isEmpty) return mensagemVazio;
  if (!_regexEmail.hasMatch(valor.trim())) return 'Informe um e-mail válido';
  return null;
}
