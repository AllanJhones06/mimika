import 'dart:convert';

// ignore: deprecated_member_use
import 'package:flutter/material.dart'
    show AssetImage, Image, Scaffold, TextFormField;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mimika/game.dart';
import 'package:mimika/catalog.dart';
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

  Iterable<Object?> getAudio() => calls
      .where((call) => call.method == 'playSound')
      .map((call) => call.arguments);

  Future<void> tap(WidgetTester tester, String label) async {
    final target = find.text(label).last;
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'cartas Games exibem a arte correspondente ao revelar',
    (tester) async {
      final match = Match.start(const Settings(categories: {Category.games}));
      final card = cardsById[match.deck.first]!;
      final illustration = find.byWidgetPredicate(
        (widget) => widget is Image &&
            widget.image is AssetImage &&
            (widget.image as AssetImage).assetName == card.image,
      );
      await tester.pumpWidget(MimikaApp(saved: jsonEncode({
        'settings': match.settings.toJson(),
        'match': match.toJson(),
      })));
      await tester.pumpAndSettle();
      expect(illustration, findsNothing);
      await tap(tester, 'REVELAR CARTA');
      expect(find.text(card.word.toUpperCase()), findsOneWidget);
      expect(illustration, findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('menu, categorias, equipes, ajustes e retorno', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 820);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MimikaApp());
    await tester.pumpAndSettle();
    await tap(tester, 'CATEGORIAS');
    expect(find.text('25 cartas'), findsNWidgets(3));
    expect(find.text('125 cartas'), findsOneWidget);
    expect(find.text('50 cartas'), findsOneWidget);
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

  testWidgets('atalhos abrem equipes e ajustes e alternam as imagens', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 820);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MimikaApp());
    await tester.pumpAndSettle();
    await tap(tester, 'Equipes');
    expect(find.text('ADICIONAR EQUIPE'), findsWidgets);
    await tap(tester, 'SALVAR');
    await tap(tester, 'Rodadas');
    await tap(tester, '10');
    await tap(tester, 'SALVAR');
    await tap(tester, 'Tempo');
    await tap(tester, '30s');
    await tap(tester, 'SALVAR');
    await tap(tester, 'Ativado');
    expect(find.text('Desligado'), findsOneWidget);
    final saved = jsonDecode(
      calls.lastWhere((call) => call.method == 'save').arguments as String,
    );
    final settings = Settings.fromJson(saved['settings']);
    expect(settings.rounds, 10);
    expect(settings.seconds, 30);
    expect(settings.images, isFalse);
  });

  testWidgets('apita ao iniciar e emite um bip por segundo nos cinco finais', (
    tester,
  ) async {
    var stamp = 1000;
    const config = Settings(seconds: 7, buttonSound: false);
    await tester.pumpWidget(
      MimikaApp(
        clock: () => stamp,
        saved: jsonEncode({'settings': config.toJson()}),
      ),
    );
    await tester.pumpAndSettle();
    await tap(tester, 'JOGAR');
    await tap(tester, 'REVELAR CARTA');
    expect(getAudio(), isEmpty);
    await tap(tester, 'INICIAR TEMPO');
    expect(getAudio(), ['whistle']);
    for (var elapsed = 1; elapsed <= 7; elapsed++) {
      stamp = (elapsed + 1) * 1000;
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        getAudio().where((cue) => cue == 'countdown').length,
        (elapsed - 1).clamp(0, 5),
      );
    }
    expect(getAudio(), ['whistle', ...List.filled(5, 'countdown'), 'alarm']);
    expect(find.text('00:00'), findsOneWidget);
    await tap(tester, 'ACERTOU!');
    expect(getAudio().length, 7);
  });

  testWidgets(
    'som dos botões independe do cronômetro e o placar pode ser oculto',
    (tester) async {
      var stamp = 1000;
      const config = Settings(seconds: 6, sound: false, inlineScores: false);
      await tester.pumpWidget(
        MimikaApp(
          clock: () => stamp,
          saved: jsonEncode({'settings': config.toJson()}),
        ),
      );
      await tester.pumpAndSettle();
      await tap(tester, 'JOGAR');
      expect(find.text('PLACAR'), findsNothing);
      await tap(tester, 'REVELAR CARTA');
      await tap(tester, 'INICIAR TEMPO');
      stamp += 6000;
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();
      expect(getAudio(), ['tap', 'tap', 'tap']);
      expect(find.text('00:00'), findsOneWidget);
    },
  );

  testWidgets('salva individualmente os dois controles de som e o placar', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 940);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MimikaApp());
    await tester.pumpAndSettle();
    await tap(tester, 'AJUSTES');
    await tap(tester, 'Som dos botões');
    await tap(tester, 'Placar durante a partida');
    await tap(tester, 'SALVAR');
    var data = jsonDecode(
      calls.lastWhere((call) => call.method == 'save').arguments as String,
    );
    var settings = Settings.fromJson(data['settings']);
    expect(settings.sound, isTrue);
    expect(settings.buttonSound, isFalse);
    expect(settings.inlineScores, isFalse);
    await tap(tester, 'AJUSTES');
    await tap(tester, 'Som do cronômetro');
    await tap(tester, 'Som dos botões');
    await tap(tester, 'SALVAR');
    data = jsonDecode(
      calls.lastWhere((call) => call.method == 'save').arguments as String,
    );
    settings = Settings.fromJson(data['settings']);
    expect(settings.sound, isFalse);
    expect(settings.buttonSound, isTrue);
    expect(settings.inlineScores, isFalse);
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
    expect(find.text('PLACAR'), findsOneWidget);
    final background = tester
        .widget<Scaffold>(find.byType(Scaffold))
        .backgroundColor;
    await tap(tester, 'REVELAR CARTA');
    expect(find.text('00:59'), findsNothing);
    await tap(tester, 'INICIAR TEMPO');
    await tap(tester, 'ACERTOU!');
    expect(find.text('Acertou! +1 ponto'), findsOneWidget);
    await tap(tester, 'PRÓXIMA EQUIPE');
    expect(find.text('TIME B'), findsOneWidget);
    expect(
      tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor,
      isNot(background),
    );
    expect(find.text('PLACAR'), findsOneWidget);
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
    expect(getAudio().where((cue) => cue == 'alarm'), hasLength(1));
    await tester.pump(const Duration(seconds: 2));
    expect(getAudio().where((cue) => cue == 'alarm'), hasLength(1));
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
      const config = Settings(rounds: 126);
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
