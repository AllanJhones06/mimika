class GameCard {
  const GameCard(this.id, this.category, this.word);

  final String id;
  final Category category;
  final String word;
  String get image => 'assets/art/$id.png';
}

enum Category {
  cinema('Cinema'),
  animals('Animais'),
  jobs('Profissões'),
  actions('Ações');

  const Category(this.label);
  final String label;
  Iterable<GameCard> get cards =>
      catalog.where((card) => card.category == this);
}

const _words = {
  Category.cinema: [
    'Capitão pirata',
    'Astronauta',
    'Robô',
    'Super-herói',
    'Fantasma',
    'Mago',
    'Tiranossauro Rex',
    'Diretor de cinema',
    'Fada',
    'Múmia',
    'Frankenstein',
    'Pistoleiro do faroeste',
    'Boneco de neve',
    'Sereia',
    'Gênio da lâmpada',
    'Robin Hood',
    'Ninja',
    'Dragão',
    'Detetive',
    'Vampiro',
    'Cavaleiro medieval',
    'Bruxa',
    'Disco voador',
    'Bailarina',
    'Homem de Lata',
  ],
  Category.animals: [
    'Elefante',
    'Tigre',
    'Girafa',
    'Pinguim',
    'Sapo',
    'Polvo',
    'Golfinho',
    'Coruja',
    'Coelho',
    'Leão',
    'Zebra',
    'Canguru',
    'Macaco',
    'Tartaruga',
    'Jacaré',
    'Panda',
    'Flamingo',
    'Caranguejo',
    'Caracol',
    'Camaleão',
    'Tubarão',
    'Cavalo',
    'Borboleta',
    'Papagaio',
    'Tatu',
  ],
  Category.jobs: [
    'Cozinheiro',
    'Bombeiro',
    'Médico',
    'Pedreiro',
    'Professor',
    'Cabeleireiro',
    'Dentista',
    'Fotógrafo',
    'Carteiro',
    'Policial',
    'Fazendeiro',
    'Eletricista',
    'Encanador',
    'Mecânico',
    'Padeiro',
    'Jardineiro',
    'Pescador',
    'Piloto de avião',
    'Pintor',
    'Violinista',
    'Jornalista',
    'Juiz',
    'Salva-vidas',
    'Veterinário',
    'Cientista',
  ],
  Category.actions: [
    'Jogar beisebol',
    'Escovar os dentes',
    'Pular corda',
    'Andar de bicicleta',
    'Empinar pipa',
    'Nadar',
    'Abrir o guarda-chuva',
    'Descascar uma banana',
    'Fazer malabarismo',
    'Encher um balão',
    'Fazer castelo de areia',
    'Tirar uma selfie',
    'Embrulhar um presente',
    'Levantar peso',
    'Passar pano no chão',
    'Ler um livro',
    'Empurrar carrinho de compras',
    'Jogar boliche',
    'Andar de patins',
    'Tocar bateria',
    'Comer espaguete',
    'Remar',
    'Lavar as mãos',
    'Pular num pé só',
    'Espirrar',
  ],
};

final catalog = List<GameCard>.unmodifiable([
  for (final category in Category.values)
    for (final (index, word) in _words[category]!.indexed)
      GameCard(
        '${category.name}_${(index + 1).toString().padLeft(2, '0')}',
        category,
        word,
      ),
]);

final cardsById = {for (final card in catalog) card.id: card};
