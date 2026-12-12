# MIMIKA

Jogo presencial de mímica para Android, em português brasileiro. A equipe da vez escolhe quem fará a mímica, revela uma carta e inicia o tempo quando estiver pronta. Um acerto vale um ponto. A próxima equipe recebe outra carta, inicialmente oculta.

## Instalação

O APK assinado para instalação local fica em `build/distribuicao/MIMIKA-v1.0.1.apk`. Consulte também os [lançamentos do repositório](https://github.com/AllanJhones06/mimika/releases). Abra o APK no Android e confirme a instalação. Se o sistema solicitar, autorize a instalação para o app que abriu o arquivo. Também é possível instalar por USB com `adb install -r MIMIKA-v1.0.1.apk`.

O APK disponibilizado no lançamento é uma compilação release assinada com a chave local do MIMIKA. Para instalar futuras versões sobre esta e preservar os dados do jogo, assine os lançamentos com a mesma chave.

## Ajustes rápidos e sons

No menu inicial, toque em Equipes, Rodadas ou Tempo para abrir a configuração correspondente. Cartas com imagem alterna essa opção com um toque.

Em Ajustes, o som do cronômetro, o som dos botões e o placar durante a partida podem ser controlados separadamente. O cronômetro usa um apito no início, bipes a cada segundo nos cinco segundos finais e um aviso ao zerar. A cor do fundo identifica a equipe da vez.

## Baralho

| Categoria | Cartas ilustradas |
| --- | ---: |
| Cinema | 125 |
| Animais | 25 |
| Profissões | 25 |
| Ações | 25 |
| Games | 50 |
| **Total planejado** | **250** |

“Jogar beisebol” está em Ações. A partida usa uma carta diferente por turno e sorteia apenas das categorias selecionadas. O menu começa com duas equipes, cinco rodadas e 60 segundos por turno. Equipes, preferências e partidas em andamento ficam no aparelho. O app funciona offline com imagens e som locais.

O catálogo está em `lib/catalog.dart`. Para acrescentar uma carta, preserve os IDs existentes e inclua o PNG de 256 × 256 px correspondente em `assets/art`. O briefing original e as duas referências aprovadas estão no repositório, junto às [notas de arte](referencias/ILUSTRACOES.md). A fonte Nunito é distribuída com a [SIL Open Font License](assets/fonts/OFL.txt).

## Estado da branch 1.1

**Em preparação, não distribuível:** as 150 artes novas ainda precisam ser integradas e revisadas. Não publique APK enquanto a verificação de imagens não passar. A branch main e a release anterior permanecem intactas.

## Desenvolvimento

Use Flutter 3.50, Dart 3.14, JDK 17 e o SDK Android suportado pelo Flutter. Na raiz do projeto:

```powershell
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

O build local padrão usa a chave de depuração e gera `build/app/outputs/flutter-apk/app-release.apk`. Para distribuir uma atualização do APK publicado, assine o build com a chave de lançamento do MIMIKA usando o `apksigner` do SDK Android. Na máquina em que a V1 foi gerada, a chave e o arquivo de senha foram gravados em `%LOCALAPPDATA%\Mimika\signing`, fora do repositório.

Os testes cobrem catálogo, validação de capacidade, ordem dos turnos com duas e quatro equipes, confirmação do resultado, expiração, empates, restauração e navegação.
