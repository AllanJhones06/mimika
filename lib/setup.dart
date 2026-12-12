// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'audio.dart';
import 'catalog.dart';
import 'game.dart';
import 'skin.dart';

enum SetupPage { teams, categories, settings }

enum SetupSection { time, rounds }

const categoryArt = [
  'cinema_01',
  'animals_01',
  'jobs_01',
  'actions_01',
  'menu_cards',
];
const categoryColors = [pink, green, yellow, blue, pink];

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
                          Expanded(child: Text(title, style: lettering(30))),
                        ],
                      ),
                      const SizedBox(height: 18),
                      ...switch (widget.page) {
                        SetupPage.teams => teamFields(),
                        SetupPage.categories => categoryFields(),
                        SetupPage.settings => settingFields(),
                      },
                      const SizedBox(height: 19),
                      GameButton(
                        'SALVAR',
                        green,
                        save,
                        icon: Icons.check_rounded,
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
        title: const Text('Cor da equipe'),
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

  List<Widget> categoryFields() => [
    GameButton(
      'SELECIONAR TODAS',
      yellow,
      () => setState(
        () => draft = draft.copyWith(categories: Category.values.toSet()),
      ),
      icon: Icons.done_all_rounded,
      size: 18,
      height: 48,
    ),
    const SizedBox(height: 14),
    for (final (index, category) in Category.values.indexed)
      Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: PaperPanel(
          color: Color.lerp(categoryColors[index], paper, .64)!,
          padding: const EdgeInsets.all(4),
          child: CheckboxListTile(
            secondary: Image.asset(
              'assets/art/${categoryArt[index]}.png',
              height: 63,
              width: 63,
              excludeFromSemantics: true,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 8,
              vertical: 5,
            ),
            title: Text(category.label, style: lettering(20)),
            subtitle: Text('${category.cards.length} cartas'),
            value: draft.categories.contains(category),
            onChanged: (checked) {
              playTap();
              final selected = {...draft.categories};
              if (checked == true) {
                selected.add(category);
              } else if (selected.length > 1) {
                selected.remove(category);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Mantenha pelo menos uma categoria ativa.'),
                  ),
                );
              }
              setState(() => draft = draft.copyWith(categories: selected));
            },
          ),
        ),
      ),
    GameBadge('${draft.pool.length} cartas disponíveis', color: lavender),
  ];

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
