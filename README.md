# MIMIKA

Jogo presencial de mímica para Android, em português brasileiro. A equipe da vez escolhe quem fará a mímica, revela uma carta e tem cinco segundos de preparação antes de a rodada começar automaticamente. Um acerto vale um ponto. A próxima equipe recebe outra carta, inicialmente oculta.

## Instalação

Baixe `MIMIKA-v1.5.0-ASSINADO.apk` nos [lançamentos do repositório](https://github.com/AllanJhones06/mimika/releases). Abra o APK no Android 7.0 ou superior e confirme a instalação. Também é possível instalar por USB com `adb install MIMIKA-v1.5.0-ASSINADO.apk`.

O pacote `com.allanjhones.mimika.expanded` permite instalar a 1.5 ao lado da 1.4. Cada instalação guarda seus próprios dados.

## Ajustes rápidos e sons

No menu inicial, toque em Equipes, Rodadas ou Tempo para abrir a configuração correspondente. Cartas com imagem alterna essa opção com um toque.

Em Ajustes, o tempo de preparação após revelar a carta pode variar de início imediato a 30 segundos. O som do cronômetro, o som dos botões e o placar durante a partida podem ser controlados separadamente. O cronômetro usa um apito no início, bipes a cada segundo nos cinco segundos finais e um aviso ao zerar. A cor do fundo identifica a equipe da vez.

## Baralho

| Categoria | Cartas ilustradas |
| --- | ---: |
| Cinema | 138 |
| Animais | 50 |
| Profissões | 25 |
| Ações | 50 |
| Jogos | 100 |
| Séries | 37 |
| Programas de TV | 25 |
| Lendas brasileiras | 25 |
| **Total** | **450** |

“Jogar beisebol” está em Ações. A partida usa uma carta diferente por turno e sorteia apenas entre as cartas selecionadas. Em Categorias, abra um grupo para ver as ilustrações e escolher as palavras uma a uma, ou marque o grupo inteiro. O menu começa com duas equipes, cinco rodadas e 60 segundos por turno. Equipes, preferências e partidas em andamento ficam no aparelho. O app funciona offline com imagens e som locais.

O catálogo está em `lib/catalog.dart`. Para acrescentar uma carta, preserve os IDs existentes e inclua o PNG de 256 × 256 px correspondente em `assets/art`. O briefing original e as duas referências aprovadas estão no repositório, junto às [notas de arte](referencias/ILUSTRACOES.md). A fonte Nunito é distribuída com a [SIL Open Font License](assets/fonts/OFL.txt).

## Desenvolvimento

Use Flutter 3.50, Dart 3.14, JDK 17 e o SDK Android suportado pelo Flutter. Na raiz do projeto:

```powershell
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

O build release gera `build/app/outputs/flutter-apk/app-release.apk` para assinatura. O GitHub Actions verifica as artes, compila o APK universal, valida a assinatura e instala o APK no Android 15 ao lado da versão 1.4. O lançamento inclui o SHA-256 do arquivo publicado.

Os testes cobrem catálogo, validação de capacidade, ordem dos turnos com duas e quatro equipes, confirmação do resultado, expiração, empates, restauração e navegação.
