import 'dart:async';
import 'dart:convert';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'audio.dart';
import 'game.dart';
import 'setup.dart';
import 'skin.dart';

export 'audio.dart' show local;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: cream,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );
  String? saved;
  try {
    saved = await local.invokeMethod<String>('load');
  } on PlatformException catch (error) {
    debugPrint('MIMIKA: ${error.message}');
  }
  runApp(MimikaApp(saved: saved));
}

class MimikaApp extends StatelessWidget {
  const MimikaApp({super.key, this.saved, this.clock});
  final String? saved;
  final int Function()? clock;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'MIMIKA',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xff692d74),
        surface: cream,
      ),
      fontFamily: 'Nunito',
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(),
      ),
    ),
    home: _GameHome(saved: saved, clock: clock),
  );
}

class _GameHome extends StatefulWidget {
  const _GameHome({this.saved, this.clock});
  final String? saved;
  final int Function()? clock;
  @override
  State<_GameHome> createState() => _GameHomeState();
}

class _GameHomeState extends State<_GameHome> with WidgetsBindingObserver {
  Settings settings = const Settings();
  Match? match;
  Timer? timer;
  bool foreground = true;
  bool awake = false;
  bool dialogOpen = false;
  int left = 0;
  int get now => widget.clock?.call() ?? DateTime.now().millisecondsSinceEpoch;

  @override
  void initState() {
    super.initState();
    final saved = widget.saved;
    if (saved != null) {
      try {
        final decoded = jsonDecode(saved) as Map<String, dynamic>;
        settings = Settings.fromJson(decoded['settings']);
        if (decoded['match'] != null) match = Match.fromJson(decoded['match']);
      } on Object catch (error) {
        debugPrint('MIMIKA: não foi possível restaurar a sessão ($error).');
      }
    }
    WidgetsBinding.instance.addObserver(this);
    left = match?.remaining(now) ?? 0;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) syncTimer();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    foreground = state == AppLifecycleState.resumed;
    syncTimer();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    timer?.cancel();
    super.dispose();
  }

  Future<void> platform(String method, [Object? value]) async {
    try {
      await local.invokeMethod<void>(method, value);
    } on PlatformException catch (error) {
      debugPrint('MIMIKA ($method): ${error.message}');
      if (method == 'save' && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('O aparelho não conseguiu salvar a partida.'),
          ),
        );
      }
    }
  }

  void save() => unawaited(
    platform(
      'save',
      jsonEncode({'settings': settings.toJson(), 'match': match?.toJson()}),
    ),
  );

  void syncTimer() {
    timer?.cancel();
    timer = null;
    final current = match;
    final keepAwake =
        foreground && current != null && current.phase != Phase.finished;
    if (keepAwake != awake) {
      awake = keepAwake;
      unawaited(platform('keepAwake', awake));
    }
    if (!foreground || current == null) return;
    if (current.phase != Phase.revealed && current.phase != Phase.running) {
      return;
    }
    tick(playCountdown: false);
    if (current.phase == Phase.revealed || current.phase == Phase.running) {
      timer = Timer.periodic(const Duration(milliseconds: 150), (_) => tick());
    }
  }

  void tick({bool playCountdown = true}) {
    final current = match;
    if (current == null || !foreground) return;
    final stamp = now;
    final started = current.updatePreparation(stamp);
    final expired = current.expire(stamp);
    final remaining = current.remaining(stamp);
    final changed = left != remaining;
    if (started || expired || changed) setState(() => left = remaining);
    if (started && !expired && current.settings.sound) {
      playSound(SoundCue.whistle);
    }
    if (!started &&
        current.phase == Phase.running &&
        playCountdown &&
        changed &&
        remaining > 0 &&
        remaining <= 5 &&
        current.settings.sound) {
      playSound(SoundCue.countdown);
    }
    if (started || expired) save();
    if (expired) {
      timer?.cancel();
      timer = null;
      if (current.settings.sound) playSound(SoundCue.alarm);
      if (current.settings.vibration) unawaited(HapticFeedback.heavyImpact());
    }
  }

  void change(Match current, bool Function() action) {
    if (!identical(current, match) || !action()) return;
    setState(() => left = current.remaining(now));
    save();
    syncTimer();
  }

  Future<void> edit(SetupPage page, {SetupSection? section}) async {
    final result = await Navigator.of(context).push<Settings>(
      MaterialPageRoute(
        builder: (_) => SetupScreen(page, settings, section: section),
      ),
    );
    if (result == null || !mounted) return;
    setState(() => settings = result);
    save();
  }

  void playButton(VoidCallback action) {
    if (settings.buttonSound) playSound(SoundCue.tap);
    action();
  }

  void toggleImages() {
    setState(() => settings = settings.copyWith(images: !settings.images));
    save();
  }

  Future<void> play() async {
    if (settings.canStart) {
      start(settings);
      return;
    }
    if (dialogOpen) return;
    dialogOpen = true;
    final page = await showDialog<SetupPage>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cartas insuficientes'),
        content: Text(
          'São necessárias ${settings.needed} cartas para ${settings.teams.length} equipes em ${settings.rounds} rodadas. Você selecionou ${settings.pool.length} cartas.',
        ),
        actions: [
          TextButton(
            onPressed: () => playButton(() => Navigator.pop(context)),
            child: const Text('Voltar'),
          ),
          TextButton(
            onPressed: () =>
                playButton(() => Navigator.pop(context, SetupPage.categories)),
            child: const Text('Adicionar categorias'),
          ),
          TextButton(
            onPressed: () =>
                playButton(() => Navigator.pop(context, SetupPage.settings)),
            child: const Text('Reduzir rodadas'),
          ),
        ],
      ),
    );
    dialogOpen = false;
    if (mounted && page != null) await edit(page);
  }

  void start(Settings config) {
    setState(() {
      match = Match.start(config);
      left = config.seconds;
    });
    save();
    syncTimer();
  }

  void menu() {
    setState(() => match = null);
    save();
    syncTimer();
  }

  Future<void> leave() async {
    if (dialogOpen) return;
    if (match?.phase == Phase.finished) {
      menu();
      return;
    }
    dialogOpen = true;
    final abandon = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Abandonar partida?', style: teamLettering(23)),
        content: Text(
          'O placar desta partida será apagado.',
          style: teamLettering(16, weight: FontWeight.w500),
        ),
        actions: [
          TextButton(
            onPressed: () => playButton(() => Navigator.pop(context, false)),
            child: Text('Continuar jogando', style: teamLettering(14)),
          ),
          FilledButton(
            onPressed: () => playButton(() => Navigator.pop(context, true)),
            child: Text(
              'Abandonar',
              style: teamLettering(14, color: Colors.white),
            ),
          ),
        ],
      ),
    );
    dialogOpen = false;
    if (mounted && abandon == true) menu();
  }

  Future<void> showScores(Match current) async {
    if (dialogOpen) return;
    dialogOpen = true;
    await showDialog<void>(
      context: context,
      barrierColor: cream,
      builder: (context) => AlertDialog(
        title: const Text('Placar'),
        content: SizedBox(
          width: 360,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: scoreRows(current),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => playButton(() => Navigator.pop(context)),
            child: const Text('Voltar'),
          ),
        ],
      ),
    );
    dialogOpen = false;
  }

  List<Widget> scoreRows(Match current) => [
    for (final index in current.ranking)
      Padding(
        padding: const EdgeInsets.only(bottom: 9),
        child: PaperPanel(
          color: Color.lerp(
            teamColors[current.settings.teams[index].color % teamColors.length],
            paper,
            .56,
          )!,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  current.settings.teams[index].name,
                  style: teamLettering(18),
                ),
              ),
              const SizedBox(width: 12),
              Text('${current.scores[index]}', style: lettering(23)),
            ],
          ),
        ),
      ),
  ];

  @override
  Widget build(BuildContext context) {
    final current = match;
    final background = current == null || current.phase == Phase.finished
        ? cream
        : Color.lerp(
            cream,
            teamColor(current.settings.teams[current.teamIndex]),
            .28,
          )!;
    return PopScope(
      canPop: current == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && current != null) unawaited(leave());
      },
      child: Scaffold(
        backgroundColor: background,
        body: ButtonSound(
          enabled: settings.buttonSound,
          child: CustomPaint(
            painter: const DoodlePaper(),
            child: SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final ratio = (constraints.maxHeight / 775).clamp(.77, 1.18);
                  return Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: SingleChildScrollView(
                        padding: EdgeInsets.fromLTRB(14, 7 * ratio, 14, 14),
                        child: current == null
                            ? home(ratio)
                            : current.phase == Phase.finished
                            ? results(current, ratio)
                            : game(current, ratio),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget brand(String which, double height) => Image.asset(
    'assets/art/brand_$which.png',
    height: height,
    fit: BoxFit.contain,
    semanticLabel: 'MIMIKA',
  );

  Widget home(double scale) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      brand('menu', 244 * scale),
      Padding(
        padding: EdgeInsets.only(top: 2, bottom: 16 * scale),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            'Faça a mímica. Sua equipe adivinha.',
            style: lettering(20),
          ),
        ),
      ),
      for (final (label, color, art, operation)
          in <(String, Color, String, VoidCallback)>[
            ('JOGAR', green, 'menu_play', play),
            ('EQUIPES', yellow, 'menu_teams', () => edit(SetupPage.teams)),
            (
              'CATEGORIAS',
              pink,
              'menu_cards',
              () => edit(SetupPage.categories),
            ),
            ('AJUSTES', blue, 'menu_settings', () => edit(SetupPage.settings)),
          ])
        Padding(
          padding: EdgeInsets.fromLTRB(6, 0, 6, 12 * scale),
          child: GameButton(
            label,
            color,
            operation,
            art: art,
            size: 29,
            height: 66 * scale,
          ),
        ),
      SizedBox(height: 9 * scale),
      Stack(
        alignment: Alignment.topCenter,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: PaperPanel(
              color: const Color(0xfff5eafb),
              padding: const EdgeInsets.fromLTRB(5, 21, 5, 9),
              child: Row(
                children: [
                  quick(
                    Icons.group_outlined,
                    'Equipes',
                    '${settings.teams.length}',
                    () => edit(SetupPage.teams),
                  ),
                  quick(
                    Icons.autorenew_rounded,
                    'Rodadas',
                    '${settings.rounds}',
                    () =>
                        edit(SetupPage.settings, section: SetupSection.rounds),
                  ),
                  quick(
                    Icons.timer_outlined,
                    'Tempo',
                    '${settings.seconds}s',
                    () => edit(SetupPage.settings, section: SetupSection.time),
                  ),
                  quick(
                    Icons.image_outlined,
                    'Cartas com\nimagem',
                    settings.images ? 'Ativado' : 'Desligado',
                    toggleImages,
                    valueColor: settings.images
                        ? const Color(0xffa1ef65)
                        : lavender,
                    last: true,
                  ),
                ],
              ),
            ),
          ),
          FractionallySizedBox(
            widthFactor: .69,
            child: GameBadge(
              'CONFIGURAÇÕES RÁPIDAS',
              color: const Color(0xffffe372),
              size: 14,
            ),
          ),
        ],
      ),
    ],
  );

  Widget quick(
    IconData icon,
    String label,
    String value,
    VoidCallback onTap, {
    Color valueColor = const Color(0xffe0befc),
    bool last = false,
  }) => Expanded(
    child: InkWell(
      onTap: () => playButton(onTap),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        decoration: last
            ? null
            : const BoxDecoration(
                border: Border(
                  right: BorderSide(color: Color(0xffddc3f4), width: 1.5),
                ),
              ),
        child: Column(
          children: [
            Icon(icon, size: 27, color: ink),
            SizedBox(
              height: 29,
              child: Center(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: lettering(11.5),
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              decoration: BoxDecoration(
                color: valueColor,
                borderRadius: BorderRadius.circular(16),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(value, style: lettering(13)),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget game(Match current, double scale) {
    final team = current.settings.teams[current.teamIndex];
    final turn = current.turn;
    final card = current.visibleCard;
    final phase = current.phase;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Stack(
          alignment: Alignment.topCenter,
          children: [
            brand('game', 158 * scale),
            Positioned(
              left: 0,
              top: 10,
              child: RoundControl(Icons.chevron_left_rounded, 'Voltar', leave),
            ),
            Positioned(
              right: 0,
              top: 10,
              child: RoundControl(
                Icons.leaderboard_rounded,
                'Placar',
                () => showScores(current),
              ),
            ),
          ],
        ),
        SizedBox(height: 10 * scale),
        Row(
          children: [
            Expanded(
              child: GameBadge(
                team.name.toUpperCase(),
                color: teamColor(team),
                icon: Icons.groups_rounded,
                textStyle: teamLettering(16),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: GameBadge(
                'RODADA ${current.round} / ${current.settings.rounds}',
              ),
            ),
          ],
        ),
        SizedBox(height: 13 * scale),
        FractionallySizedBox(
          widthFactor: .73,
          child: card == null
              ? GameButton(
                  phase == Phase.resolved ? 'TURNO ENCERRADO' : 'CARTA OCULTA',
                  blue,
                  null,
                  icon: Icons.style_rounded,
                  size: 17,
                  height: 41,
                )
              : GameButton(
                  card.category.label.toUpperCase(),
                  blue,
                  null,
                  art: card.category.cards.first.id,
                  size: 21,
                  height: 45,
                ),
        ),
        SizedBox(height: 12 * scale),
        SizedBox(
          height: 263 * scale,
          width: double.infinity,
          child: card == null
              ? hiddenCard(current)
              : TweenAnimationBuilder<double>(
                  key: ValueKey(card.id),
                  tween: Tween(begin: .94, end: 1),
                  duration: const Duration(milliseconds: 190),
                  curve: Curves.easeOutCubic,
                  child: wordCard(
                    card.word,
                    card.image,
                    current.settings.images,
                  ),
                  builder: (context, scale, child) =>
                      Transform.scale(scale: scale, child: child),
                ),
        ),
        SizedBox(height: 13 * scale),
        if (phase != Phase.resolved && phase != Phase.revealed)
          timerRow(current),
        SizedBox(height: 13 * scale),
        switch (phase) {
          Phase.hidden => GameButton(
            'REVELAR CARTA',
            yellow,
            () => change(current, () => current.reveal(turn, now)),
            icon: Icons.visibility_outlined,
          ),
          Phase.revealed => GameBadge(
            'PREPARE-SE · ${left}s',
            color: yellow,
            icon: Icons.hourglass_top_rounded,
            size: 20,
          ),
          Phase.running || Phase.expired => Row(
            children: [
              Expanded(
                child: GameButton(
                  'ACERTOU!',
                  green,
                  () => change(current, () => current.resolve(turn, true)),
                  icon: Icons.check_rounded,
                  size: 21,
                  height: 63 * scale,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: GameButton(
                  'ERROU!',
                  pink,
                  () => change(current, () => current.resolve(turn, false)),
                  icon: Icons.close_rounded,
                  size: 21,
                  height: 63 * scale,
                ),
              ),
            ],
          ),
          Phase.resolved => GameButton(
            current.lastTurn ? 'VER RESULTADO' : 'PRÓXIMA EQUIPE',
            lavender,
            () => change(current, () => current.advance(turn)),
            icon: Icons.fast_forward_rounded,
            outline: false,
            size: 20,
          ),
          Phase.finished => const SizedBox.shrink(),
        },
        if (phase == Phase.expired) ...[
          const SizedBox(height: 15),
          GameBadge(
            'TEMPO ESGOTADO · CONFIRME O RESULTADO',
            color: lavender,
            size: 11.5,
          ),
        ],
        if (current.settings.inlineScores) ...[
          const SizedBox(height: 14),
          inlineScoreboard(current),
        ],
      ],
    );
  }

  Color teamColor(Team team) => teamColors[team.color % teamColors.length];

  Widget inlineScoreboard(Match current) {
    final scores = current.scores;
    return PaperPanel(
      color: paper.withValues(alpha: .92),
      padding: const EdgeInsets.fromLTRB(10, 7, 8, 7),
      child: Row(
        children: [
          Text('PLACAR', style: lettering(11)),
          const SizedBox(width: 9),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final (index, team) in current.settings.teams.indexed)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Color.lerp(paper, teamColor(team), .34),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 5,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: teamColor(team),
                                  border: Border.all(color: ink, width: 1),
                                ),
                              ),
                              const SizedBox(width: 4),
                              ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 120,
                                ),
                                child: Text(
                                  team.name,
                                  style: teamLettering(12),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text('${scores[index]}', style: lettering(13)),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget timerRow(Match current) {
    final minutes = (left ~/ 60).toString().padLeft(2, '0');
    final seconds = (left % 60).toString().padLeft(2, '0');
    return Row(
      children: [
        SizedBox(
          width: 112 + (minutes.length - 2) * 12.0,
          child: GameBadge(
            '$minutes:$seconds',
            color: paper,
            icon: Icons.timer_rounded,
            size: 20,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Container(
            height: 19,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: const Color(0xffe9dfea),
              border: Border.all(color: ink, width: 2.5),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: (left / current.settings.seconds).clamp(0, 1),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(13),
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xffbaf568), Color(0xff59cd18)],
                    ),
                  ),
                  child: const SizedBox.expand(),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget hiddenCard(Match current) {
    final resolved = current.phase == Phase.resolved;
    return PaperPanel(
      child: CustomPaint(
        painter: const CardRays(),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(13),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  resolved
                      ? (current.lastCorrect!
                            ? Icons.check_circle_outline_rounded
                            : Icons.close_rounded)
                      : Icons.style_rounded,
                  color: ink,
                  size: 52,
                ),
                const SizedBox(height: 10),
                Text(
                  resolved
                      ? (current.lastCorrect!
                            ? 'Acertou! +1 ponto'
                            : 'Errou! 0 ponto')
                      : 'Passe o celular',
                  textAlign: TextAlign.center,
                  style: lettering(24),
                ),
                if (!resolved) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Só quem fará a mímica deve ver a carta.',
                    textAlign: TextAlign.center,
                    style: lettering(15),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget wordCard(String word, String image, bool withImage) => PaperPanel(
    padding: const EdgeInsets.all(6),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(15),
      child: CustomPaint(
        painter: const CardRays(),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 9),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (withImage)
                  Expanded(
                    child: Image.asset(
                      image,
                      fit: BoxFit.contain,
                      excludeFromSemantics: true,
                    ),
                  ),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: paper,
                    borderRadius: BorderRadius.circular(27),
                    border: Border.all(color: ink, width: 2.5),
                  ),
                  child: Text(
                    word.toUpperCase(),
                    textAlign: TextAlign.center,
                    maxLines: 3,
                    style: lettering(
                      withImage ? 28 : 36,
                      weight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget results(Match current, double scale) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      brand('game', 166 * scale),
      const SizedBox(height: 16),
      PaperPanel(
        color: const Color(0xffffe477),
        child: Column(
          children: [
            const Icon(Icons.emoji_events_rounded, color: ink, size: 51),
            const SizedBox(height: 7),
            Text(
              current.winners.length == 1 ? 'CAMPEÃ DA PARTIDA' : 'EMPATE!',
              style: lettering(24),
            ),
            const SizedBox(height: 6),
            Text(
              current.winners
                  .map((i) => current.settings.teams[i].name)
                  .join(' · '),
              textAlign: TextAlign.center,
              style: teamLettering(19),
            ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      ...scoreRows(current),
      const SizedBox(height: 9),
      GameButton(
        'NOVA PARTIDA',
        green,
        () => start(current.settings),
        icon: Icons.play_arrow_rounded,
      ),
      const SizedBox(height: 15),
      GameButton('VOLTAR AO MENU', blue, menu, icon: Icons.home_rounded),
    ],
  );
}
