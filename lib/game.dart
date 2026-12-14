import 'dart:math';

import 'catalog.dart';

enum Phase { hidden, revealed, running, expired, resolved, finished }

class Team {
  const Team(this.name, this.color);
  final String name;
  final int color;

  Team.fromJson(Map<String, dynamic> json)
    : name = json['name'] as String,
      color = json['color'] as int;

  Map<String, dynamic> toJson() => {'name': name, 'color': color};
}

class Settings {
  const Settings({
    this.teams = const [Team('Time A', 0), Team('Time B', 1)],
    this.categories = const {
      Category.cinema,
      Category.animals,
      Category.jobs,
      Category.actions,
      Category.games,
      Category.series,
      Category.tv,
      Category.legends,
    },
    this.excludedCards = const {},
    this.preparation = 5,
    this.rounds = 5,
    this.seconds = 60,
    this.sound = true,
    this.buttonSound = true,
    this.inlineScores = true,
    this.vibration = true,
    this.images = true,
  });

  final List<Team> teams;
  final Set<Category> categories;
  final Set<String> excludedCards;
  final int rounds, seconds, preparation;
  final bool sound, buttonSound, inlineScores, vibration, images;

  int get needed => teams.length * rounds;
  List<GameCard> get pool => catalog.where(includes).toList();

  bool includes(GameCard card) =>
      categories.contains(card.category) && !excludedCards.contains(card.id);
  bool get canStart =>
      teams.length >= 2 && rounds > 0 && seconds > 0 && pool.length >= needed;

  Settings copyWith({
    List<Team>? teams,
    Set<Category>? categories,
    Set<String>? excludedCards,
    int? preparation,
    int? rounds,
    int? seconds,
    bool? sound,
    bool? buttonSound,
    bool? inlineScores,
    bool? vibration,
    bool? images,
  }) => Settings(
    teams: teams ?? this.teams,
    categories: categories ?? this.categories,
    excludedCards: excludedCards ?? this.excludedCards,
    preparation: preparation ?? this.preparation,
    rounds: rounds ?? this.rounds,
    seconds: seconds ?? this.seconds,
    sound: sound ?? this.sound,
    buttonSound: buttonSound ?? this.buttonSound,
    inlineScores: inlineScores ?? this.inlineScores,
    vibration: vibration ?? this.vibration,
    images: images ?? this.images,
  );

  static Set<Category> _restoreCategories(Map<String, dynamic> json) {
    final selected = (json['categories'] as List)
        .map((name) => Category.values.byName(name))
        .toSet();
    // New defaults for players who previously used the full catalog.
    if (!json.containsKey('excludedCards') &&
        selected.contains(Category.cinema)) {
      selected.add(Category.series);
      if (selected.containsAll({
        Category.animals,
        Category.jobs,
        Category.actions,
        Category.games,
      })) {
        selected.addAll({Category.tv, Category.legends});
      }
    }
    return selected;
  }

  Settings.fromJson(Map<String, dynamic> json)
    : teams = (json['teams'] as List)
          .map((item) => Team.fromJson(item))
          .toList(),
      categories = _restoreCategories(json),
      excludedCards = Set<String>.from(json['excludedCards'] as List? ?? []),
      preparation = (json['preparation'] as int? ?? 5).clamp(0, 30),
      rounds = json['rounds'] as int,
      seconds = json['seconds'] as int,
      sound = json['sound'] as bool,
      buttonSound = json['buttonSound'] as bool? ?? true,
      inlineScores = json['inlineScores'] as bool? ?? true,
      vibration = json['vibration'] as bool,
      images = json['images'] as bool;

  Map<String, dynamic> toJson() => {
    'teams': teams.map((team) => team.toJson()).toList(),
    'categories': categories.map((category) => category.name).toList(),
    'excludedCards': excludedCards.toList(),
    'preparation': preparation,
    'rounds': rounds,
    'seconds': seconds,
    'sound': sound,
    'buttonSound': buttonSound,
    'inlineScores': inlineScores,
    'vibration': vibration,
    'images': images,
  };
}

class Match {
  Match.start(this.settings, {Random? random})
    : deck = _draw(settings, random),
      _scores = List.filled(settings.teams.length, 0);

  final Settings settings;
  final List<String> deck;
  final List<int> _scores;
  int _turn = 0;
  Phase _phase = Phase.hidden;
  int? _startAt;
  int? _deadline;
  bool? _lastCorrect;

  Phase get phase => _phase;
  int get turn => _turn;
  List<int> get scores => List.unmodifiable(_scores);
  bool? get lastCorrect => _lastCorrect;
  int get teamIndex => _turn % settings.teams.length;
  int get round => _turn ~/ settings.teams.length + 1;
  GameCard? get visibleCard =>
      {Phase.revealed, Phase.running, Phase.expired}.contains(_phase)
      ? cardsById[deck[_turn]]
      : null;
  bool get lastTurn => _turn + 1 == deck.length;
  bool get canResolve => {Phase.running, Phase.expired}.contains(_phase);
  List<int> get ranking =>
      List.generate(_scores.length, (i) => i)..sort((left, right) {
        final order = _scores[right].compareTo(_scores[left]);
        return order == 0 ? left.compareTo(right) : order;
      });
  List<int> get winners {
    final order = ranking;
    return order
        .where((index) => _scores[index] == _scores[order.first])
        .toList();
  }

  static List<String> _draw(Settings settings, Random? random) {
    if (!settings.canStart) {
      throw StateError('Não há cartas suficientes para a partida.');
    }
    final pool = settings.pool..shuffle(random);
    return List.unmodifiable(pool.take(settings.needed).map((card) => card.id));
  }

  bool reveal(int turn, int now) {
    if (turn != _turn || _phase != Phase.hidden) return false;
    _phase = Phase.revealed;
    _startAt = now + settings.preparation * 1000;
    return true;
  }

  bool updatePreparation(int now) {
    if (_phase != Phase.revealed) return false;
    // Previously saved revealed cards had no scheduled start.
    final start = _startAt ??= now + settings.preparation * 1000;
    if (now >= start) {
      _deadline = start + settings.seconds * 1000;
      _phase = Phase.running;
      return true;
    }
    return false;
  }

  int remaining(int now) {
    if (_phase == Phase.expired) return 0;
    if (_phase == Phase.revealed) {
      final start = _startAt;
      if (start == null) return settings.preparation;
      return ((start - now + 999) ~/ 1000).clamp(0, settings.preparation);
    }
    if (_deadline == null) return settings.seconds;
    return ((_deadline! - now + 999) ~/ 1000).clamp(0, settings.seconds);
  }

  bool expire(int now) {
    if (_phase != Phase.running || now < _deadline!) return false;
    _phase = Phase.expired;
    return true;
  }

  bool resolve(int turn, bool correct) {
    if (turn != _turn || !canResolve) return false;
    if (correct) _scores[teamIndex]++;
    _lastCorrect = correct;
    _phase = Phase.resolved;
    return true;
  }

  bool advance(int turn) {
    if (turn != _turn || _phase != Phase.resolved) return false;
    _phase = lastTurn ? Phase.finished : Phase.hidden;
    if (_phase == Phase.hidden) _turn++;
    _startAt = null;
    _deadline = null;
    _lastCorrect = null;
    return true;
  }

  Match.fromJson(Map<String, dynamic> json)
    : settings = Settings.fromJson(json['settings']),
      deck = List.unmodifiable(List<String>.from(json['deck'])),
      _scores = List<int>.from(json['scores']),
      _turn = json['turn'] as int,
      _phase = Phase.values.byName(json['phase']),
      _startAt = json['startAt'] as int?,
      _deadline = json['deadline'] as int?,
      _lastCorrect = json['correct'] as bool? {
    if (!settings.canStart ||
        deck.length != settings.needed ||
        deck.toSet().length != deck.length ||
        !deck.every(cardsById.containsKey) ||
        _scores.length != settings.teams.length ||
        _turn < 0 ||
        _turn >= deck.length ||
        (_phase == Phase.running && _deadline == null)) {
      throw const FormatException('Partida inválida');
    }
  }

  Map<String, dynamic> toJson() => {
    'settings': settings.toJson(),
    'deck': deck,
    'scores': _scores,
    'turn': _turn,
    'phase': _phase.name,
    'startAt': _startAt,
    'deadline': _deadline,
    'correct': _lastCorrect,
  };
}
