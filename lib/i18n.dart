import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';

/// Idiomas do app. A ordem das listas em [_t] segue esta ordem.
enum Idioma {
  pt('Português', '🇧🇷'),
  en('English', '🇺🇸'),
  es('Español', '🇪🇸'),
  it('Italiano', '🇮🇹'),
  zh('中文', '🇨🇳');

  final String nome, bandeira;
  const Idioma(this.nome, this.bandeira);
}

class I18n {
  static final atual = ValueNotifier<Idioma>(Idioma.pt);

  /// Escolhe o idioma salvo; na primeira vez, o do celular (ou português).
  static void iniciar(String? salvo) {
    final codigo = salvo ?? ui.PlatformDispatcher.instance.locale.languageCode;
    atual.value = Idioma.values.firstWhere((i) => i.name == codigo, orElse: () => Idioma.pt);
  }
}

Idioma get idioma => I18n.atual.value;

/// Texto traduzido. `{nome}` no texto é trocado pelo valor em [args].
String tr(String chave, [Map<String, Object?> args = const {}]) {
  final l = _t[chave];
  assert(l != null, 'texto sem tradução: $chave');
  var s = l == null ? chave : l[idioma.index];
  args.forEach((k, v) => s = s.replaceAll('{$k}', '$v'));
  return s;
}

/// Todas as chaves (para os testes).
Iterable<String> get chavesTraduzidas => _t.keys;
List<String> traducoesDe(String chave) => _t[chave]!;

const _t = <String, List<String>>{
  // ----- geral -----
  'bom_dia': ['Bom dia', 'Good morning', 'Buenos días', 'Buongiorno', '早上好'],
  'boa_tarde': ['Boa tarde', 'Good afternoon', 'Buenas tardes', 'Buon pomeriggio', '下午好'],
  'boa_noite': ['Boa noite', 'Good evening', 'Buenas noches', 'Buonasera', '晚上好'],
  'convite': ['{s}, Julia! Vamos brincar? 💖', "{s}, Julia! Let's play? 💖", '¡{s}, Julia! ¿Jugamos? 💖', '{s}, Julia! Giochiamo? 💖', '{s}，Julia！一起玩吧？💖'],
  'feito_amor': ['Feito com muito amor 💕', 'Made with lots of love 💕', 'Hecho con mucho amor 💕', 'Fatto con tanto amore 💕', '用满满的爱制作 💕'],
  'novo': ['NOVO!', 'NEW!', '¡NUEVO!', 'NUOVO!', '新！'],
  'jogar_de_novo': ['Jogar de novo', 'Play again', 'Jugar de nuevo', 'Gioca ancora', '再玩一次'],
  'tentar_de_novo': ['Tentar de novo', 'Try again', 'Intentar de nuevo', 'Riprova', '再试一次'],
  'voltar': ['Voltar', 'Back', 'Volver', 'Indietro', '返回'],
  'comecar': ['Começar', 'Start', 'Empezar', 'Inizia', '开始'],
  'escolha_tema': ['Escolha o tema', 'Choose a theme', 'Elige el tema', 'Scegli il tema', '选择主题'],
  'surpresa': ['Surpresa', 'Surprise', 'Sorpresa', 'Sorpresa', '惊喜'],
  'qualquer_tema': ['qualquer tema', 'any theme', 'cualquier tema', 'qualsiasi tema', '随机主题'],
  'nao': ['Não', 'No', 'No', 'No', '不要'],
  'apagar': ['Apagar', 'Erase', 'Borrar', 'Cancella', '擦掉'],

  // ----- jogos (nome e subtítulo) -----
  'memoria': ['Memória Mágica', 'Magic Memory', 'Memoria Mágica', 'Memoria Magica', '魔法记忆'],
  'tabuada': ['Tabuada Ninja', 'Ninja Times Tables', 'Tablas Ninja', 'Tabelline Ninja', '忍者乘法'],
  'caca': ['Caça-Palavras', 'Word Search', 'Sopa de Letras', 'Cerca Parole', '找单词'],
  'forca': ['Forca da Flor', 'Flower Hangman', 'Ahorcado de la Flor', 'Impiccato del Fiore', '花朵猜词'],
  'pintura': ['Estúdio de Pintura', 'Paint Studio', 'Estudio de Pintura', 'Studio di Pittura', '绘画工作室'],
  'pula': ['Pula Estrela', 'Star Jump', 'Salta Estrella', 'Salta Stella', '星星跳跳'],
  'jardim': ['Jardim Encantado', 'Enchanted Garden', 'Jardín Encantado', 'Giardino Incantato', '魔法花园'],

  'velha': ['Jogo da Velha', 'Tic-Tac-Toe', 'Tres en Raya', 'Tris', '井字棋'],
  'quatro': ['Quatro em Linha', 'Four in a Row', 'Cuatro en Línea', 'Quattro in Fila', '四子连线'],
  'lab': ['Labirinto do Gatinho', 'Kitten Maze', 'Laberinto del Gatito', 'Labirinto del Gattino', '小猫迷宫'],
  'pizza': ['Pizzaria da Julia', "Julia's Pizzeria", 'Pizzería de Julia', 'Pizzeria di Julia', 'Julia披萨店'],
  'piano': ['Pianinho Mágico', 'Little Piano', 'Pianito Mágico', 'Pianino Magico', '魔法小钢琴'],
  'placar': ['Contador de Pontos', 'Score Keeper', 'Contador de Puntos', 'Segnapunti', '计分板'],

  // ----- início, missões, níveis e álbum -----
  'grupo_pensar': ['Pensar', 'Think', 'Pensar', 'Pensare', '动脑'],
  'grupo_aprender': ['Aprender', 'Learn', 'Aprender', 'Imparare', '学习'],
  'grupo_criar': ['Criar', 'Create', 'Crear', 'Creare', '创作'],
  'grupo_aventura': ['Aventura', 'Adventure', 'Aventura', 'Avventura', '冒险'],
  'aba_jogos': ['Jogos', 'Games', 'Juegos', 'Giochi', '游戏'],
  'aba_missoes': ['Missões', 'Missions', 'Misiones', 'Missioni', '任务'],
  'aba_album': ['Álbum', 'Album', 'Álbum', 'Album', '贴纸册'],
  'missoes_hoje': ['Missões de hoje', "Today's missions", 'Misiones de hoy', 'Missioni di oggi', '今天的任务'],
  'missao_pronta': ['Pronto! ✅', 'Done! ✅', '¡Listo! ✅', 'Fatto! ✅', '完成！✅'],
  'missoes_bonus': ['Complete as 3 e ganhe mais {n} ⭐', 'Finish all 3 and get {n} more ⭐', 'Completa las 3 y gana {n} ⭐ más', 'Completa tutte e 3 e vinci altre {n} ⭐', '完成3个任务，再得{n}颗⭐'],
  'missoes_fim': ['Missões completas! Amanhã tem mais 💖', 'All missions done! More tomorrow 💖', '¡Misiones completas! Mañana hay más 💖', 'Missioni completate! Domani ce ne sono altre 💖', '任务全部完成！明天还有哦 💖'],
  'missao_memoria': ['Ache {n} pares na memória', 'Find {n} pairs in the memory game', 'Encuentra {n} pares en la memoria', 'Trova {n} coppie nel memory', '在记忆游戏中找到{n}对'],
  'missao_velha': ['Jogue {n} partidas do Jogo da Velha', 'Play {n} rounds of Tic-Tac-Toe', 'Juega {n} partidas de Tres en Raya', 'Gioca {n} partite a Tris', '玩{n}局井字棋'],
  'missao_quatro': ['Jogue {n} partidas de Quatro em Linha', 'Play {n} rounds of Four in a Row', 'Juega {n} partidas de Cuatro en Línea', 'Gioca {n} partite a Quattro in Fila', '玩{n}局四子连线'],
  'missao_lab': ['Termine {n} fase do Labirinto', 'Finish {n} Maze level', 'Termina {n} nivel del Laberinto', 'Finisci {n} livello del Labirinto', '完成{n}关小猫迷宫'],
  'missao_pizza': ['Atenda {n} clientes na Pizzaria', 'Serve {n} customers at the Pizzeria', 'Atiende a {n} clientes en la Pizzería', 'Servi {n} clienti in Pizzeria', '在披萨店招待{n}位客人'],
  'missao_piano': ['Repita {n} melodias no Pianinho', 'Repeat {n} melodies on the Little Piano', 'Repite {n} melodías en el Pianito', 'Ripeti {n} melodie al Pianino', '在小钢琴上重复{n}段旋律'],
  'missao_tabuada': ['Acerte {n} contas', 'Get {n} sums right', 'Acierta {n} cuentas', 'Risolvi {n} calcoli', '答对{n}道题'],
  'missao_caca': ['Ache {n} palavras escondidas', 'Find {n} hidden words', 'Encuentra {n} palabras escondidas', 'Trova {n} parole nascoste', '找到{n}个隐藏的单词'],
  'missao_forca': ['Adivinhe {n} palavras na Forca', 'Guess {n} words in Hangman', 'Adivina {n} palabras en el Ahorcado', "Indovina {n} parole nell'Impiccato", '猜对{n}个单词'],
  'missao_pintura': ['Termine {n} pintura', 'Finish {n} painting', 'Termina {n} dibujo', 'Finisci {n} disegno', '完成{n}幅画'],
  'missao_pula': ['Pegue {n} corações no Pula Estrela', 'Catch {n} hearts in Star Jump', 'Atrapa {n} corazones en Salta Estrella', 'Prendi {n} cuori in Salta Stella', '在星星跳跳中收集{n}颗心'],
  'missao_corrida': ['Termine {n} fase da Corrida', 'Finish {n} level of Fruit Run', 'Termina {n} nivel de la Carrera', 'Finisci {n} livello della Corsa', '完成{n}关水果快跑'],
  'missao_jardim': ['Complete {n} fase do Jardim', 'Complete {n} Garden level', 'Completa {n} nivel del Jardín', 'Completa {n} livello del Giardino', '完成{n}关魔法花园'],
  'subiu_nivel': ['Você subiu de nível!', 'You leveled up!', '¡Subiste de nivel!', 'Sei salita di livello!', '你升级了！'],
  'faltam_nivel': ['⭐ {f} para o nível {n}', '⭐ {f} to level {n}', '⭐ {f} para el nivel {n}', '⭐ {f} per il livello {n}', '再得{f}颗⭐升到{n}级'],
  'nivel_1': ['Sementinha', 'Little Seed', 'Semillita', 'Semino', '小种子'],
  'nivel_2': ['Brotinho', 'Little Sprout', 'Brotecito', 'Germoglio', '小嫩芽'],
  'nivel_3': ['Florzinha', 'Little Flower', 'Florecita', 'Fiorellino', '小花朵'],
  'nivel_4': ['Borboleta', 'Butterfly', 'Mariposa', 'Farfalla', '蝴蝶'],
  'nivel_5': ['Exploradora', 'Explorer', 'Exploradora', 'Esploratrice', '探险家'],
  'nivel_6': ['Artista', 'Artist', 'Artista', 'Artista', '艺术家'],
  'nivel_7': ['Inventora', 'Inventor', 'Inventora', 'Inventrice', '发明家'],
  'nivel_8': ['Campeã', 'Champion', 'Campeona', 'Campionessa', '冠军'],
  'nivel_9': ['Fada das Estrelas', 'Star Fairy', 'Hada de las Estrellas', 'Fata delle Stelle', '星星仙子'],
  'nivel_10': ['Rainha dos Jogos', 'Queen of Games', 'Reina de los Juegos', 'Regina dei Giochi', '游戏女王'],
  'oba': ['Oba! 💖', 'Yay! 💖', '¡Yupi! 💖', 'Evviva! 💖', '太好了！💖'],
  'especiais': ['Especiais', 'Special', 'Especiales', 'Speciali', '特别贴纸'],
  'figurinhas_n': ['{a} de {b} figurinhas', '{a} of {b} stickers', '{a} de {b} cromos', '{a} di {b} figurine', '贴纸 {a}/{b}'],
  'figurinha_nova': ['Figurinha nova!', 'New sticker!', '¡Cromo nuevo!', 'Nuova figurina!', '新贴纸！'],
  'figurinhas_novas': ['Figurinhas novas!', 'New stickers!', '¡Cromos nuevos!', 'Nuove figurine!', '新贴纸！'],
  'fig_memoria': ['Termine o jogo da memória {n}x', 'Finish the memory game {n}x', 'Termina el juego de memoria {n}x', 'Finisci il memory {n}x', '完成记忆游戏{n}次'],
  'fig_velha': ['Jogue {n} partidas do Jogo da Velha', 'Play {n} rounds of Tic-Tac-Toe', 'Juega {n} partidas de Tres en Raya', 'Gioca {n} partite a Tris', '玩{n}局井字棋'],
  'fig_quatro': ['Jogue {n} partidas de Quatro em Linha', 'Play {n} rounds of Four in a Row', 'Juega {n} partidas de Cuatro en Línea', 'Gioca {n} partite a Quattro in Fila', '玩{n}局四子连线'],
  'fig_lab': ['Fases do Labirinto: {n}', 'Maze levels: {n}', 'Niveles del Laberinto: {n}', 'Livelli del Labirinto: {n}', '小猫迷宫关卡：{n}'],
  'fig_pizza': ['Atenda {n} clientes na Pizzaria', 'Serve {n} customers at the Pizzeria', 'Atiende a {n} clientes en la Pizzería', 'Servi {n} clienti in Pizzeria', '在披萨店招待{n}位客人'],
  'fig_piano': ['Músicas tocadas no Pianinho: {n}', 'Songs played on the Little Piano: {n}', 'Canciones tocadas en el Pianito: {n}', 'Canzoni suonate al Pianino: {n}', '小钢琴弹完的歌曲：{n}'],
  'fig_tabuada': ['Acerte {n} contas', 'Get {n} sums right', 'Acierta {n} cuentas', 'Risolvi {n} calcoli', '答对{n}道题'],
  'fig_caca': ['Ache {n} palavras escondidas', 'Find {n} hidden words', 'Encuentra {n} palabras escondidas', 'Trova {n} parole nascoste', '找到{n}个隐藏的单词'],
  'fig_forca': ['Adivinhe {n} palavras na Forca', 'Guess {n} words in Hangman', 'Adivina {n} palabras en el Ahorcado', "Indovina {n} parole nell'Impiccato", '猜对{n}个单词'],
  'fig_pintura': ['Desenhos pintados: {n}', 'Drawings painted: {n}', 'Dibujos pintados: {n}', 'Disegni colorati: {n}', '涂好{n}幅画'],
  'fig_pula': ['Suba até {n} no Pula Estrela', 'Climb to {n} in Star Jump', 'Sube hasta {n} en Salta Estrella', 'Sali fino a {n} in Salta Stella', '在星星跳跳中跳到{n}'],
  'fig_corrida': ['Fases da Corrida: {n}', 'Fruit Run levels: {n}', 'Niveles de la Carrera: {n}', 'Livelli della Corsa: {n}', '水果快跑关卡：{n}'],
  'fig_jardim': ['Fases do Jardim: {n}', 'Garden levels: {n}', 'Niveles del Jardín: {n}', 'Livelli del Giardino: {n}', '魔法花园关卡：{n}'],
  'fig_nivel': ['Chegue ao nível {n}', 'Reach level {n}', 'Llega al nivel {n}', 'Raggiungi il livello {n}', '升到{n}级'],
  'fig_dia': ['Complete as 3 missões de um dia', "Finish all 3 of a day's missions", 'Completa las 3 misiones de un día', 'Completa le 3 missioni di un giorno', '一天内完成3个任务'],
  'fig_missoes': ['Complete {n} missões', 'Complete {n} missions', 'Completa {n} misiones', 'Completa {n} missioni', '完成{n}个任务'],
  'fig_todos': ['Abra os {n} jogos', 'Open all {n} games', 'Abre los {n} juegos', 'Apri tutti e {n} i giochi', '打开全部{n}个游戏'],

  // ----- jogadores e contador de pontos -----
  'jogador_0': ['Papai Zé', 'Daddy Zé', 'Papá Zé', 'Papà Zé', 'Zé爸爸'],
  'jogador_1': ['Filhinha Julia', 'Little Julia', 'Hijita Julia', 'Piccola Julia', '小Julia'],
  'nome_jogador': ['Nome do jogador', 'Player name', 'Nombre del jugador', 'Nome del giocatore', '玩家名字'],
  'salvar': ['Salvar', 'Save', 'Guardar', 'Salva', '保存'],
  'zerar': ['Zerar', 'Reset', 'Reiniciar', 'Azzera', '清零'],
  'zerar_pergunta': ['Zerar os pontos?', 'Reset the score?', '¿Reiniciar los puntos?', 'Azzerare i punti?', '要把分数清零吗？'],

  'novo_jogo': ['Novo jogo', 'New game', 'Juego nuevo', 'Nuova partita', '新比赛'],
  'jogos_salvos': ['Jogos salvos', 'Saved games', 'Juegos guardados', 'Partite salvate', '已保存的比赛'],
  'nome_jogo': ['Nome do jogo', 'Game name', 'Nombre del juego', 'Nome della partita', '比赛名称'],
  'nome_jogo_dica': ['Ex.: No restaurante', 'E.g. At the restaurant', 'Ej.: En el restaurante', 'Es.: Al ristorante', '例如：在餐厅'],
  'sem_nome': ['Jogo sem nome', 'Unnamed game', 'Juego sin nombre', 'Partita senza nome', '未命名比赛'],
  'excluir': ['Excluir', 'Delete', 'Eliminar', 'Elimina', '删除'],
  'excluir_jogo': ['Excluir "{n}"?', 'Delete "{n}"?', '¿Eliminar "{n}"?', 'Eliminare "{n}"?', '要删除“{n}”吗？'],

  // ----- jogo da velha -----
  'velha_contra': ['Quem vai jogar?', "Who's playing?", '¿Quién juega?', 'Chi gioca?', '谁来玩？'],
  'velha_dupla': ['Dois jogadores', 'Two players', 'Dos jugadores', 'Due giocatori', '双人对战'],
  'computador': ['Computador', 'Computer', 'Computadora', 'Computer', '电脑'],
  'voce': ['Você', 'You', 'Tú', 'Tu', '你'],
  'vez_de': ['Vez de: {n}', 'Turn: {n}', 'Turno de: {n}', 'Tocca a: {n}', '轮到：{n}'],
  'velha_empate': ['Deu velha! 🤝', "It's a tie! 🤝", '¡Empate! 🤝', 'Pareggio! 🤝', '平局！🤝'],
  'velha_ganhou': ['Você ganhou! 🎉', 'You won! 🎉', '¡Ganaste! 🎉', 'Hai vinto! 🎉', '你赢了！🎉'],
  'velha_perdeu': ['O computador ganhou 🤖', 'The computer won 🤖', 'Ganó la computadora 🤖', 'Ha vinto il computer 🤖', '电脑赢了 🤖'],
  'velha_venceu': ['{n} ganhou! 🎉', '{n} won! 🎉', '¡Ganó {n}! 🎉', 'Ha vinto {n}! 🎉', '{n}赢了！🎉'],

  // ----- quatro em linha -----
  'quatro_empate': ['Empate! 🤝', "It's a tie! 🤝", '¡Empate! 🤝', 'Pareggio! 🤝', '平局！🤝'],
  'coluna': ['Coluna', 'Column', 'Columna', 'Colonna', '列'],

  // ----- pianinho -----
  'notas': ['Dó Ré Mi Fá Sol Lá Si Dó', 'C D E F G A B C', 'Do Re Mi Fa Sol La Si Do', 'Do Re Mi Fa Sol La Si Do', 'Do Re Mi Fa Sol La Si Do'],
  'piano_pergunta': ['O que vamos tocar?', 'What shall we play?', '¿Qué tocamos?', 'Cosa suoniamo?', '我们弹什么？'],
  'piano_repita': ['Repita a melodia', 'Repeat the melody', 'Repite la melodía', 'Ripeti la melodia', '重复旋律'],
  'piano_repita_sub': ['Ouça e toque igual', 'Listen and play it back', 'Escucha y toca igual', 'Ascolta e suona uguale', '听一听，再照着弹'],
  'piano_recorde': ['Recorde: {n} notas', 'Best: {n} notes', 'Récord: {n} notas', 'Record: {n} note', '纪录：{n}个音'],
  'piano_musicas': ['Toque a música', 'Play a song', 'Toca la canción', 'Suona la canzone', '弹奏歌曲'],
  'piano_musicas_sub': ['As teclas mostram o caminho', 'The keys show the way', 'Las teclas muestran el camino', 'I tasti mostrano la strada', '琴键会告诉你怎么弹'],
  'piano_livre': ['Tocar livre', 'Free play', 'Tocar libre', 'Suona libero', '自由弹奏'],
  'piano_livre_sub': ['Invente a sua música', 'Make up your own song', 'Inventa tu canción', 'Inventa la tua canzone', '创作你自己的歌'],
  'piano_qual': ['Qual música?', 'Which song?', '¿Qué canción?', 'Quale canzone?', '哪首歌？'],
  'piano_ouca': ['Ouça e olhe...', 'Listen and watch...', 'Escucha y mira...', 'Ascolta e guarda...', '仔细听，仔细看……'],
  'piano_de_novo': ['Quase! Ouça de novo', 'So close! Listen again', '¡Casi! Escucha otra vez', 'Quasi! Ascolta ancora', '差一点！再听一次'],
  'piano_notas': ['{n} notas', '{n} notes', '{n} notas', '{n} note', '{n}个音'],
  'piano_sua_vez': ['Sua vez!', 'Your turn!', '¡Te toca!', 'Tocca a te!', '轮到你了！'],
  'piano_repita_n': ['Repita as {n} notas', 'Repeat the {n} notes', 'Repite las {n} notas', 'Ripeti le {n} note', '重复这{n}个音'],
  'piano_siga': ['Siga a tecla que brilha', 'Follow the glowing key', 'Sigue la tecla que brilla', 'Segui il tasto che brilla', '跟着发光的琴键弹'],
  'piano_quase': ['Quase! 🎵', 'So close! 🎵', '¡Casi! 🎵', 'Quasi! 🎵', '差一点！🎵'],
  'piano_repetiu': ['Maior melodia: {n} notas', 'Longest melody: {n} notes', 'Melodía más larga: {n} notas', 'Melodia più lunga: {n} note', '最长旋律：{n}个音'],
  'som_desligado': ['Som desligado. Toque para ligar.', 'Sound is off. Tap to turn it on.', 'Sonido apagado. Toca para activarlo.', 'Audio spento. Tocca per attivarlo.', '声音已关闭，点一下打开。'],
  'musica_brilha': ['Brilha, Brilha, Estrelinha', 'Twinkle, Twinkle, Little Star', 'Estrellita, ¿dónde estás?', 'Brilla, brilla, stellina', '小星星'],
  'musica_alegria': ['Ode à Alegria', 'Ode to Joy', 'Himno a la Alegría', 'Inno alla gioia', '欢乐颂'],
  'musica_jacques': ['Frère Jacques', 'Frère Jacques', 'Martinillo', 'Fra Martino', '两只老虎'],
  'musica_jingle': ['Jingle Bells', 'Jingle Bells', 'Jingle Bells', 'Jingle Bells', '铃儿响叮当'],

  // ----- sobre -----
  'sobre': ['💖 Sobre', '💖 About', '💖 Acerca de', '💖 Info', '💖 关于'],
  'legenda1': ['Julia e o papai', 'Julia and Daddy', 'Julia y papá', 'Julia e papà', 'Julia和爸爸'],
  'legenda2': ['Juntinhos 💕', 'Together 💕', 'Juntitos 💕', 'Insieme 💕', '在一起 💕'],
  'sobre_amor': ['Feito com muito amor para a Julia 💕', 'Made with lots of love for Julia 💕', 'Hecho con mucho amor para Julia 💕', 'Fatto con tanto amore per Julia 💕', '满怀爱意为Julia制作 💕'],
  'privacidade': ['Política de privacidade', 'Privacy policy', 'Política de privacidad', 'Informativa sulla privacy', '隐私政策'],
  'so_adultos': ['Só para adultos', 'Grown-ups only', 'Solo para adultos', 'Solo per adulti', '仅限大人'],
  'so_adultos_sub': ['Vamos abrir um site fora do app. Resolva a conta:', 'This opens a website outside the app. Solve this:', 'Se abrirá un sitio fuera de la app. Resuelve la cuenta:', "Si aprirà un sito fuori dall'app. Risolvi il calcolo:", '即将打开应用外的网站。请先算出答案：'],
  'conta_errada': ['Não é isso. Tente esta outra.', 'Not quite. Try this one.', 'No es eso. Prueba con esta.', 'Non è giusto. Prova questa.', '不对，请试试这一题。'],
  'continuar_adulto': ['Continuar', 'Continue', 'Continuar', 'Continua', '继续'],
  'sem_navegador': ['Não consegui abrir o site', "Couldn't open the website", 'No pude abrir el sitio', 'Impossibile aprire il sito', '无法打开网站'],
  'sobre_priv': [
    'Sem propaganda e sem compras.\nSó contamos, sem saber quem é, quais jogos são abertos.',
    "No ads and no purchases.\nWe only count which games are opened, without knowing who.",
    'Sin anuncios y sin compras.\nSolo contamos qué juegos se abren, sin saber quién.',
    'Niente pubblicità e niente acquisti.\nContiamo solo quali giochi vengono aperti, senza sapere chi.',
    '没有广告，没有内购。\n我们只统计哪些游戏被打开，不知道是谁。',
  ],
  'versao': ['Versão {v}', 'Version {v}', 'Versión {v}', 'Versione {v}', '版本 {v}'],

  // ----- configurações -----
  'config': ['⚙️ Configurações', '⚙️ Settings', '⚙️ Ajustes', '⚙️ Impostazioni', '⚙️ 设置'],
  'idioma': ['Idioma', 'Language', 'Idioma', 'Lingua', '语言'],
  'sons': ['Sons', 'Sounds', 'Sonidos', 'Suoni', '声音'],
  'estat': ['Estatísticas anônimas', 'Anonymous statistics', 'Estadísticas anónimas', 'Statistiche anonime', '匿名统计'],
  'estat_sub': [
    'Conta só quais jogos são abertos, sem nenhum dado pessoal.',
    'Only counts which games are opened, with no personal data.',
    'Solo cuenta qué juegos se abren, sin datos personales.',
    'Conta solo quali giochi vengono aperti, senza dati personali.',
    '只统计打开了哪些游戏，不含任何个人信息。',
  ],

  // ----- memória -----
  'memoria_fim': ['Você conseguiu! 🎉', 'You did it! 🎉', '¡Lo lograste! 🎉', "Ce l'hai fatta! 🎉", '你成功了！🎉'],
  'memoria_fim_msg': ['Achou todos os pares em {n} jogadas.', 'You found all the pairs in {n} moves.', 'Encontraste todos los pares en {n} jugadas.', 'Hai trovato tutte le coppie in {n} mosse.', '你用{n}步找到了所有配对。'],
  'escolha_nivel': ['Escolha o nível', 'Choose the level', 'Elige el nivel', 'Scegli il livello', '选择难度'],
  'facil': ['Fácil', 'Easy', 'Fácil', 'Facile', '简单'],
  'medio': ['Médio', 'Medium', 'Medio', 'Medio', '中等'],
  'dificil': ['Difícil', 'Hard', 'Difícil', 'Difficile', '困难'],
  'n_pares': ['{n} pares', '{n} pairs', '{n} pares', '{n} coppie', '{n}对'],
  'jogadas_n': ['Jogadas: {n}', 'Moves: {n}', 'Jugadas: {n}', 'Mosse: {n}', '步数：{n}'],
  'pares_n': ['Pares: {a}/{b}', 'Pairs: {a}/{b}', 'Pares: {a}/{b}', 'Coppie: {a}/{b}', '配对：{a}/{b}'],

  // ----- tabuada -----
  'muito_bem': ['Muito bem!', 'Well done!', '¡Muy bien!', 'Bravissima!', '太棒了！'],
  'sem_vidas': ['Ops! Acabaram as vidas', 'Oops! Out of lives', '¡Uy! Se acabaron las vidas', 'Ops! Vite finite', '哎呀！生命用完了'],
  'tabuada_msg': ['Você acertou {n} contas. A resposta de {a} × {b} era {r}.', 'You got {n} right. {a} × {b} was {r}.', 'Acertaste {n} cuentas. {a} × {b} era {r}.', 'Hai fatto giusti {n} calcoli. {a} × {b} faceva {r}.', '你答对了{n}题。{a} × {b} 等于 {r}。'],
  'tabuada_ninja': ['Ninja da tabuada! 🥷', 'Times-table ninja! 🥷', '¡Ninja de las tablas! 🥷', 'Ninja delle tabelline! 🥷', '乘法忍者！🥷'],
  'tabuada_ninja_msg': ['Você acertou {n} contas!', 'You got {n} right!', '¡Acertaste {n} cuentas!', 'Hai fatto giusti {n} calcoli!', '你答对了{n}题！'],
  'qual_tabuada': ['Qual tabuada?', 'Which times table?', '¿Qué tabla?', 'Quale tabellina?', '选哪个乘法表？'],
  'tabuada_do': ['Tabuada do {n}', '{n} times table', 'Tabla del {n}', 'Tabellina del {n}', '{n}的乘法'],
  'misturada': ['Misturada', 'Mixed', 'Mezclada', 'Mista', '混合'],
  'todas_juntas': ['todas juntas', 'all together', 'todas juntas', 'tutte insieme', '全部一起'],
  'acertos_n': ['Acertos: {a}/{b}', 'Correct: {a}/{b}', 'Aciertos: {a}/{b}', 'Giusti: {a}/{b}', '答对：{a}/{b}'],

  // ----- temas -----
  'animais': ['Animais', 'Animals', 'Animales', 'Animali', '动物'],
  'frutas': ['Frutas', 'Fruits', 'Frutas', 'Frutta', '水果'],
  'cores': ['Cores', 'Colors', 'Colores', 'Colori', '颜色'],
  'escola': ['Escola', 'School', 'Escuela', 'Scuola', '学校'],
  'casa': ['Casa', 'Home', 'Casa', 'Casa', '家'],

  // ----- caça-palavras -----
  'caca_fim': ['Achou tudo! 🔍', 'Found them all! 🔍', '¡Encontraste todo! 🔍', 'Trovate tutte! 🔍', '全部找到了！🔍'],
  'caca_fim_msg': ['Você encontrou todas as palavras em {m}min {s}s.', 'You found all the words in {m}min {s}s.', 'Encontraste todas las palabras en {m}min {s}s.', 'Hai trovato tutte le parole in {m}min {s}s.', '你用{m}分{s}秒找到了所有单词。'],
  'achadas_n': ['Achadas: {a}/{b}', 'Found: {a}/{b}', 'Encontradas: {a}/{b}', 'Trovate: {a}/{b}', '已找到：{a}/{b}'],
  'caca_dica': [
    'Arraste o dedo sobre a palavra ou toque na primeira e na última letra.',
    'Drag your finger over the word or tap its first and last letters.',
    'Desliza el dedo sobre la palabra o toca la primera y la última letra.',
    "Trascina il dito sulla parola o tocca la prima e l'ultima lettera.",
    '用手指划过单词，或点一下第一个和最后一个字母。',
  ],

  // ----- forca -----
  'acertou': ['Acertou! 🌷', 'You got it! 🌷', '¡Acertaste! 🌷', 'Indovinato! 🌷', '猜对了！🌷'],
  'palavra_era': ['A palavra era {p}.', 'The word was {p}.', 'La palabra era {p}.', 'La parola era {p}.', '这个词是 {p}。'],
  'quase_flor': ['Quase! 🥀', 'So close! 🥀', '¡Casi! 🥀', 'Quasi! 🥀', '差一点！🥀'],
  'palavra_era_outra': ['A palavra era {p}. Vamos tentar outra?', 'The word was {p}. Try another one?', 'La palabra era {p}. ¿Probamos otra?', "La parola era {p}. Proviamo un'altra?", '这个词是 {p}。再试一个吧？'],
  'chances_n': ['Chances: {n}', 'Tries left: {n}', 'Intentos: {n}', 'Tentativi: {n}', '机会：{n}'],
  'dica_t': ['Dica: {t}', 'Hint: {t}', 'Pista: {t}', 'Indizio: {t}', '提示：{t}'],

  // ----- pintura -----
  'desenho_flor': ['Flor', 'Flower', 'Flor', 'Fiore', '花'],
  'desenho_casa': ['Casinha', 'Little house', 'Casita', 'Casetta', '小房子'],
  'desenho_peixe': ['Peixinho', 'Little fish', 'Pececito', 'Pesciolino', '小鱼'],
  'desenho_borboleta': ['Borboleta', 'Butterfly', 'Mariposa', 'Farfalla', '蝴蝶'],
  'faltam_partes': ['Ainda faltam {n} partes para pintar 🖍️', '{n} parts left to color 🖍️', 'Faltan {n} partes por pintar 🖍️', 'Mancano ancora {n} parti da colorare 🖍️', '还有{n}个部分没涂色 🖍️'],
  'que_lindo': ['Que lindo! 🎨', 'How beautiful! 🎨', '¡Qué bonito! 🎨', 'Che bello! 🎨', '真漂亮！🎨'],
  'ganhou_3': ['Você ganhou 3 estrelas pela sua obra de arte!', 'You earned 3 stars for your artwork!', '¡Ganaste 3 estrellas por tu obra de arte!', 'Hai vinto 3 stelle per il tuo capolavoro!', '你的作品赢得了3颗星！'],
  'obra_linda': ['Sua obra de arte ficou maravilhosa!', 'Your artwork looks wonderful!', '¡Tu obra de arte quedó maravillosa!', 'Il tuo capolavoro è meraviglioso!', '你的作品太美了！'],
  'continuar_pintando': ['Continuar pintando', 'Keep painting', 'Seguir pintando', 'Continua a colorare', '继续画画'],
  'apagar_tudo': ['Apagar toda a pintura?', 'Erase the whole painting?', '¿Borrar toda la pintura?', 'Cancellare tutto il disegno?', '要擦掉整幅画吗？'],
  'o_que_pintar': ['O que vamos pintar?', 'What shall we paint?', '¿Qué vamos a pintar?', 'Cosa coloriamo?', '我们画什么？'],
  'terminei': ['✅ Terminei!', '✅ Done!', '✅ ¡Terminé!', '✅ Finito!', '✅ 画好了！'],

  // ----- pula estrela -----
  'novo_recorde': ['Novo recorde! 🏆', 'New record! 🏆', '¡Nuevo récord! 🏆', 'Nuovo record! 🏆', '新纪录！🏆'],
  'muito_bem_estrela': ['Muito bem! ⭐', 'Well done! ⭐', '¡Muy bien! ⭐', 'Bravissima! ⭐', '太棒了！⭐'],
  'caiu': ['Ops, caiu!', 'Oops, you fell!', '¡Uy, te caíste!', 'Ops, sei caduta!', '哎呀，掉下去了！'],
  'pula_msg': ['Você subiu {a} e pegou {c} corações.', 'You climbed {a} and caught {c} hearts.', 'Subiste {a} y atrapaste {c} corazones.', 'Sei salita di {a} e hai preso {c} cuori.', '你爬了{a}，收集了{c}颗爱心。'],
  'altura_n': ['Altura: {n}', 'Height: {n}', 'Altura: {n}', 'Altezza: {n}', '高度：{n}'],
  'pula_instr': [
    'Toque no lado esquerdo ou direito da tela para mover a estrelinha. Pegue os corações!',
    'Tap the left or right side of the screen to move the little star. Catch the hearts!',
    'Toca el lado izquierdo o derecho de la pantalla para mover la estrellita. ¡Atrapa los corazones!',
    'Tocca il lato sinistro o destro dello schermo per muovere la stellina. Prendi i cuori!',
    '点屏幕左边或右边来移动小星星。收集爱心吧！',
  ],

  // ----- jardim -----
  'fase_completa': ['Fase {n} completa! 🌸', 'Level {n} complete! 🌸', '¡Nivel {n} completado! 🌸', 'Livello {n} completato! 🌸', '第{n}关完成！🌸'],
  'sobrou_1': ['Sobrou 1 jogada.', '1 move left.', 'Te sobró 1 jugada.', 'È avanzata 1 mossa.', '还剩1步。'],
  'sobraram_n': ['Sobraram {n} jogadas.', '{n} moves left.', 'Te sobraron {n} jugadas.', 'Sono avanzate {n} mosse.', '还剩{n}步。'],
  'proxima_fase': ['Próxima fase', 'Next level', 'Siguiente nivel', 'Livello successivo', '下一关'],
  'quase_broto': ['Quase! 🌱', 'So close! 🌱', '¡Casi! 🌱', 'Quasi! 🌱', '差一点！🌱'],
  'jogadas_acabaram': ['As jogadas acabaram.\nVamos tentar de novo?', "You're out of moves.\nTry again?", 'Se acabaron las jugadas.\n¿Lo intentamos de nuevo?', 'Le mosse sono finite.\nRiproviamo?', '步数用完了。\n再试一次吧？'],
  'fase_n': ['🌻 Fase {n}', '🌻 Level {n}', '🌻 Nivel {n}', '🌻 Livello {n}', '🌻 第{n}关'],
  'jogadas': ['jogadas', 'moves', 'jugadas', 'mosse', '步数'],
  'pontos_n': ['{n} pontos', '{n} points', '{n} puntos', '{n} punti', '{n}分'],
  'arraste_peca': ['Arraste uma peça para trocar de lugar', 'Drag a piece to swap it', 'Arrastra una pieza para cambiarla de lugar', 'Trascina un pezzo per scambiarlo', '拖动一块来交换位置'],
  'estrelas_jardim': ['⭐ {a} de {b} estrelas do jardim', '⭐ {a} of {b} garden stars', '⭐ {a} de {b} estrellas del jardín', '⭐ {a} di {b} stelle del giardino', '⭐ 花园星星 {a}/{b}'],
  'termine_fase': ['Termine a fase {n} primeiro 🌱', 'Finish level {n} first 🌱', 'Termina primero el nivel {n} 🌱', 'Completa prima il livello {n} 🌱', '先完成第{n}关 🌱'],
  'mundo1': ['Canteiro de Flores', 'Flower Bed', 'Cantero de Flores', 'Aiuola Fiorita', '花坛'],
  'mundo2': ['Pomar Encantado', 'Enchanted Orchard', 'Huerto Encantado', 'Frutteto Incantato', '魔法果园'],
  'mundo3': ['Jardim de Cristal', 'Crystal Garden', 'Jardín de Cristal', 'Giardino di Cristallo', '水晶花园'],

  // ----- corrida das frutas -----
  'corrida': ['Corrida das Frutas', 'Fruit Run', 'Carrera de Frutas', 'Corsa della Frutta', '水果快跑'],
  'corrida_mundo1': ['Fazenda', 'Farm', 'Granja', 'Fattoria', '农场'],
  'corrida_mundo2': ['Floresta', 'Forest', 'Bosque', 'Foresta', '森林'],
  'corrida_mundo3': ['Praia', 'Beach', 'Playa', 'Spiaggia', '海滩'],
  'arraste_lados': ['👆 Arraste para os lados', '👆 Drag left and right', '👆 Arrastra hacia los lados', '👆 Trascina ai lati', '👆 左右拖动'],
  'bocao_comeu': ['O Bocão comeu {n}! 🐘', 'Big Mouth ate {n}! 🐘', '¡Bocazas se comió {n}! 🐘', 'Boccone ne ha mangiati {n}! 🐘', '大嘴象吃了{n}个！🐘'],
  'ganhou_moedas': ['Você ganhou 🪙 {n} moedas', 'You won 🪙 {n} coins', 'Ganaste 🪙 {n} monedas', 'Hai vinto 🪙 {n} monete', '你得到了🪙 {n}枚金币'],
  'fase_corrida_n': ['🍅 Fase {n}', '🍅 Level {n}', '🍅 Nivel {n}', '🍅 Livello {n}', '🍅 第{n}关'],
  'estrelas_corrida': ['⭐ {a} de {b}', '⭐ {a} of {b}', '⭐ {a} de {b}', '⭐ {a} di {b}', '⭐ {a}/{b}'],
  'loja': ['Loja', 'Shop', 'Tienda', 'Negozio', '商店'],
  'loja_dica': ['Use as moedas das corridas para frutas que enchem mais a barriga.', 'Use your run coins for fruits that fill tummies more.', 'Usa las monedas de las carreras para frutas que llenan más la barriga.', 'Usa le monete delle corse per frutti che riempiono di più la pancia.', '用跑步赚的金币买更能填饱肚子的水果。'],
  'fruta_tomate': ['Tomate', 'Tomato', 'Tomate', 'Pomodoro', '番茄'],
  'fruta_banana': ['Banana', 'Banana', 'Plátano', 'Banana', '香蕉'],
  'fruta_melancia': ['Melancia', 'Watermelon', 'Sandía', 'Anguria', '西瓜'],
  'fruta_vale': ['Enche {n} na barriga', 'Fills {n} in the tummy', 'Llena {n} en la barriga', 'Riempie {n} nella pancia', '能填饱{n}格肚子'],
  'cesta': ['Cesta maior', 'Bigger basket', 'Cesta más grande', 'Cesto più grande', '更大的篮子'],
  'cesta_sub': ['Começa com {n} frutas', 'Start with {n} fruits', 'Empiezas con {n} frutas', 'Inizi con {n} frutti', '开局有{n}个水果'],
  'cesta_max': ['Máximo!', 'Max!', '¡Máximo!', 'Massimo!', '已满级！'],
  'usando': ['Usando', 'In use', 'Usando', 'In uso', '使用中'],
  'usar': ['Usar', 'Use', 'Usar', 'Usa', '使用'],
  'faltam_moedas': ['Faltam 🪙 {n} moedas', 'You need 🪙 {n} more coins', 'Faltan 🪙 {n} monedas', 'Mancano 🪙 {n} monete', '还差🪙 {n}枚金币'],
  'compre_antes': ['Compre {f} antes', 'Buy {f} first', 'Compra {f} primero', 'Compra prima {f}', '先买{f}'],

  // ----- labirinto do gatinho -----
  'lab_mundo1': ['Quintal', 'Backyard', 'Patio', 'Cortile', '后院'],
  'lab_mundo2': ['Telhados', 'Rooftops', 'Tejados', 'Tetti', '屋顶'],
  'lab_mundo3': ['Floresta', 'Forest', 'Bosque', 'Foresta', '森林'],
  'lab_fase_n': ['🐱 Fase {n}', '🐱 Level {n}', '🐱 Nivel {n}', '🐱 Livello {n}', '🐱 第{n}关'],
  'lab_ajuda': ['Arraste o gatinho até a mamãe.', 'Drag the kitten to its mommy.', 'Arrastra al gatito hasta su mamá.', 'Trascina il gattino dalla mamma.', '把小猫拖到妈妈身边。'],
  'lab_ajuda_peixe': ['Pegue os peixinhos no caminho até a mamãe.', 'Grab the fish on the way to mommy.', 'Recoge los pececitos camino a mamá.', 'Prendi i pesciolini andando dalla mamma.', '去找妈妈的路上，把小鱼都捡起来。'],
  'lab_ajuda_chave': ['A chave abre a porta que tem o mesmo desenho.', 'A key opens the door with the same picture.', 'La llave abre la puerta con el mismo dibujo.', 'La chiave apre la porta con lo stesso disegno.', '钥匙能打开图案相同的门。'],
  'lab_ajuda_botao': ['Pise no botão para abrir o portão com o mesmo desenho.', 'Step on a button to open the gate with the same picture.', 'Pisa el botón para abrir el portón con el mismo dibujo.', 'Calpesta il pulsante per aprire il cancello con lo stesso disegno.', '踩下按钮，打开图案相同的栅栏门。'],
  'lab_dica': ['Dica', 'Hint', 'Pista', 'Aiuto', '提示'],
  'lab_recomecar': ['Recomeçar', 'Restart', 'Reiniciar', 'Ricomincia', '重来'],
  'lab_chegou': ['Achou a mamãe! 🐾', 'Found mommy! 🐾', '¡Encontró a mamá! 🐾', 'Ha trovato la mamma! 🐾', '找到妈妈啦！🐾'],
  'lab_falta_peixe': ['Pegue todos os peixes para ganhar 2 estrelas.', 'Get all the fish to win 2 stars.', 'Recoge todos los peces para ganar 2 estrellas.', 'Prendi tutti i pesci per vincere 2 stelle.', '捡到所有小鱼可得2颗星。'],
  'lab_menos_passos': ['Faça em até {n} passos para ganhar 3 estrelas.', 'Do it in {n} steps or fewer to win 3 stars.', 'Hazlo en {n} pasos o menos para ganar 3 estrellas.', 'Fallo in {n} passi al massimo per vincere 3 stelle.', '{n}步以内完成可得3颗星。'],
  'lab_passos_n': ['Todos os peixes em {n} passos!', 'All the fish in {n} steps!', '¡Todos los peces en {n} pasos!', 'Tutti i pesci in {n} passi!', '{n}步就捡到了所有小鱼！'],

  // ----- pizzaria -----
  'pizza_escolha': ['Quem vai cozinhar hoje?', "Who's cooking today?", '¿Quién cocina hoy?', 'Chi cucina oggi?', '今天谁来做披萨？'],
  'pizza_aprendiz': ['Aprendiz', 'Beginner', 'Aprendiz', 'Apprendista', '学徒'],
  'pizza_aprendiz_sub': ['Metades e quartos', 'Halves and quarters', 'Mitades y cuartos', 'Metà e quarti', '二分之一和四分之一'],
  'pizza_cozinheira': ['Cozinheira', 'Cook', 'Cocinera', 'Cuoca', '厨师'],
  'pizza_cozinheira_sub': ['Oitavos e troco até 10', 'Eighths and change up to 10', 'Octavos y cambio hasta 10', 'Ottavi e resto fino a 10', '八分之一和10以内找零'],
  'pizza_chef': ['Chef', 'Chef', 'Chef', 'Chef', '大厨'],
  'pizza_chef_sub': ['Frações iguais e troco até 50', 'Equal fractions and change up to 50', 'Fracciones iguales y cambio hasta 50', 'Frazioni uguali e resto fino a 50', '相等的分数和50以内找零'],
  'pizza_cliente_n': ['Cliente {a} de {b}', 'Customer {a} of {b}', 'Cliente {a} de {b}', 'Cliente {a} di {b}', '第{a}/{b}位客人'],
  'pizza_quero': ['Quero uma pizza com:', 'I want a pizza with:', 'Quiero una pizza con:', 'Vorrei una pizza con:', '我想要的披萨：'],
  'pizza_ajuda': ['Quase! O aro mostra o meu pedido:', 'Almost! The ring shows my order:', '¡Casi! El aro muestra mi pedido:', 'Quasi! Il bordo mostra il mio ordine:', '差一点！外圈就是我点的：'],
  'pizza_falta': ['Ainda tem fatia vazia 🍕', 'A slice is still empty 🍕', 'Aún hay una porción vacía 🍕', 'C’è ancora una fetta vuota 🍕', '还有空着的披萨片 🍕'],
  'pizza_servir': ['Servir', 'Serve', 'Servir', 'Servi', '上菜'],
  'pizza_conta': ['A pizza custa {a} moedas e eu paguei {b}. Quanto é o troco?', 'The pizza costs {a} coins and I paid {b}. How much change?', 'La pizza cuesta {a} monedas y pagué {b}. ¿Cuánto es el cambio?', 'La pizza costa {a} monete e ho pagato {b}. Quanto è il resto?', '披萨{a}个金币，我付了{b}个。应该找多少？'],
  'pizza_ajuda_troco': ['Quase! De {a} até {b} faltam {n}. O troco é {n}.', 'Almost! From {a} to {b} is {n} more. The change is {n}.', '¡Casi! De {a} a {b} faltan {n}. El cambio es {n}.', 'Quasi! Da {a} a {b} mancano {n}. Il resto è {n}.', '差一点！从{a}到{b}还差{n}，要找{n}个。'],
  'pizza_dar_troco': ['Dar o troco', 'Give change', 'Dar el cambio', 'Dai il resto', '找零'],
  'pizza_troco_soma': ['Troco: {n}', 'Change: {n}', 'Cambio: {n}', 'Resto: {n}', '找零：{n}'],
  'pizza_toque_moedas': ['Toque nas moedas aqui embaixo', 'Tap the coins below', 'Toca las monedas de abajo', 'Tocca le monete qui sotto', '点下面的硬币'],
  'pizza_tirar': ['Toque numa moeda para tirar', 'Tap a coin to take it back', 'Toca una moneda para quitarla', 'Tocca una moneta per toglierla', '点硬币可以拿回'],
  'pizza_obrigado': ['Que delícia! Obrigado! 😋', 'Yummy! Thank you! 😋', '¡Qué rico! ¡Gracias! 😋', 'Che buona! Grazie! 😋', '真好吃！谢谢！😋'],
  'pizza_fim': ['Todos bem alimentados! 🍕', 'Everyone is well fed! 🍕', '¡Todos bien comidos! 🍕', 'Tutti sazi e felici! 🍕', '大家都吃饱啦！🍕'],
  'pizza_primeira': ['De primeira: {a} de {b}', 'Right first time: {a} of {b}', 'A la primera: {a} de {b}', 'Al primo colpo: {a} su {b}', '一次就对：{a}/{b}'],
  'ing_queijo': ['Queijo', 'Cheese', 'Queso', 'Formaggio', '奶酪'],
  'ing_tomate': ['Tomate', 'Tomato', 'Tomate', 'Pomodoro', '番茄'],
  'ing_azeitona': ['Azeitona', 'Olive', 'Aceituna', 'Oliva', '橄榄'],
  'ing_cogumelo': ['Cogumelo', 'Mushroom', 'Champiñón', 'Fungo', '蘑菇'],
  'fr_1_2': ['metade', 'one half', 'la mitad', 'metà', '二分之一'],
  'fr_1_4': ['um quarto', 'one quarter', 'un cuarto', 'un quarto', '四分之一'],
  'fr_2_4': ['dois quartos', 'two quarters', 'dos cuartos', 'due quarti', '四分之二'],
  'fr_3_4': ['três quartos', 'three quarters', 'tres cuartos', 'tre quarti', '四分之三'],
  'fr_1_8': ['um oitavo', 'one eighth', 'un octavo', 'un ottavo', '八分之一'],
  'fr_2_8': ['dois oitavos', 'two eighths', 'dos octavos', 'due ottavi', '八分之二'],
  'fr_3_8': ['três oitavos', 'three eighths', 'tres octavos', 'tre ottavi', '八分之三'],
  'fr_4_8': ['quatro oitavos', 'four eighths', 'cuatro octavos', 'quattro ottavi', '八分之四'],
  'fr_5_8': ['cinco oitavos', 'five eighths', 'cinco octavos', 'cinque ottavi', '八分之五'],
  'fr_6_8': ['seis oitavos', 'six eighths', 'seis octavos', 'sei ottavi', '八分之六'],
  'fr_7_8': ['sete oitavos', 'seven eighths', 'siete octavos', 'sette ottavi', '八分之七'],
};
