// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'audio.dart';
import 'catalog.dart';
import 'game.dart';
import 'skin.dart';

enum SetupPage { teams, categories, settings }

enum SetupSection { time, rounds }

const categoryColors = [pink, green, yellow, blue, lavender, pink, blue, green];

class SetupScreen extends StatefulWidget {
  const SetupScreen(this.page, this.settings, {this.section, super.key});
  final SetupPage page;
  final Settings settings;
  final SetupSection? section;

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  final form = GlobalKey<FormState>();
  final timePanel = GlobalKey();
  final roundsPanel = GlobalKey();
  late Settings draft = widget.settings;
  late final names = draft.teams
      .map((team) => TextEditingController(text: team.name))
      .toList();
  late final colors = draft.teams.map((team) => team.color).toList();
  final removed = <TextEditingController>[];
  late final seconds = TextEditingController(text: draft.seconds.toString());
  late final rounds = TextEditingController(text: draft.rounds.toString());
  late bool customSeconds = ![30, 60, 90, 120].contains(draft.seconds);
  late bool customRounds = ![3, 5, 10, 20].contains(draft.rounds);

  @override
  void initState() {
    super.initState();
    final target = switch (widget.section) {
      SetupSection.time => timePanel,
      SetupSection.rounds => roundsPanel,
      null => null,
    };
    if (target != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final panel = target.currentContext;
        if (panel != null) {
          Scrollable.ensureVisible(panel, alignment: .06);
        }
      });
    }
  }

  void playTap() {
    if (draft.buttonSound) playSound(SoundCue.tap);
  }

  void setOption(Settings next) {
    setState(() => draft = next);
    playTap();
  }

  @override
  void dispose() {
    for (final controller in [...names, ...removed, rounds, seconds]) {
      controller.dispose();
    }
    super.dispose();
  }

  void save() {
    if (!form.currentState!.validate()) return;
    final value = switch (widget.page) {
      SetupPage.teams => draft.copyWith(
        teams: [
          for (final (index, name) in names.indexed)
            Team(name.text.trim(), colors[index]),
        ],
      ),
      SetupPage.categories => draft,
      SetupPage.settings => draft.copyWith(
        seconds: int.parse(seconds.text),
        rounds: int.parse(rounds.text),
      ),
    };
    Navigator.pop(context, value);
  }

  @override
  Widget build(BuildContext context) {
    final title = switch (widget.page) {
      SetupPage.teams => 'EQUIPES',
      SetupPage.categories => 'CATEGORIAS',
      SetupPage.settings => 'AJUSTES',
    };
    return Scaffold(
      backgroundColor: cream,
      body: ButtonSound(
        enabled: draft.buttonSound,
        child: CustomPaint(
          painter: const DoodlePaper(),
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Form(
                  key: form,
                  child: Column(
                    children: [
                      Expanded(
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(16, 10, 16, 22),
                          children: [
                            Row(
                              children: [
                                RoundControl(
                                  Icons.chevron_left_rounded,
                                  'Voltar',
                                  () => Navigator.pop(context),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    title,
                                    style: widget.page == SetupPage.teams
                                        ? teamLettering(28)
                                        : lettering(30),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 18),
                            ...switch (widget.page) {
                              SetupPage.teams => teamFields(),
                              SetupPage.categories => categoryFields(),
                              SetupPage.settings => settingFields(),
                            },
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
                        child: GameButton(
                          'SALVAR',
                          green,
                          save,
                          icon: Icons.check_rounded,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> teamFields() => [
    for (final (index, controller) in names.indexed)
      Padding(
        key: ObjectKey(controller),
        padding: const EdgeInsets.only(bottom: 12),
        child: PaperPanel(
          color: Color.lerp(
            teamColors[colors[index] % teamColors.length],
            paper,
            .66,
          )!,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          child: Row(
            children: [
              Tooltip(
                message: 'Alterar cor da equipe ${index + 1}',
                child: IconButton(
                  onPressed: () {
                    playTap();
                    chooseColor(index);
                  },
                  icon: Container(
                    width: 25,
                    height: 25,
                    decoration: BoxDecoration(
                      color: teamColors[colors[index] % teamColors.length],
                      shape: BoxShape.circle,
                      border: Border.all(color: ink, width: 2),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: TextFormField(
                  controller: controller,
                  style: teamLettering(17),
                  textCapitalization: TextCapitalization.words,
                  maxLength: 32,
                  decoration: InputDecoration(
                    labelText: 'Equipe ${index + 1}',
                    counterText: '',
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Digite um nome'
                      : null,
                ),
              ),
              IconButton(
                tooltip: 'Remover equipe ${index + 1}',
                onPressed: names.length <= 2
                    ? null
                    : () {
                        playTap();
                        setState(() {
                          removed.add(names.removeAt(index));
                          colors.removeAt(index);
                        });
                      },
                icon: const Icon(Icons.delete_outline_rounded),
              ),
            ],
          ),
        ),
      ),
    GameButton(
      'ADICIONAR EQUIPE',
      yellow,
      () => setState(() {
        var number = names.length + 1;
        while (names.any((name) => name.text == 'Time $number')) {
          number++;
        }
        names.add(TextEditingController(text: 'Time $number'));
        colors.add(
          List.generate(teamColors.length, (i) => i).firstWhere(
            (i) => !colors.contains(i),
            orElse: () => (number - 1) % teamColors.length,
          ),
        );
      }),
      icon: Icons.person_add_alt_1_rounded,
      size: 19,
    ),
  ];

  Future<void> chooseColor(int team) async {
    final color = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Cor da equipe', style: teamLettering(22)),
        content: Wrap(
          spacing: 9,
          runSpacing: 9,
          children: [
            for (final (index, color) in teamColors.indexed)
              IconButton.filled(
                tooltip: const [
                  'Amarelo',
                  'Azul',
                  'Coral',
                  'Verde',
                  'Lilás',
                  'Laranja',
                  'Turquesa',
                  'Rosa',
                ][index],
                style: IconButton.styleFrom(
                  backgroundColor: color,
                  foregroundColor: ink,
                  side: const BorderSide(color: ink, width: 2),
                ),
                onPressed: () {
                  playTap();
                  Navigator.pop(context, index);
                },
                icon: Icon(
                  colors[team] == index ? Icons.check_rounded : Icons.circle,
                  size: 19,
                ),
              ),
          ],
        ),
      ),
    );
    if (mounted && color != null) setState(() => colors[team] = color);
  }

  void selectCategory(Category category, bool enabled) {
    final selected = {...draft.categories};
    final excluded = {...draft.excludedCards};
    if (enabled) {
      selected.add(category);
      excluded.removeAll(category.cards.map((card) => card.id));
    } else {
      selected.remove(category);
    }
    setOption(draft.copyWith(categories: selected, excludedCards: excluded));
  }

  void selectCard(GameCard card, bool enabled) {
    final selected = {...draft.categories};
    final excluded = {...draft.excludedCards};
    if (!enabled) {
      excluded.add(card.id);
    } else {
      if (selected.add(card.category)) {
        excluded.addAll(card.category.cards.map((item) => item.id));
      }
      excluded.remove(card.id);
    }
    setOption(draft.copyWith(categories: selected, excludedCards: excluded));
  }

  List<Widget> categoryFields() => [
    GameButton(
      'SELECIONAR TODAS',
      yellow,
      () => setState(
        () => draft = draft.copyWith(
          categories: Category.values.toSet(),
          excludedCards: {},
        ),
      ),
      icon: Icons.done_all_rounded,
      size: 18,
      height: 48,
    ),
    const SizedBox(height: 12),
    GameBadge('${draft.pool.length} cartas disponíveis', color: lavender),
    const SizedBox(height: 14),
    for (final (index, category) in Category.values.indexed)
      Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: categoryPanel(category, categoryColors[index]),
      ),
  ];

  Widget categoryPanel(Category category, Color color) {
    final cards = category.cards.toList();
    final enabled = cards.where(draft.includes).length;
    return PaperPanel(
      color: Color.lerp(color, paper, .64)!,
      padding: const EdgeInsets.all(4),
      child: ExpansionTile(
        key: PageStorageKey(category),
        leading: Image.asset(cards.first.image, width: 48, height: 48),
        title: Text(category.label, style: teamLettering(18)),
        subtitle: Text('$enabled de ${cards.length} selecionadas'),
        children: [
          CheckboxListTile(
            title: const Text('Usar todas desta categoria'),
            tristate: true,
            value: enabled == 0
                ? false
                : enabled == cards.length
                ? true
                : null,
            onChanged: (_) => selectCategory(category, enabled != cards.length),
          ),
          for (final card in cards)
            CheckboxListTile(
              key: ValueKey(card.id),
              secondary: Image.asset(
                card.image,
                width: 44,
                height: 44,
                excludeFromSemantics: true,
              ),
              title: Text(card.word),
              value: draft.includes(card),
              onChanged: (enabled) => selectCard(card, enabled == true),
            ),
        ],
      ),
    );
  }

  List<Widget> settingFields() => [
    PaperPanel(
      key: timePanel,
      child: numberField(
        'Tempo por turno',
        'segundos',
        [30, 60, 90, 120],
        seconds,
        customSeconds,
        (value) => setState(() => customSeconds = value),
      ),
    ),
    const SizedBox(height: 12),
    PaperPanel(
      key: roundsPanel,
      color: lavender,
      child: numberField(
        'Rodadas',
        'rodadas',
        [3, 5, 10, 20],
        rounds,
        customRounds,
        (value) => setState(() => customRounds = value),
      ),
    ),
    const SizedBox(height: 12),
    PaperPanel(
      color: yellow,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Preparação após revelar a carta', style: lettering(19)),
          const SizedBox(height: 4),
          const Text('A rodada começa automaticamente.'),
          Wrap(
            spacing: 6,
            children: [
              for (final value in [0, 3, 5, 7, 10, 15, 20, 30])
                ChoiceChip(
                  label: Text(value == 0 ? 'Imediato' : '${value}s'),
                  selected: draft.preparation == value,
                  onSelected: (_) =>
                      setOption(draft.copyWith(preparation: value)),
                ),
            ],
          ),
        ],
      ),
    ),
    const SizedBox(height: 12),
    PaperPanel(
      padding: const EdgeInsets.symmetric(horizontal: 5),
      child: Column(
        children: [
          SwitchListTile(
            title: const Text('Som do cronômetro'),
            subtitle: const Text('Apito de início, bipes e aviso de fim'),
            value: draft.sound,
            onChanged: (value) => setOption(draft.copyWith(sound: value)),
          ),
          SwitchListTile(
            title: const Text('Som dos botões'),
            value: draft.buttonSound,
            onChanged: (value) => setOption(draft.copyWith(buttonSound: value)),
          ),
          SwitchListTile(
            title: const Text('Vibração'),
            value: draft.vibration,
            onChanged: (value) => setOption(draft.copyWith(vibration: value)),
          ),
          SwitchListTile(
            title: const Text('Cartas com imagem'),
            value: draft.images,
            onChanged: (value) => setOption(draft.copyWith(images: value)),
          ),
          SwitchListTile(
            title: const Text('Placar durante a partida'),
            value: draft.inlineScores,
            onChanged: (value) =>
                setOption(draft.copyWith(inlineScores: value)),
          ),
        ],
      ),
    ),
  ];

  Widget numberField(
    String title,
    String unit,
    List<int> presets,
    TextEditingController controller,
    bool custom,
    ValueChanged<bool> setCustom,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: lettering(21)),
      const SizedBox(height: 6),
      Wrap(
        spacing: 6,
        runSpacing: 1,
        children: [
          for (final value in presets)
            ChoiceChip(
              label: Text(unit == 'segundos' ? '${value}s' : '$value'),
              selected: !custom && controller.text == '$value',
              onSelected: (_) {
                playTap();
                controller.text = '$value';
                setCustom(false);
              },
            ),
          ChoiceChip(
            label: const Text('Personalizar'),
            selected: custom,
            onSelected: (_) {
              playTap();
              setCustom(true);
            },
          ),
        ],
      ),
      if (custom)
        TextFormField(
          controller: controller,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(6),
          ],
          decoration: InputDecoration(labelText: 'Quantidade de $unit'),
          validator: (value) {
            final parsed = int.tryParse(value ?? '');
            return parsed == null || parsed <= 0
                ? 'Informe um número maior que zero'
                : null;
          },
        ),
    ],
  );
}
