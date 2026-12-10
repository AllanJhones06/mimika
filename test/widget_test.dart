import 'dart:convert';

// ignore: deprecated_member_use
import 'package:flutter/material.dart' show TextFormField;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mimika/game.dart';
import 'package:mimika/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final calls = <MethodCall>[];

  setUp(() {
    calls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(local, (call) async {
          calls.add(call);
          return null;
        });
  });

  Future<void> tap(WidgetTester tester, String label) async {
    final target = find.text(label).last;
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  testWidgets('menu, categorias, equipes, ajustes e retorno', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 820);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MimikaApp());
    await tester.pumpAndSettle();
    await tap(tester, 'CATEGORIAS');
    expect(find.text('25 cartas'), findsNWidgets(4));
    await tap(tester, 'SALVAR');
    await tap(tester, 'EQUIPES');
    await tap(tester, 'ADICIONAR EQUIPE');
    await tap(tester, 'SALVAR');
    expect(find.text('3'), findsOneWidget);
    await tap(tester, 'AJUSTES');
    await tap(tester, '90s');
    await tap(tester, 'SALVAR');
    expect(find.text('90s'), findsOneWidget);
    expect(calls.where((call) => call.method == 'save'), hasLength(3));
  });

  testWidgets('salva valores personalizados para o tempo e as rodadas', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 820);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MimikaApp());
    await tester.pumpAndSettle();
    await tap(tester, 'AJUSTES');

    await tester.tap(find.text('Personalizar').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, '8');

    final customRounds = find.text('Personalizar').last;
    await tester.ensureVisible(customRounds);
    await tester.tap(customRounds);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).last, '7');
    await tap(tester, 'SALVAR');

    expect(find.text('8s'), findsOneWidget);
    expect(find.text('7'), findsOneWidget);
    final saved = jsonDecode(
      calls.lastWhere((call) => call.method == 'save').arguments as String,
    );
    final settings = Settings.fromJson(saved['settings']);
    expect(settings.seconds, 8);
    expect(settings.rounds, 7);
  });

  testWidgets('joga, confirma o resultado e oculta a próxima carta', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 740);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MimikaApp());
    await tester.pumpAndSettle();
    await tap(tester, 'JOGAR');
    expect(find.text('TIME A'), findsOneWidget);
    await tap(tester, 'REVELAR CARTA');
    expect(find.text('00:59'), findsNothing);
    await tap(tester, 'INICIAR TEMPO');
    await tap(tester, 'ACERTOU!');
    expect(find.text('Acertou! +1 ponto'), findsOneWidget);
    await tap(tester, 'PRÓXIMA EQUIPE');
    expect(find.text('TIME B'), findsOneWidget);
    expect(find.text('REVELAR CARTA').last, findsOneWidget);
    final saved = jsonDecode(
      calls.lastWhere((call) => call.method == 'save').arguments as String,
    );
    expect(Match.fromJson(saved['match']).scores, [1, 0]);
  });

  testWidgets('retoma com tempo vencido, avisa uma vez e aguarda confirmação', (
    tester,
  ) async {
    final match = Match.start(const Settings(seconds: 1))
      ..reveal(0)
      ..startTimer(0, 0);
    await tester.pumpWidget(
      MimikaApp(
        saved: jsonEncode({
          'settings': match.settings.toJson(),
          'match': match.toJson(),
        }),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('00:00'), findsOneWidget);
    expect(calls.where((call) => call.method == 'alarm'), hasLength(1));
    await tester.pump(const Duration(seconds: 2));
    expect(calls.where((call) => call.method == 'alarm'), hasLength(1));
    await tap(tester, 'ERROU!');
    expect(find.text('Errou! 0 ponto'), findsOneWidget);
  });

  testWidgets(
    'mostra empate, reinicia com os ajustes e pede confirmação para abandonar',
    (tester) async {
      const settings = Settings(rounds: 3, seconds: 90);
      final match = Match.start(settings);
      for (var turn = 0; turn < 6; turn++) {
        match.reveal(turn);
        match.startTimer(turn, 0);
        match.resolve(turn, turn < 2);
        match.advance(turn);
      }
      await tester.pumpWidget(
        MimikaApp(
          saved: jsonEncode({
            'settings': settings.toJson(),
            'match': match.toJson(),
          }),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('EMPATE!'), findsOneWidget);
      expect(find.text('Time A · Time B'), findsOneWidget);

      await tap(tester, 'NOVA PARTIDA');
      expect(find.text('RODADA 1 / 3'), findsOneWidget);
      expect(find.text('01:30'), findsOneWidget);
      expect(find.text('REVELAR CARTA').last, findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Abandonar partida?'), findsOneWidget);
      await tap(tester, 'Abandonar');
      expect(find.text('JOGAR').last, findsOneWidget);
    },
  );

  testWidgets(
    'oferece adicionar categorias ou reduzir rodadas se o baralho não basta',
    (tester) async {
      const config = Settings(rounds: 100);
      await tester.pumpWidget(
        MimikaApp(saved: jsonEncode({'settings': config.toJson()})),
      );
      await tester.pumpAndSettle();
      await tap(tester, 'JOGAR');
      expect(find.text('Cartas insuficientes'), findsOneWidget);
      expect(find.text('Adicionar categorias'), findsOneWidget);
      expect(find.text('Reduzir rodadas'), findsOneWidget);
    },
  );
}
