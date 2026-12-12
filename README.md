# MIMIKA

Jogo presencial de mímica para Android, em português brasileiro. A equipe da vez escolhe quem fará a mímica, revela uma carta e inicia o tempo quando estiver pronta. Um acerto vale um ponto. A próxima equipe recebe outra carta, inicialmente oculta.

## Instalação

O APK assinado para instalação local fica em `build/distribuicao/MIMIKA-v1.0.1.apk`. Consulte também os [lançamentos do repositório](https://github.com/AllanJhones06/mimika/releases). Abra o APK no Android e confirme a instalação. Se o sistema solicitar, autorize a instalação para o app que abriu o arquivo. Também é possível instalar por USB com `adb install -r MIMIKA-v1.0.1.apk`.

O APK disponibilizado no lançamento é uma compilação release assinada com a chave local do MIMIKA. Para instalar futuras versões sobre esta e preservar os dados do jogo, assine os lançamentos com a mesma chave.

## Ajustes rápidos e sons

No menu inicial, toque em Equipes, Rodadas ou Tempo para abrir a configuração correspondente. Cartas com imagem alterna essa opção com um toque.

Em Ajustes, o som do cronômetro, o som dos botões e o placar durante a partida podem ser controlados separadamente. O cronômetro usa um apito no início, bipes a cada segundo nos cinco segundos finais e um aviso ao zerar. A cor do fundo identifica a equipe da vez.

## Baralho

| Categoria | Cartas disponíveis |
| --- | ---: |
| Cinema | 125 |
| Animais | 25 |
| Profissões | 25 |
| Ações | 25 |
| Games | 50 |
| **Total** | **250** |

“Jogar beisebol” está em Ações. A partida usa uma carta diferente por turno e sorteia apenas das categorias selecionadas. O menu começa com duas equipes, cinco rodadas e 60 segundos por turno. Equipes, preferências e partidas em andamento ficam no aparelho. O app funciona offline com imagens e som locais.

O catálogo está em `lib/catalog.dart`. Para acrescentar uma carta, preserve os IDs existentes e inclua o PNG de 256 × 256 px correspondente em `assets/art`. O briefing original e as duas referências aprovadas estão no repositório, junto às [notas de arte](referencias/ILUSTRACOES.md). A fonte Nunito é distribuída com a [SIL Open Font License](assets/fonts/OFL.txt).

## MIMIKA 1.2 Preview

Versão jogável com 250 cartas, 100 ilustrações originais e 150 novas cartas exibidas somente como texto. As artes novas ainda não estão incluídas. O pacote Android separado `com.allanjhones.mimika.preview` permite instalar a prévia ao lado da V1 sem desinstalar ou apagar seus dados. O APK é assinado com chave de depuração; futuras prévias com certificado diferente podem exigir remover somente a prévia. A branch da versão integralmente ilustrada continua separada.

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

## MIMIKA 1.3 — correção de instalação (prévia)

A versão 1.3.0 mantém 250 cartas e 100 artes originais. As 150 artes pendentes continuam em texto, sem placeholders. O pacote separado `com.allanjhones.mimika.edition` evita colisão com V1 e com prévias anteriores, mas não migra seus dados. Não desinstale a versão original. A causa exata do erro relatado na 1.2 ainda não foi reproduzida.

O workflow testa o catálogo, análise e testes Flutter, integridade ZIP, certificado, ID, versão, ABIs e instalação/abertura no emulador Android API 35 antes de publicar um APK universal. Também verifica coexistência com a V1 quando o APK original é compatível com o emulador. O download publicado é conferido por SHA-256. Para assinatura persistente, configure os secrets privados MIMIKA_KEYSTORE_BASE64, MIMIKA_STORE_PASSWORD, MIMIKA_KEY_ALIAS e MIMIKA_KEY_PASSWORD. Sem eles a edição é uma prévia assinada em debug, com possível incompatibilidade de atualização futura; nenhuma chave é versionada.
