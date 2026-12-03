import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:apppoc/models/patrimonio_model.dart';
import 'package:apppoc/screen/Home.dart';
import 'package:apppoc/screen/OrdersScreen.dart';
import 'package:apppoc/screen/Scanner.dart';
import 'package:apppoc/services/api_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('PatrimonioModel parses dados.json correctly', () {
    const rawJson = '''{
      "patrimonio": "1236654",
      "nome": "Monitor Dell 24",
      "origem": "B-101",
      "localAtual": "B-111",
      "responsavel": "Thainara",
      "status": "Ativo",
      "manutencao": "10/09/2026"
    }''';

    final model = PatrimonioModel.tryParse(rawJson);
    expect(model, isNotNull);
    expect(model!.patrimonio, '1236654');
    expect(model.nome, 'Monitor Dell 24');
    expect(model.origem, 'B-101');
    expect(model.localAtual, 'B-111');
    expect(model.responsavel, 'Thainara');
    expect(model.status, 'Ativo');
    expect(model.manutencao, '10/09/2026');
  });

  group('ScannerScreen Tests', () {
    testWidgets('ScannerScreen exibe estado vazio e atalhos de teste', (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: ScannerScreen()));

      expect(find.text('Leitor de Patrimônio'), findsOneWidget);
      expect(find.text('Nenhum QR Code lido ainda'), findsOneWidget);
      expect(find.text('Abrir Câmera'), findsOneWidget);
      expect(find.text('Monitor Dell 24'), findsOneWidget);
    });

    testWidgets('ScannerScreen possui botão de voltar com ícone', (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: ScannerScreen()));

      final backButton = find.byTooltip('Voltar');
      expect(backButton, findsOneWidget);
      expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);
    });

    testWidgets('ScannerScreen carrega dados ao clicar no exemplo', (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: ScannerScreen()));

      // Toca no chip do exemplo "Monitor Dell 24"
      await tester.tap(find.text('Monitor Dell 24'));
      await tester.pumpAndSettle();

      // Verifica se os campos formatados aparecem
      expect(find.text('Patrimônio'), findsOneWidget);
      expect(find.text('1236654'), findsOneWidget);
      expect(find.text('Origem'), findsOneWidget);
      expect(find.text('B-101'), findsOneWidget);
      expect(find.text('Local Atual'), findsOneWidget);
      expect(find.text('B-111'), findsOneWidget);
      expect(find.text('Responsável'), findsOneWidget);
      expect(find.text('Thainara'), findsOneWidget);
      expect(find.text('Última Manutenção'), findsOneWidget);
      expect(find.text('10/09/2026'), findsOneWidget);
    });

    testWidgets('ScannerScreen filtra patrimônios pelo número digitado no campo de pesquisa', (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: ScannerScreen()));

      expect(find.text('Monitor Dell 24'), findsOneWidget);
      expect(find.text('Workstation Corporativo Dell'), findsOneWidget);

      final campoPesquisa = find.byType(TextField);
      expect(campoPesquisa, findsOneWidget);
      await tester.enterText(campoPesquisa, '1236654');
      await tester.pumpAndSettle();

      expect(find.text('Monitor Dell 24'), findsOneWidget);
      expect(find.text('Workstation Corporativo Dell'), findsNothing);

      await tester.enterText(campoPesquisa, '9999999');
      await tester.pumpAndSettle();

      expect(find.text('Monitor Dell 24'), findsNothing);
      expect(find.text('Workstation Corporativo Dell'), findsNothing);
      expect(find.text('Nenhum patrimônio encontrado com "9999999"'), findsOneWidget);
    });
  });

  group('TelaHome Tests', () {
    http.Response jsonResponse(Object corpo, [int status = 200]) => http.Response(
          jsonEncode(corpo),
          status,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );

    final ordemJson = {
      'id_ordem': 1,
      'titulo': 'Mecânica',
      'descricao': 'Manutenção preventiva da centrífuga CT-02',
      'data_hora': DateTime.now().toUtc().toIso8601String(),
      'data_termino': null,
      'status': 'ABERTA',
      'responsavel_detalhes': {'id_user': 3, 'nome': 'Eduardo'},
      'usuarios_detalhes': [
        {'id_user': 3, 'nome': 'Eduardo'},
      ],
      'salas_detalhes': [
        {'id_sala': 7, 'nome': 'B-101'},
      ],
    };

    final movimentacaoJson = {
      'id_mov': 9,
      'data_hora': DateTime.now().toUtc().toIso8601String(),
      'usuario_detalhes': {'id_user': 2, 'nome': 'Guilherme'},
      'ativo_detalhes': {'id_ativos': 5, 'nome': 'Monitor Dell 24'},
    };

    MockClient clientePadrao({void Function(http.Request)? aoCriar}) =>
        MockClient((request) async {
          switch (request.url.path) {
            case '/api/auth/login/':
              return jsonResponse({
                'token': 'tk',
                'usuario': {'id_user': 3, 'nome': 'Thainara Souza', 'cargo': 'TEC'},
              });
            case '/api/ordens-servico/':
              if (request.method == 'POST') {
                aoCriar?.call(request);
                return jsonResponse({...ordemJson, 'id_ordem': 15}, 201);
              }
              return jsonResponse([ordemJson]);
            case '/api/movimentacoes/':
              return jsonResponse({'results': [movimentacaoJson], 'next': null});
            case '/api/grupos/':
              return jsonResponse([
                {'id_grupo_a': 1, 'setor': 'Mecânica'},
              ]);
            case '/api/salas/':
              return jsonResponse([
                {'id_sala': 7, 'nome': 'B-101', 'numero_ta': 101, 'localizacao': 'B-101'},
              ]);
          }
          return jsonResponse({'detail': 'não encontrado'}, 404);
        });

    Future<ApiService> apiLogada(MockClient client) async {
      SharedPreferences.setMockInitialValues({});
      final api = ApiService(baseUrl: 'http://teste/api', client: client);
      await api.login('t@t.com', 'senha-segura');
      return api;
    }

    testWidgets('TelaHome exibe saudação e atalhos principais', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: TelaHome(nomeUsuario: 'Thainara Souza')),
      );

      expect(find.text('Thainara'), findsOneWidget);
      expect(find.text('Minhas ordens'), findsOneWidget);
      expect(find.text('Laboratórios'), findsOneWidget);
      expect(find.text('Escanear'), findsWidgets);
      expect(find.text('Reporte'), findsOneWidget);
      expect(find.text('Últimas Atividades'), findsOneWidget);
    });

    testWidgets('TelaHome carrega atividades da API e permite pesquisar', (tester) async {
      final api = await tester.runAsync(() => apiLogada(clientePadrao()));

      await tester.pumpWidget(MaterialApp(home: TelaHome(api: api)));
      await tester.pumpAndSettle();

      expect(find.text('Eduardo criou a OS 00001'), findsOneWidget);
      expect(find.text('Guilherme movimentou Monitor Dell 24'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'Monitor');
      await tester.pumpAndSettle();
      expect(find.text('Eduardo criou a OS 00001'), findsNothing);
      expect(find.text('Guilherme movimentou Monitor Dell 24'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'inexistente_xyz');
      await tester.pumpAndSettle();
      expect(
        find.text('Nenhuma atividade encontrada com "inexistente_xyz"'),
        findsOneWidget,
      );
    });

    testWidgets('botão Laboratórios navega para a tela conectada à API', (tester) async {
      final api = ApiService(
        baseUrl: 'http://teste/api',
        client: MockClient((request) async {
          expect(request.url.path, '/api/salas/');
          return jsonResponse([
            {'id_sala': 7, 'nome': 'Lab B-111', 'numero_ta': 111, 'localizacao': 'B-111'},
          ]);
        }),
      );
      await tester.pumpWidget(MaterialApp(home: TelaHome(api: api)));

      await tester.tap(find.text('Laboratórios'));
      await tester.pumpAndSettle();

      expect(find.text('Pesquisar laboratório'), findsOneWidget);
      expect(find.text('Lab B-111'), findsOneWidget);
    });

    testWidgets('OrdersScreen lista ordens e exibe detalhes', (tester) async {
      final api = await tester.runAsync(() => apiLogada(clientePadrao()));

      await tester.pumpWidget(MaterialApp(home: OrdersScreen(api: api!)));
      await tester.pumpAndSettle();

      expect(find.text('Ordens de Serviço'), findsOneWidget);
      expect(find.text('00001'), findsOneWidget);
      expect(find.text('Mecânica'), findsOneWidget);
      expect(find.text('Aberto'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.visibility_outlined));
      await tester.pumpAndSettle();

      expect(find.text('Detalhes da OS'), findsOneWidget);
      expect(find.text('B-101'), findsOneWidget);
      expect(find.text('Executar'), findsOneWidget);
    });

    testWidgets('OrderFormScreen cria OS enviando os campos ao backend', (tester) async {
      Map<String, dynamic>? enviado;
      final api = await tester.runAsync(
        () => apiLogada(
          clientePadrao(aoCriar: (request) => enviado = jsonDecode(request.body)),
        ),
      );

      await tester.pumpWidget(MaterialApp(home: OrderFormScreen(api: api!)));
      await tester.pumpAndSettle();

      expect(find.text('Criar Ordem de Serviço'), findsOneWidget);

      await tester.tap(
        find.byWidgetPredicate((w) => w is DropdownButtonFormField<String>),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mecânica').last);
      await tester.pumpAndSettle();

      await tester.tap(
        find.byWidgetPredicate((w) => w is DropdownButtonFormField<int>),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('B-101').last);
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField), 'Limpeza do rotor');
      await tester.scrollUntilVisible(
        find.text('Criar'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Criar'));
      await tester.pumpAndSettle();

      expect(enviado, isNotNull);
      expect(enviado!['titulo'], 'Mecânica');
      expect(enviado!['descricao'], 'Limpeza do rotor');
      expect(enviado!['sala_ids'], [7]);
      expect(enviado!['status'], 'ABERTA');
      expect(enviado!['responsavel'], 3);
    });
  });

  group('AtivoSerializer & 3D Model Tests', () {
    test('mapeia campos do AtivoSerializer e resolve modelos 3D com normalização de acentos', () {
      final computador = PatrimonioModel.fromJson({
        'id_ativos': 15,
        'nome': 'Micro-Desktop Ágil Lab',
        'qr_code': 'ATLASLAB-PC15',
        'status': true,
        'descricao': 'Desktop de análise',
        'local_origem_detalhes': {'id_sala': 1, 'nome': 'Depósito'},
        'local_atual_detalhes': {'id_sala': 4, 'nome': 'Lab Informática 02'},
        'grupo_detalhes': {'id_grupo_a': 2, 'nome': 'Estações de Trabalho'},
      });

      expect(computador.idAtivos, 15);
      expect(computador.qrCode, 'ATLASLAB-PC15');
      expect(computador.status, 'Ativo');
      expect(computador.isAtivo, isTrue);
      expect(computador.salaOrigemNome, 'Depósito');
      expect(computador.salaAtualNome, 'Lab Informática 02');
      expect(computador.grupoNome, 'Estações de Trabalho');
      expect(computador.modelo3dAsset, 'assets/models3d/desktop.glb');

      final monitor = PatrimonioModel.fromJson({
        'id_ativos': 16,
        'nome': 'MONITÓR 27 Polegadas',
        'qr_code': 'ATLASLAB-MON16',
        'status': false,
        'local_atual_detalhes': {'id_sala': 4, 'nome': 'Lab Informática 02'},
        'grupo_detalhes': {'id_grupo_a': 3, 'nome': 'Periféricos'},
      });
      expect(monitor.status, 'Inativo');
      expect(monitor.isAtivo, isFalse);
      expect(monitor.modelo3dAsset, 'assets/models3d/monitor.glb');

      final outro = PatrimonioModel.fromJson({
        'id_ativos': 17,
        'nome': 'Estufa de Secagem',
        'qr_code': 'ATLASLAB-EST17',
        'status': true,
      });
      expect(outro.modelo3dAsset, isNull);
    });

    testWidgets('QRScannerPage exibe modelo 3D, controles e card de verificação para Desktop', (tester) async {
      final computador = PatrimonioModel.fromJson({
        'id_ativos': 15,
        'nome': 'Desktop Dell OptiPlex',
        'qr_code': 'ATLASLAB-PC15',
        'status': true,
        'local_atual_detalhes': {'id_sala': 4, 'nome': 'Lab B-101'},
        'grupo_detalhes': {'id_grupo_a': 2, 'nome': 'Computadores'},
      });

      await tester.pumpWidget(
        MaterialApp(
          home: QRScannerPage(
            ativoInicial: computador,
            modelViewerBuilder: (_, path, escala, autoRotate) =>
                Text('3D:$path:${escala.toStringAsFixed(2)}:$autoRotate'),
          ),
        ),
      );
      await tester.pump();

      expect(
        find.text('3D:assets/models3d/desktop.glb:1.00:true'),
        findsOneWidget,
      );
      expect(find.text('Desktop Dell OptiPlex'), findsOneWidget);
      expect(find.text('QR: ATLASLAB-PC15'), findsOneWidget);
      expect(find.text('Lab B-101'), findsOneWidget);
      expect(find.text('Computadores'), findsOneWidget);
      expect(find.text('Ler outro QR Code'), findsOneWidget);
      expect(find.byType(Slider), findsOneWidget);

      await tester.tap(find.byTooltip('Aumentar modelo 3D'));
      await tester.pump();
      expect(
        find.text('3D:assets/models3d/desktop.glb:1.15:true'),
        findsOneWidget,
      );
    });
  });
}
