# MIMIKA — implementação do APK Android (MVP)

Atue como engenheiro Android e designer de interfaces. Implemente, teste e gere um APK instalável do MIMIKA, jogo de mímica presencial em português brasileiro. Prioridade: versão utilizável hoje ou amanhã, sem funcionalidades supérfluas. Não entregue apenas protótipo ou screenshots.

## Referências visuais obrigatórias
- `referencias/01_menu_principal.png`: menu aprovado, fonte arredondada, mascote bicho-preguiça com geladinho de morango, logotipo MIMIKA, fundo creme com desenhos discretos, botões verdes/amarelos/rosa/azuis com contornos escuros, brilhos e sombras, painel de configurações rápidas.
- `referencias/02_tela_partida.png`: referência aprovada para carta, categoria, equipe, rodada, cronômetro, barra de tempo e botões de resultado.
- Reproduza fielmente a identidade, composição e proporções, adaptando apenas o necessário para diferentes telas e para as regras abaixo. Não redesenhe o mascote nem troque a paleta, não use template genérico Material Design. Não renderize a moldura do celular ou a barra de status fictícia dos prints dentro do app. Não use o screenshot inteiro como interface: recrie os componentes funcionais, podendo recortar o logo/mascote e elementos gráficos aprovados com cuidado, sem deformação ou artefatos.
- Todas as telas secundárias devem seguir a mesma direção artística. Cada palavra deve ter sua própria ilustração PNG transparente, leve, estilo desenho cartoon simples, contorno escuro, cores vivas, centralizada sobre fundo de carta com raios ou marca gráfica discreta, como na referência. Não usar emojis, fotos ou ícone genérico como substitutos. Texto da palavra renderizado separadamente, com acentuação correta (ex.: BEISEBOL). Preferir imagens de 256×256 ou 384×384, otimizadas, empacotadas localmente. Usar arte original ou com licença compatível; não copiar imagens comerciais sem permissão.

## Regras obrigatórias
1. Jogo presencial em um único celular, com duas ou mais equipes, sem limite artificial de quantidade de equipes. Cada equipe pode ser uma dupla ou grupo. Nome editável, cor de identificação e possibilidade de adicionar/remover antes de jogar.
2. Cada turno pertence a apenas UMA equipe. Um integrante vê a palavra e faz mímica; o outro (ou demais integrantes da equipe) tenta adivinhar. As outras equipes não disputam essa palavra.
3. Uma única carta por turno, sem maratona de palavras. Antes da revelação, mostrar equipe da vez e botão “Revelar carta”. Após revelar, permitir “Iniciar tempo” para começar o cronômetro; assim o jogador pode ler primeiro. O padrão é 60 segundos, configurável.
4. ACERTOU = exatamente +1 ponto e encerra o turno. ERROU = 0 ponto e encerra o turno. Em ambos os casos, a próxima equipe recebe uma NOVA carta, inicialmente escondida. Nenhuma equipe tenta a palavra da anterior. Bloquear duplo toque e pontuação duplicada.
5. Ao zerar o tempo, emitir aviso sonoro audível e vibração opcional, congelar a contagem em 00:00 e manter ACERTOU/ERROU disponíveis até confirmação manual. Não avançar nem pontuar automaticamente. Se acertar antes do fim, pode confirmar imediatamente. Cronômetro não reinicia sozinho.
6. Uma rodada completa significa que TODAS as equipes tiveram exatamente um turno. Aumentar o número da rodada somente após a última equipe. Ex.: 2 equipes × 10 rodadas = 20 cartas/turnos. Permitir escolher 3, 5, 10, 20 ou quantidade personalizada de rodadas.
7. Encerrar ao completar o número de rodadas e exibir ranking, pontuação e vencedor(es), aceitando empate. Oferecer nova partida com as mesmas configurações ou voltar ao menu.
8. Não repetir cartas numa mesma partida. Antes de iniciar, validar se há pelo menos equipes × rodadas cartas nas categorias escolhidas. Se não houver, informar e oferecer adicionar categorias ou reduzir rodadas. Não repetir silenciosamente.
9. O botão “Próxima palavra” do print não pode criar uma segunda carta para a mesma equipe: manter o estilo e usar “Próxima equipe” somente após resultado registrado, como confirmação de passagem de turno (sem novo ponto). Remover ou adaptar o botão de reinício do print para evitar reiniciar tempo ou trocar cartas indevidamente. Não oferecer pular cartas para obter vantagem no MVP.

## Telas
- Menu principal: JOGAR, EQUIPES, CATEGORIAS, AJUSTES e painel rápido atualizado (equipes, rodadas, tempo, cartas com imagem). Reproduzir a referência.
- Equipes: lista editável, botão adicionar equipe, exclusão com mínimo de duas equipes para jogar, salvar/voltar. Usar cartões e botões com a mesma arte.
- Categorias: cartões ilustrados com seleção múltipla, quantidade real de cartas, seleção de todas, pelo menos uma categoria ativa. Cinema (filmes, séries, personagens), Animais, Profissões, Ações. Lazer/esportes pode ser quinta categoria se houver conteúdo suficiente, preservando o exemplo de beisebol.
- Ajustes: duração do turno (30/60/90/120 segundos e valor personalizado), rodadas, som, vibração, cartas com imagem (ligado por padrão). Salvar localmente.
- Partida: transição segura de equipe com carta escondida; revelação e início do timer; layout da referência com ilustração, palavra, categoria, equipe ativa, rodada, contador e barra de progresso; ACERTOU/ERROU; passagem para próxima equipe. Mostrar placar em área compacta ou painel acessível sem expor a carta a quem adivinha. Sem anúncios.
- Resultado final: placar ordenado, vencedor/empate, visual comemorativo no padrão do jogo.

## Conteúdo inicial
Meta 100 cartas únicas ilustradas (25 por categoria nas quatro principais), mínimo aceitável para entrega inicial 50 cartas completas com arte individual, incluindo beisebol em Lazer se a quinta categoria for adotada, ou em Ações com o título “Jogar beisebol”. Não incluir cartas incompletas ou placeholders. Selecionar termos populares, adequados à mímica familiar, com dificuldade variada e sem duplicatas de grafia/sinônimos evidentes. Estruturar catálogo extensível com id, categoria, texto e caminho da imagem; conteúdo local, sem depender de internet ou API. Documentar quantidade real por categoria.

## Implementação e qualidade
- Verificar se já existe projeto/repositório. Reaproveitar estrutura existente; se novo, preferir tecnologia simples disponível no ambiente capaz de gerar APK Android (por exemplo Flutter ou Android nativo). Não instalar infraestrutura desnecessária. Não usar PWA como única entrega.
- Funcionar totalmente offline, inclusive imagens e áudio. Sem login, backend, anúncios, compras ou permissões desnecessárias. Interface retrato, responsiva, respeitando áreas seguras. Botões grandes, texto legível, fontes licenciadas empacotadas e animações leves (sorteio, feedback e transição), sem comprometer a fluidez.
- Persistir preferências, equipes e partida em andamento localmente. Tratar bloqueio de tela/retorno do app: calcular tempo restante por prazo real, impedir contagens duplicadas, permitir retomada segura. Manter tela acordada durante turno; testar aviso sonoro com o app em primeiro plano. Confirmar antes de abandonar partida.
- Separar regras de jogo, catálogo e UI. Não inserir placares/valores fixos apenas para imitar screenshots. Não alterar referências aprovadas. Corrigir ortografia na UI sem mudar estilo.
- Testar: duas e quatro equipes, acerto/erro antes e após o tempo, troca de equipe e incremento de rodada, toque duplo, empate, cartas suficientes/insuficientes, ausência de repetição, persistência, funcionamento offline, som e navegação. Executar build e testes disponíveis e, se houver emulador/dispositivo, validar telas e fluxo real.
- Entregar APK instalável (preferencialmente release assinado para testes locais, ou debug se não houver configuração de assinatura; identificar qual), código-fonte, caminho do APK, instruções de instalação e resumo objetivo do que foi testado e limitações. Não afirmar que compilou/testou se não executou. Não publicar na Play Store nesta etapa.

Priorize primeiro o fluxo completo jogável e o visual aprovado; depois acrescente cartas até a meta. Não amplie o escopo para multiplayer online, loja ou monetização. Se faltar algum detalhe secundário, use as decisões deste documento e registre a escolha, sem travar a implementação.
