# MIMIKA

Jogo presencial de mímica para Android, em português brasileiro. A equipe da vez escolhe quem fará a mímica, revela uma carta e inicia o tempo quando estiver pronta. Um acerto vale um ponto. A próxima equipe recebe outra carta, inicialmente oculta.

## Instalação

Baixe `MIMIKA-v1.4.0-ASSINADO.apk` nos [lançamentos do repositório](https://github.com/AllanJhones06/mimika/releases). Abra o APK no Android 7.0 ou superior e confirme a instalação. Se o sistema solicitar, autorize a instalação para o app que abriu o arquivo. Também é possível instalar por USB com `adb install MIMIKA-v1.4.0-ASSINADO.apk`.

A 1.4 é instalada em paralelo à 1.3 com o pacote `com.allanjhones.mimika.illustrated` e seus próprios dados. Atualizações sobre a 1.4 exigem o mesmo pacote e a mesma chave de lançamento.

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

As 250 cartas têm ilustração. O catálogo está em `lib/catalog.dart`. Os PNGs transparentes de 256 × 256 px em `assets/art` usam os IDs das cartas. O briefing original e as duas referências aprovadas estão no repositório, junto às [notas de arte](referencias/ILUSTRACOES.md). A fonte Nunito é distribuída com a [SIL Open Font License](assets/fonts/OFL.txt).

## Desenvolvimento

Use Flutter 3.50, Dart 3.14, JDK 17 e o SDK Android suportado pelo Flutter. Na raiz do projeto:

```powershell
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

O build release local gera `build/app/outputs/flutter-apk/app-release.apk` para assinatura. O GitHub Actions valida todas as artes com `python scripts/validar_artes_v11.py`, executa os testes Flutter, compila o APK universal, valida a assinatura V2/V3 e instala o APK no Android 15 ao lado da versão 1.3. O lançamento inclui o SHA-256 do APK publicado.

Os testes cobrem catálogo, validação de capacidade, ordem dos turnos com duas e quatro equipes, confirmação do resultado, expiração, empates, restauração e navegação.

Para assinatura persistente no GitHub Actions, configure os secrets privados `MIMIKA_KEYSTORE_BASE64`, `MIMIKA_STORE_PASSWORD`, `MIMIKA_KEY_ALIAS` e `MIMIKA_KEY_PASSWORD`. Na ausência da chave persistente, o fluxo gera uma chave de lançamento de uso único e registra esse modo no release.
