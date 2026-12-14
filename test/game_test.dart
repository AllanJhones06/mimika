import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mimika/catalog.dart';
import 'package:mimika/game.dart';

void main() {
  test('ajustes e partidas salvos na V1 mantêm preferências e ganham os novos padrões', () {
    final original = Match.start(const Settings(sound: false, images: false));
    final data = original.toJson();
    final previousSettings = data['settings'] as Map<String, dynamic>;
    previousSettings.remove('buttonSound');
    previousSettings.remove('inlineScores');
    previousSettings.remove('preparation');
    previousSettings.remove('excludedCards');
    final restored = Match.fromJson(data);
    expect(restored.settings.sound, isFalse);
    expect(restored.settings.buttonSound, isTrue);
    expect(restored.settings.inlineScores, isTrue);
    expect(restored.settings.images, isFalse);
    expect(restored.settings.preparation, 5);
    expect(restored.settings.excludedCards, isEmpty);
    expect(restored.deck, original.deck);
  });

  test('catálogo com 450 IDs, palavras e PNGs distintos', () {
    expect(catalog.length, 450);
    expect(catalog.map((card) => card.id).toSet(), hasLength(450));
    expect(
      catalog.map((card) => card.word.toLowerCase()).toSet(),
      hasLength(450),
    );
    expect(Category.values.map((category) => category.cards.length), [
      138,
      50,
      25,
      50,
      100,
      37,
      25,
      25,
    ]);
    expect(
      catalog.singleWhere((card) => card.word == 'Jogar beisebol').category,
      Category.actions,
    );
    final contents = <String>{};
    for (final card in catalog) {
      final bytes = File(card.image).readAsBytesSync();
      expect(
        bytes.take(8),
        orderedEquals([137, 80, 78, 71, 13, 10, 26, 10]),
        reason: card.id,
      );
      contents.add(base64Encode(bytes));
    }
    expect(contents, hasLength(450));
  });

  test(
    'valida a capacidade, incluindo limite exato e mais de quatro equipes',
    () {
      const base = Settings();
      final four = [for (var i = 0; i < 4; i++) Team('Time $i', i)];
      final five = [...four, const Team('Quinta', 4)];
      expect(
        Match.start(base.copyWith(teams: five, rounds: 90)).deck.toSet(),
        hasLength(450),
      );
      final insufficient = base.copyWith(
        teams: four,
        rounds: 13,
        categories: {Category.animals},
      );
      expect(insufficient.pool, hasLength(50));
      expect(insufficient.needed, 52);
      expect(() => Match.start(insufficient), throwsStateError);
      expect(base.copyWith(teams: [const Team('Uma', 0)]).canStart, isFalse);
      expect(base.copyWith(categories: {}).canStart, isFalse);
    },
  );

  test('duas equipes, uma carta por turno, toques duplicados e empate', () {
    final match = Match.start(const Settings(rounds: 3), random: Random(4));
    final words = <String>{};
    for (var turn = 0; turn < 6; turn++) {
      expect(match.round, turn ~/ 2 + 1);
      expect(match.teamIndex, turn % 2);
      expect(match.visibleCard, isNull);
      expect(match.resolve(turn, true), isFalse);
      expect(match.reveal(turn, 0), isTrue);
      expect(match.reveal(turn, 0), isFalse);
      expect(words.add(match.visibleCard!.id), isTrue);
      expect(match.updatePreparation(5000), isTrue);
      expect(match.updatePreparation(9000), isFalse);
      expect(match.resolve(turn, turn < 2), isTrue);
      expect(match.resolve(turn, true), isFalse);
      expect(match.visibleCard, isNull);
      expect(match.advance(turn), isTrue);
      expect(match.advance(turn), isFalse);
      expect(match.reveal(turn, 0), isFalse);
    }
    expect(match.phase, Phase.finished);
    expect(match.scores, [1, 1]);
    expect(match.winners, [0, 1]);
  });

  test(
    'quatro equipes jogam uma vez por rodada e podem errar após expirar',
    () {
      final match = Match.start(
        Settings(
          rounds: 3,
          seconds: 30,
          teams: [for (var i = 0; i < 4; i++) Team('Time $i', i)],
        ),
      );
      for (var turn = 0; turn < 12; turn++) {
        expect(match.teamIndex, turn % 4);
        expect(match.round, turn ~/ 4 + 1);
        expect(match.reveal(turn, 0), isTrue);
        expect(match.updatePreparation(5000), isTrue);
        expect(match.remaining(34999), 1);
        expect(match.expire(34999), isFalse);
        expect(match.expire(35000), isTrue);
        expect(match.expire(42000), isFalse);
        expect(match.remaining(99000), 0);
        expect(match.turn, turn);
        expect(match.resolve(turn, turn % 4 == 2), isTrue);
        match.advance(turn);
      }
      expect(match.scores, [0, 0, 3, 0]);
      expect(match.ranking, [2, 0, 1, 3]);
      expect(match.winners, [2]);
    },
  );

  test('restaura ajustes, prazo, pontuação, resultado pendente e carta seguinte escondida', () {
    const config = Settings(
      seconds: 37,
      sound: false,
      vibration: false,
      images: false,
      teams: [Team('Capivaras', 6), Team('Tatus', 4)],
      categories: {Category.animals},
    );
    final original = Match.start(config)..reveal(0, 2000);
    Match reload(Match match) =>
        Match.fromJson(jsonDecode(jsonEncode(match.toJson())));
    final preparing = reload(original);
    expect(preparing.remaining(2500), 5);
    expect(preparing.updatePreparation(6999), isFalse);
    expect(preparing.updatePreparation(8000), isTrue);
    final running = reload(preparing);
    expect(running.settings.toJson(), config.toJson());
    expect(running.deck, original.deck);
    expect(running.visibleCard!.id, original.visibleCard!.id);
    expect(running.remaining(8000), 36);
    expect(running.remaining(60000), 0);
    expect(running.expire(60000), isTrue);
    expect(running.resolve(0, true), isTrue);
    final resolved = reload(running);
    expect(resolved.phase, Phase.resolved);
    expect(resolved.scores, [1, 0]);
    expect(resolved.lastCorrect, isTrue);
    expect(resolved.resolve(0, true), isFalse);
    expect(resolved.advance(0), isTrue);
    expect(reload(resolved).visibleCard, isNull);
  });
}
