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
  'memoria_sub': ['Ache os pares', 'Find the pairs', 'Encuentra los pares', 'Trova le coppie', '找出配对'],
  'tabuada': ['Tabuada Ninja', 'Ninja Times Tables', 'Tablas Ninja', 'Tabelline Ninja', '忍者乘法'],
  'tabuada_sub': ['Corte a fruta certa', 'Slice the right fruit', 'Corta la fruta correcta', 'Taglia il frutto giusto', '切中正确的水果'],
  'caca': ['Caça-Palavras', 'Word Search', 'Sopa de Letras', 'Cerca Parole', '找单词'],
  'caca_sub': ['Encontre as palavras', 'Find the words', 'Encuentra las palabras', 'Trova le parole', '找出所有单词'],
  'forca': ['Forca da Flor', 'Flower Hangman', 'Ahorcado de la Flor', 'Impiccato del Fiore', '花朵猜词'],
  'forca_sub': ['Adivinhe a palavra', 'Guess the word', 'Adivina la palabra', 'Indovina la parola', '猜猜这个词'],
  'pintura': ['Estúdio de Pintura', 'Paint Studio', 'Estudio de Pintura', 'Studio di Pittura', '绘画工作室'],
  'pintura_sub': ['Pinte desenhos', 'Color drawings', 'Pinta dibujos', 'Colora i disegni', '给图画涂色'],
  'pula': ['Pula Estrela', 'Star Jump', 'Salta Estrella', 'Salta Stella', '星星跳跳'],
  'pula_sub': ['Suba nas nuvens', 'Climb the clouds', 'Sube por las nubes', 'Sali sulle nuvole', '跳上云朵'],
  'jardim': ['Jardim Encantado', 'Enchanted Garden', 'Jardín Encantado', 'Giardino Incantato', '魔法花园'],
  'jardim_sub': ['20 fases mágicas', '20 magic levels', '20 niveles mágicos', '20 livelli magici', '20个魔法关卡'],

  'velha': ['Jogo da Velha', 'Tic-Tac-Toe', 'Tres en Raya', 'Tris', '井字棋'],
  'velha_sub': ['Faça 3 em linha', 'Get 3 in a row', 'Haz 3 en línea', 'Fai 3 in fila', '三个连成一线'],
  'placar': ['Contador de Pontos', 'Score Keeper', 'Contador de Puntos', 'Segnapunti', '计分板'],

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

  // ----- sobre -----
  'sobre': ['💖 Sobre', '💖 About', '💖 Acerca de', '💖 Info', '💖 关于'],
  'legenda1': ['Julia e o papai', 'Julia and Daddy', 'Julia y papá', 'Julia e papà', 'Julia和爸爸'],
  'legenda2': ['Juntinhos 💕', 'Together 💕', 'Juntitos 💕', 'Insieme 💕', '在一起 💕'],
  'sobre_amor': ['Feito com muito amor para a Julia 💕', 'Made with lots of love for Julia 💕', 'Hecho con mucho amor para Julia 💕', 'Fatto con tanto amore per Julia 💕', '满怀爱意为Julia制作 💕'],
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
  'corrida_sub': ['Alimente os bichinhos', 'Feed the animals', 'Alimenta a los animalitos', 'Dai da mangiare agli animali', '喂小动物'],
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
};
