import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:apppoc/screen/Home.dart';
import 'package:apppoc/screen/cadastro_screen.dart';
import 'package:apppoc/screen/login_screen.dart';
import 'package:apppoc/services/api_service.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('ApiService Tests', () {
    test('cadastrar envia payload correto para auth/cadastro/ e retorna mensagem de sucesso', () async {
      final mockClient = MockClient((request) async {
        expect(request.url.path, '/api/auth/cadastro/');
        expect(request.method, 'POST');
        expect(request.headers['content-type'], contains('application/json'));

        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['nome'], 'Mariana Silva');
        expect(body['email'], 'mariana@example.com');
        expect(body['senha'], 'senha-segura-123');

        return http.Response(
          jsonEncode({
            'detail': 'Cadastro enviado. Aguarde a aprovação do administrador.',
          }),
          201,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final api = ApiService(baseUrl: 'http://teste/api/', client: mockClient);
      final resultado = await api.cadastrar(
        nome: 'Mariana Silva',
        email: 'mariana@example.com',
        senha: 'senha-segura-123',
      );

      expect(
        resultado,
        'Cadastro enviado. Aguarde a aprovação do administrador.',
      );
    });

    test('cadastrar lança ApiException com mensagem do backend quando e-mail já existe', () async {
      final mockClient = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'email': ['Este e-mail já está cadastrado.'],
          }),
          400,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final api = ApiService(baseUrl: 'http://teste/api/', client: mockClient);

      expect(
        () => api.cadastrar(
          nome: 'Mariana Silva',
          email: 'mariana@example.com',
          senha: 'senha-segura-123',
        ),
        throwsA(
          isA<ApiException>().having(
            (e) => e.mensagem,
            'mensagem',
            'Este e-mail já está cadastrado.',
          ),
        ),
      );
    });

    test('login envia email/senha para auth/login/ e armazena token e dados do usuário', () async {
      final mockClient = MockClient((request) async {
        expect(request.url.path, '/api/auth/login/');
        expect(request.method, 'POST');

        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['email'], 'mariana@example.com');
        expect(body['senha'], 'senha-segura-123');

        return http.Response(
          jsonEncode({
            'token': 'tokendefinido123456',
            'usuario': {
              'id_user': 42,
              'nome': 'Mariana Silva',
              'email': 'mariana@example.com',
              'cargo': 'CLB',
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final api = ApiService(baseUrl: 'http://teste/api/', client: mockClient);
      final resposta = await api.login('mariana@example.com', 'senha-segura-123');

      expect(resposta['token'], 'tokendefinido123456');
      expect(api.token, 'tokendefinido123456');
      expect(api.usuarioLogado?['nome'], 'Mariana Silva');
      expect(api.isAutenticado, isTrue);
    });

    test('login lança ApiException quando credenciais são inválidas (401)', () async {
      final mockClient = MockClient((request) async {
        return http.Response(
          jsonEncode({'detail': 'E-mail ou senha inválidos.'}),
          401,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final api = ApiService(baseUrl: 'http://teste/api/', client: mockClient);

      expect(
        () => api.login('mariana@example.com', 'senha-errada'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.mensagem,
            'mensagem',
            'E-mail ou senha inválidos.',
          ),
        ),
      );
    });

    test('extrai erros do DRF na ordem senha[0], email[0], nome[0], erro, detail, mensagem', () async {
      final mockClient = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'mensagem': 'Msg genérica',
            'detail': 'Detalhe genérico',
            'erro': 'Erro genérico',
            'nome': ['Erro no nome'],
            'email': ['Erro no email'],
            'senha': ['A senha deve ter no mínimo 8 caracteres.'],
          }),
          400,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final api = ApiService(baseUrl: 'http://teste/api', client: mockClient);

      expect(
        () => api.cadastrar(nome: 'Ana', email: 'ana@test.com', senha: '123'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.mensagem,
            'mensagem',
            'A senha deve ter no mínimo 8 caracteres.',
          ),
        ),
      );
    });

    test('restaurarSessao valida token salvo via GET /api/auth/me/ e logout limpa sessão', () async {
      SharedPreferences.setMockInitialValues({
        'atlaslab_token': 'token-salvo-999',
        'atlaslab_usuario': jsonEncode({'nome': 'Antigo'}),
      });

      var logoutChamado = false;
      final mockClient = MockClient((request) async {
        expect(request.headers['Authorization'], 'Token token-salvo-999');
        if (request.url.path == '/api/auth/me/' && request.method == 'GET') {
          return http.Response(
            jsonEncode({
              'id_user': 7,
              'nome': 'Carlos Técnico',
              'email': 'carlos@atlaslab.local',
              'cargo': 'TEC',
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (request.url.path == '/api/auth/logout/' &&
            request.method == 'POST') {
          logoutChamado = true;
          return http.Response('', 204);
        }
        return http.Response('Not Found', 404);
      });

      final api = ApiService(baseUrl: 'http://teste/api', client: mockClient);
      final restaurado = await api.restaurarSessao();

      expect(restaurado, isTrue);
      expect(api.isAutenticado, isTrue);
      expect(api.usuarioLogado?['nome'], 'Carlos Técnico');

      await api.logout();
      expect(logoutChamado, isTrue);
      expect(api.isAutenticado, isFalse);
      expect(api.token, isNull);
    });

    test('listarAtivos percorre paginação DRF e buscarAtivoPorQrCode encontra por qr_code ou id_ativos', () async {
      final mockClient = MockClient((request) async {
        if (request.url.path == '/api/ativos/') {
          expect(request.headers['Authorization'], 'Token tk-ativos');
          final page = request.url.queryParameters['page'] ?? '1';
          if (page == '1') {
            return http.Response(
              jsonEncode({
                'count': 2,
                'next': 'http://teste/api/ativos/?page=2',
                'results': [
                  {
                    'id_ativos': 1,
                    'nome': 'Monitor Dell 24',
                    'qr_code': 'ATLASLAB-AAA111',
                    'status': true,
                    'descricao': 'Monitor Full HD',
                    'local_origem_detalhes': {'id_sala': 1, 'nome': 'Lab A'},
                    'local_atual_detalhes': {'id_sala': 2, 'nome': 'Lab B-101'},
                    'grupo_detalhes': {'id_grupo_a': 1, 'nome': 'Periféricos'},
                  },
                ],
              }),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }
          return http.Response(
            jsonEncode({
              'count': 2,
              'next': null,
              'results': [
                {
                  'id_ativos': 2,
                  'nome': 'Computador Workstation',
                  'qr_code': 'ATLASLAB-BBB222',
                  'status': false,
                  'descricao': 'PC de bancada',
                  'local_origem_detalhes': {'id_sala': 1, 'nome': 'Lab A'},
                  'local_atual_detalhes': {'id_sala': 3, 'nome': 'Lab C-202'},
                  'grupo_detalhes': {'id_grupo_a': 2, 'nome': 'Computadores'},
                },
              ],
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        return http.Response(
          jsonEncode({
            'token': 'tk-ativos',
            'usuario': {'id_user': 1, 'nome': 'Admin', 'cargo': 'ADM'},
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final api = ApiService(baseUrl: 'http://teste/api', client: mockClient);
      await api.login('admin@atlaslab.local', '12345678');

      final encontradoQr =
          await api.buscarAtivoPorQrCode('ATLASLAB-BBB222');
      expect(encontradoQr, isNotNull);
      expect(encontradoQr!.nome, 'Computador Workstation');
      expect(encontradoQr.salaAtualNome, 'Lab C-202');
      expect(encontradoQr.grupoNome, 'Computadores');
      expect(encontradoQr.modelo3dAsset, 'assets/models3d/computador.glb');

      final encontradoId = await api.buscarAtivoPorQrCode('1');
      expect(encontradoId, isNotNull);
      expect(encontradoId!.nome, 'Monitor Dell 24');
      expect(encontradoId.modelo3dAsset, 'assets/models3d/monitor.glb');

      final naoEncontrado = await api.buscarAtivoPorQrCode('INEXISTENTE');
      expect(naoEncontrado, isNull);
    });

    test('lista laboratórios, filtra ativos pela sala e envia movimentação', () async {
      final mockClient = MockClient((request) async {
        if (request.url.path == '/api/salas/') {
          expect(request.method, 'GET');
          return http.Response(
            jsonEncode([
              {
                'id_sala': 7,
                'nome': 'Lab B-111',
                'numero_ta': 111,
                'localizacao': 'B-111',
              },
            ]),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (request.url.path == '/api/ativos/') {
          expect(request.url.queryParameters['sala'], '7');
          return http.Response('[]', 200);
        }
        if (request.url.path == '/api/ativos/12/movimentar/') {
          expect(request.method, 'POST');
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body['sala_id'], 7);
          expect(body['justificativa'], 'Transferência para calibração');
          expect(body['previsao_data_hora'], '2026-09-11T00:00:00.000Z');
          return http.Response('{}', 201);
        }
        return http.Response('Not Found', 404);
      });
      final api = ApiService(
        baseUrl: 'http://teste/api',
        client: mockClient,
      );

      final salas = await api.listarSalas();
      expect(salas.single.idSala, 7);
      expect(salas.single.localizacao, 'B-111');
      expect(await api.listarAtivos(salaId: 7), isEmpty);

      await api.movimentarAtivo(
        ativoId: 12,
        salaId: 7,
        dataMovimentacao: DateTime(2026, 9, 11),
        justificativa: ' Transferência para calibração ',
      );
    });
  });

  group('CadastroScreen Widget Tests', () {
    testWidgets('valida regras de campos obrigatórios, tamanho mínimo e confirmação de senha', (tester) async {
      tester.view.physicalSize = const Size(1080, 2200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        const MaterialApp(
          home: CadastroScreen(),
        ),
      );
      await tester.pumpAndSettle();

      final botaoCadastrar = find.text('Cadastrar');
      expect(botaoCadastrar, findsOneWidget);

      // Clica em cadastrar com campos vazios
      await tester.ensureVisible(botaoCadastrar);
      await tester.tap(botaoCadastrar);
      await tester.pumpAndSettle();

      expect(find.text('Informe seu nome completo'), findsOneWidget);
      expect(find.text('Informe seu e-mail'), findsOneWidget);
      expect(find.text('Crie uma senha'), findsOneWidget);

      // Preenche dados inválidos
      final campos = find.byType(TextFormField);
      await tester.enterText(campos.at(0), 'Ab'); // < 3 chars
      await tester.enterText(campos.at(1), 'invalido'); // email sem formato
      await tester.enterText(campos.at(2), '1234'); // < 8 chars
      await tester.enterText(campos.at(3), '123456'); // diferente

      await tester.ensureVisible(botaoCadastrar);
      await tester.tap(botaoCadastrar);
      await tester.pumpAndSettle();

      expect(find.text('O nome deve ter pelo menos 3 caracteres'), findsOneWidget);
      expect(find.text('Informe um e-mail válido'), findsOneWidget);
      expect(find.text('A senha deve ter pelo menos 8 caracteres'), findsOneWidget);
      expect(find.text('As senhas não coincidem'), findsOneWidget);
    });

    testWidgets('envia cadastro para aprovação e exibe diálogo informativo', (tester) async {
      tester.view.physicalSize = const Size(1080, 2200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final mockClient = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'detail': 'Cadastro enviado. Aguarde a aprovação do administrador.',
          }),
          201,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final api = ApiService(baseUrl: 'http://teste/api/', client: mockClient);

      await tester.pumpWidget(
        MaterialApp(
          home: CadastroScreen(api: api),
        ),
      );
      await tester.pumpAndSettle();

      final campos = find.byType(TextFormField);
      await tester.enterText(campos.at(0), 'Mariana Silva');
      await tester.enterText(campos.at(1), 'mariana@example.com');
      await tester.enterText(campos.at(2), 'senha-segura-123');
      await tester.enterText(campos.at(3), 'senha-segura-123');

      final botaoCadastrar = find.text('Cadastrar');
      await tester.ensureVisible(botaoCadastrar);
      await tester.tap(botaoCadastrar);
      await tester.pumpAndSettle();

      expect(find.text('Solicitação Enviada'), findsOneWidget);
      expect(
        find.text('Cadastro enviado. Aguarde a aprovação do administrador.'),
        findsOneWidget,
      );
      expect(find.text('Entendi'), findsOneWidget);

      // Fecha o diálogo e confirma retorno
      await tester.tap(find.text('Entendi'));
      await tester.pumpAndSettle();
    });
  });

  group('LoginScreen Widget Tests', () {
    testWidgets('valida campos obrigatórios no login', (tester) async {
      tester.view.physicalSize = const Size(1080, 2200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        const MaterialApp(
          home: LoginScreen(),
        ),
      );
      await tester.pumpAndSettle();

      final botaoEntrar = find.text('Entrar');
      expect(botaoEntrar, findsOneWidget);

      await tester.ensureVisible(botaoEntrar);
      await tester.tap(botaoEntrar);
      await tester.pumpAndSettle();

      expect(find.text('Informe o e-mail'), findsOneWidget);
      expect(find.text('Informe a senha'), findsOneWidget);
    });

    testWidgets('realiza login e redireciona para TelaHome exibindo o nome do usuário', (tester) async {
      tester.view.physicalSize = const Size(1080, 2200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final mockClient = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'token': 'tokendefinido123456',
            'usuario': {
              'id_user': 10,
              'nome': 'Mariana Silva',
              'email': 'mariana@example.com',
              'cargo': 'CLB',
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final api = ApiService(baseUrl: 'http://teste/api/', client: mockClient);

      await tester.pumpWidget(
        MaterialApp(
          home: LoginScreen(api: api),
        ),
      );
      await tester.pumpAndSettle();

      final campos = find.byType(TextFormField);
      await tester.enterText(campos.at(0), 'mariana@example.com');
      await tester.enterText(campos.at(1), 'senha-segura-123');

      final botaoEntrar = find.text('Entrar');
      await tester.ensureVisible(botaoEntrar);
      await tester.tap(botaoEntrar);
      await tester.pumpAndSettle();

      // Confirma que foi para a TelaHome e exibe a saudação com o nome
      expect(find.byType(TelaHome), findsOneWidget);
      expect(find.text('Bem-vindo, Mariana Silva!'), findsOneWidget);
    });
  });
}
