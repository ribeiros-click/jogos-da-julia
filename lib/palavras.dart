import 'common.dart' show semAcento;
import 'i18n.dart';

/// Palavras dos jogos de letras. Cada linha é uma ideia: o desenho e a palavra
/// nos idiomas, na ordem de [Idioma]. Em chinês a palavra é o pinyin (sem tons)
/// e, depois de `|`, os caracteres.

const iconesTemas = {'animais': '🐾', 'frutas': '🍓', 'cores': '🎨', 'escola': '✏️', 'casa': '🏠'};

/// Parte que se joga (letras) e parte extra (caracteres chineses), se houver.
String palavraBase(String p) => p.split('|').first;
String? palavraExtra(String p) => p.contains('|') ? p.split('|')[1] : null;

/// Como mostrar a palavra completa: "PINGGUO (苹果)".
String palavraMostrada(String p) {
  final e = palavraExtra(p);
  return e == null ? p : '${palavraBase(p)} ($e)';
}

/// A palavra só com letras de A a Z, como fica na grade e no teclado.
String palavraSimples(String p) => semAcento(palavraBase(p));

/// Caça-palavras: no máximo 9 letras. A lista mostra os acentos; a grade, não.
const maxLetrasCaca = 9;
Map<String, List<String>> get temasCaca => {
      for (final e in _palavras.entries)
        e.key: [for (final p in e.value) if (palavraBase(p.$2[idioma.index]).length <= maxLetrasCaca) p.$2[idioma.index]],
    };

/// Forca: só palavras com desenho, que serve de pista.
Map<String, Map<String, String>> get temasForca => {
      for (final e in _palavras.entries)
        if (e.value.any((p) => p.$1.isNotEmpty))
          e.key: {for (final p in e.value) if (p.$1.isNotEmpty) p.$2[idioma.index]: p.$1},
    };

/// Letras usadas para completar a grade do caça-palavras.
String get letrasDeEnchimento => switch (idioma) {
      Idioma.pt => 'ABCDEFGHIJLMNOPRSTUVXZ',
      Idioma.en => 'ABCDEFGHIJKLMNOPRSTUVWY',
      Idioma.es => 'ABCDEFGHIJLMNOPRSTUVYZ',
      Idioma.it => 'ABCDEFGHILMNOPRSTUVZ',
      Idioma.zh => 'ABCDEFGHIJKLMNOPQRSTUWXYZ',
    };

const _palavras = <String, List<(String, List<String>)>>{
  'animais': [
    ('🐱', ['GATO', 'CAT', 'GATO', 'GATTO', 'XIAOMAO|小猫']),
    ('🐶', ['CACHORRO', 'DOG', 'PERRO', 'CANE', 'XIAOGOU|小狗']),
    ('🦆', ['PATO', 'DUCK', 'PATO', 'ANATRA', 'YAZI|鸭子']),
    ('🦁', ['LEÃO', 'LION', 'LEÓN', 'LEONE', 'SHIZI|狮子']),
    ('🐻', ['URSO', 'BEAR', 'OSO', 'ORSO', 'GOUXIONG|狗熊']),
    ('🦓', ['ZEBRA', 'ZEBRA', 'CEBRA', 'ZEBRA', 'BANMA|斑马']),
    ('🐰', ['COELHO', 'RABBIT', 'CONEJO', 'CONIGLIO', 'TUZI|兔子']),
    ('🐵', ['MACACO', 'MONKEY', 'MONO', 'SCIMMIA', 'HOUZI|猴子']),
    ('🦒', ['GIRAFA', 'GIRAFFE', 'JIRAFA', 'GIRAFFA', 'CHANGJINGLU|长颈鹿']),
    ('🐸', ['SAPO', 'FROG', 'RANA', 'RANA', 'QINGWA|青蛙']),
    ('🐯', ['TIGRE', 'TIGER', 'TIGRE', 'TIGRE', 'LAOHU|老虎']),
    ('🐘', ['ELEFANTE', 'ELEPHANT', 'ELEFANTE', 'ELEFANTE', 'DAXIANG|大象']),
    ('🦋', ['BORBOLETA', 'BUTTERFLY', 'MARIPOSA', 'FARFALLA', 'HUDIE|蝴蝶']),
    ('🐢', ['TARTARUGA', 'TURTLE', 'TORTUGA', 'TARTARUGA', 'WUGUI|乌龟']),
    ('🐴', ['CAVALO', 'HORSE', 'CABALLO', 'CAVALLO', 'XIAOMA|小马']),
    ('🐧', ['PINGUIM', 'PENGUIN', 'PINGÜINO', 'PINGUINO', 'QIE|企鹅']),
    ('🐊', ['JACARÉ', 'ALLIGATOR', 'COCODRILO', 'COCCODRILLO', 'EYU|鳄鱼']),
    ('🦉', ['CORUJA', 'OWL', 'BÚHO', 'GUFO', 'MAOTOUYING|猫头鹰']),
    ('🐬', ['GOLFINHO', 'DOLPHIN', 'DELFÍN', 'DELFINO', 'HAITUN|海豚']),
    ('🦜', ['PAPAGAIO', 'PARROT', 'LORO', 'PAPPAGALLO', 'YINGWU|鹦鹉']),
    ('🐼', ['PANDA', 'PANDA', 'PANDA', 'PANDA', 'XIONGMAO|熊猫']),
    ('🐮', ['VACA', 'COW', 'VACA', 'MUCCA', 'NAINIU|奶牛']),
    ('🐷', ['PORCO', 'PIG', 'CERDO', 'MAIALE', 'XIAOZHU|小猪']),
    ('🐔', ['GALINHA', 'CHICKEN', 'GALLINA', 'GALLINA', 'MUJI|母鸡']),
    ('🐟', ['PEIXE', 'FISH', 'PEZ', 'PESCE', 'XIAOYU|小鱼']),
    ('🐑', ['OVELHA', 'SHEEP', 'OVEJA', 'PECORA', 'MIANYANG|绵羊']),
    ('🐝', ['ABELHA', 'BEE', 'ABEJA', 'APE', 'MIFENG|蜜蜂']),
    ('🦊', ['RAPOSA', 'FOX', 'ZORRO', 'VOLPE', 'HULI|狐狸']),
  ],
  'frutas': [
    ('🍎', ['MAÇÃ', 'APPLE', 'MANZANA', 'MELA', 'PINGGUO|苹果']),
    ('🍌', ['BANANA', 'BANANA', 'PLÁTANO', 'BANANA', 'XIANGJIAO|香蕉']),
    ('🍇', ['UVA', 'GRAPE', 'UVA', 'UVA', 'PUTAO|葡萄']),
    ('🍓', ['MORANGO', 'STRAWBERRY', 'FRESA', 'FRAGOLA', 'CAOMEI|草莓']),
    ('🍉', ['MELANCIA', 'WATERMELON', 'SANDÍA', 'ANGURIA', 'XIGUA|西瓜']),
    ('🍍', ['ABACAXI', 'PINEAPPLE', 'PIÑA', 'ANANAS', 'BOLUO|菠萝']),
    ('🍐', ['PERA', 'PEAR', 'PERA', 'PERA', 'LIZI|梨子']),
    ('🍋', ['LIMÃO', 'LEMON', 'LIMÓN', 'LIMONE', 'NINGMENG|柠檬']),
    ('🍊', ['LARANJA', 'ORANGE', 'NARANJA', 'ARANCIA', 'JUZI|橘子']),
    ('🍑', ['PÊSSEGO', 'PEACH', 'MELOCOTÓN', 'PESCA', 'TAOZI|桃子']),
    ('🍒', ['CEREJA', 'CHERRY', 'CEREZA', 'CILIEGIA', 'YINGTAO|樱桃']),
    ('🥭', ['MANGA', 'MANGO', 'MANGO', 'MANGO', 'MANGGUO|芒果']),
    ('🥝', ['KIWI', 'KIWI', 'KIWI', 'KIWI', 'MIHOUTAO|猕猴桃']),
    ('🍈', ['MELÃO', 'MELON', 'MELÓN', 'MELONE', 'HAMIGUA|哈密瓜']),
    ('🥥', ['COCO', 'COCONUT', 'COCO', 'COCCO', 'YEZI|椰子']),
    ('🥑', ['ABACATE', 'AVOCADO', 'AGUACATE', 'AVOCADO', 'NIUYOUGUO|牛油果']),
    ('🍅', ['TOMATE', 'TOMATO', 'TOMATE', 'POMODORO', 'FANQIE|番茄']),
    ('', ['GOIABA', 'GUAVA', 'GUAYABA', 'GUAVA', 'FANSHILIU|番石榴']),
    ('', ['CAQUI', 'PERSIMMON', 'CAQUI', 'CACHI', 'SHIZI|柿子']),
    ('', ['FIGO', 'FIG', 'HIGO', 'FICO', 'WUHUAGUO|无花果']),
    ('', ['AMEIXA', 'PLUM', 'CIRUELA', 'PRUGNA', 'MEIZI|梅子']),
    ('', ['MAMÃO', 'PAPAYA', 'PAPAYA', 'PAPAYA', 'MUGUA|木瓜']),
    ('', ['MARACUJÁ', 'PASSIONFRUIT', 'MARACUYÁ', 'MARACUJA', 'BAIXIANGGUO|百香果']),
    ('', ['LIMA', 'LIME', 'LIMA', 'LIME', 'QINGNING|青柠']),
    ('', ['AMORA', 'BLACKBERRY', 'MORA', 'MORA', 'HEIMEI|黑莓']),
    ('', ['ROMÃ', 'POMEGRANATE', 'GRANADA', 'MELAGRANA', 'SHILIU|石榴']),
    ('', ['MIRTILO', 'BLUEBERRY', 'ARÁNDANO', 'MIRTILLO', 'LANMEI|蓝莓']),
    ('', ['LICHIA', 'LYCHEE', 'LICHI', 'LITCHI', 'LIZHI|荔枝']),
  ],
  'cores': [
    ('', ['AZUL', 'BLUE', 'AZUL', 'BLU', 'LANSE|蓝色']),
    ('', ['ROSA', 'PINK', 'ROSA', 'ROSA', 'FENSE|粉色']),
    ('', ['VERDE', 'GREEN', 'VERDE', 'VERDE', 'LVSE|绿色']),
    ('', ['ROXO', 'PURPLE', 'MORADO', 'VIOLA', 'ZISE|紫色']),
    ('', ['AMARELO', 'YELLOW', 'AMARILLO', 'GIALLO', 'HUANGSE|黄色']),
    ('', ['BRANCO', 'WHITE', 'BLANCO', 'BIANCO', 'BAISE|白色']),
    ('', ['PRETO', 'BLACK', 'NEGRO', 'NERO', 'HEISE|黑色']),
    ('', ['LARANJA', 'ORANGE', 'NARANJA', 'ARANCIONE', 'CHENGSE|橙色']),
    ('', ['CINZA', 'GRAY', 'GRIS', 'GRIGIO', 'HUISE|灰色']),
    ('', ['VERMELHO', 'RED', 'ROJO', 'ROSSO', 'HONGSE|红色']),
    ('', ['MARROM', 'BROWN', 'MARRÓN', 'MARRONE', 'ZONGSE|棕色']),
    ('', ['LILÁS', 'LILAC', 'LILA', 'LILLA', 'QIANZI|浅紫']),
    ('', ['BEGE', 'BEIGE', 'BEIGE', 'BEIGE', 'MISE|米色']),
    ('', ['DOURADO', 'GOLD', 'DORADO', 'ORO', 'JINSE|金色']),
    ('', ['PRATA', 'SILVER', 'PLATEADO', 'ARGENTO', 'YINSE|银色']),
    ('', ['VIOLETA', 'VIOLET', 'VIOLETA', 'GLICINE', 'SHENZI|深紫']),
    ('', ['TURQUESA', 'TURQUOISE', 'TURQUESA', 'TURCHESE', 'QINGSE|青色']),
    ('', ['CREME', 'CREAM', 'CREMA', 'CREMA', 'MIBAI|米白']),
    ('', ['CORAL', 'CORAL', 'CORAL', 'CORALLO', 'SHANHU|珊瑚']),
    ('', ['MAGENTA', 'MAGENTA', 'MAGENTA', 'MAGENTA', 'MEIHONG|玫红']),
    ('', ['VINHO', 'MAROON', 'GRANATE', 'BORDEAUX', 'JIUHONG|酒红']),
    ('', ['CELESTE', 'NAVY', 'CELESTE', 'CELESTE', 'TIANLAN|天蓝']),
    ('', ['ANIL', 'TEAL', 'AÑIL', 'AZZURRO', 'SHENLAN|深蓝']),
  ],
  'escola': [
    ('✏️', ['LÁPIS', 'PENCIL', 'LÁPIZ', 'MATITA', 'QIANBI|铅笔']),
    ('📖', ['LIVRO', 'BOOK', 'LIBRO', 'LIBRO', 'SHUBEN|书本']),
    ('🎒', ['MOCHILA', 'BACKPACK', 'MOCHILA', 'ZAINO', 'SHUBAO|书包']),
    ('📓', ['CADERNO', 'NOTEBOOK', 'CUADERNO', 'QUADERNO', 'BENZI|本子']),
    ('🏫', ['ESCOLA', 'SCHOOL', 'ESCUELA', 'SCUOLA', 'XUEXIAO|学校']),
    ('📏', ['RÉGUA', 'RULER', 'REGLA', 'RIGHELLO', 'CHIZI|尺子']),
    ('✂️', ['TESOURA', 'SCISSORS', 'TIJERAS', 'FORBICI', 'JIANDAO|剪刀']),
    ('🖍️', ['GIZ', 'CRAYON', 'CRAYÓN', 'PASTELLO', 'LABI|蜡笔']),
    ('👩‍🏫', ['PROFESSORA', 'TEACHER', 'PROFESORA', 'MAESTRA', 'LAOSHI|老师']),
    ('💻', ['COMPUTADOR', 'COMPUTER', 'ORDENADOR', 'COMPUTER', 'DIANNAO|电脑']),
    ('🖌️', ['PINCEL', 'BRUSH', 'PINCEL', 'PENNELLO', 'HUABI|画笔']),
    ('🎨', ['TINTA', 'PAINT', 'PINTURA', 'TEMPERA', 'YANLIAO|颜料']),
    ('🖊️', ['CANETA', 'PEN', 'BOLÍGRAFO', 'PENNA', 'GANGBI|钢笔']),
    ('🗺️', ['MAPA', 'MAP', 'MAPA', 'MAPPA', 'DITU|地图']),
    ('🌍', ['GLOBO', 'GLOBE', 'GLOBO', 'MAPPAMONDO', 'DIQIUYI|地球仪']),
    ('🔔', ['SINO', 'BELL', 'CAMPANA', 'CAMPANA', 'LINGDANG|铃铛']),
    ('📚', ['BIBLIOTECA', 'LIBRARY', 'BIBLIOTECA', 'BIBLIOTECA', 'TUSHUGUAN|图书馆']),
    ('📅', ['CALENDÁRIO', 'CALENDAR', 'CALENDARIO', 'CALENDARIO', 'RILI|日历']),
    ('🔢', ['NÚMEROS', 'NUMBERS', 'NÚMEROS', 'NUMERI', 'SHUZI|数字']),
    ('🔤', ['LETRAS', 'LETTERS', 'LETRAS', 'LETTERE', 'ZIMU|字母']),
    ('🎵', ['MÚSICA', 'MUSIC', 'MÚSICA', 'MUSICA', 'YINYUE|音乐']),
    ('⚽', ['BOLA', 'BALL', 'PELOTA', 'PALLA', 'PIQIU|皮球']),
    ('', ['BORRACHA', 'ERASER', 'BORRADOR', 'GOMMA', 'XIANGPI|橡皮']),
    ('', ['COLA', 'GLUE', 'PEGAMENTO', 'COLLA', 'JIAOSHUI|胶水']),
    ('', ['ESTOJO', 'FOLDER', 'ESTUCHE', 'ASTUCCIO', 'BIHE|笔盒']),
    ('', ['APONTADOR', 'SHARPENER', 'RECREO', 'TEMPERINO', 'KEBEN|课本']),
    ('', ['LOUSA', 'CHALK', 'PIZARRA', 'LAVAGNA', 'HEIBAN|黑板']),
    ('', ['RECREIO', 'RECESS', 'TIZA', 'GESSO', 'KETANG|课堂']),
    ('', ['ALUNO', 'STUDENT', 'ALUMNO', 'ALUNNO', 'XUESHENG|学生']),
    ('', ['TAREFA', 'HOMEWORK', 'TAREA', 'COMPITI', 'ZUOYE|作业']),
    ('', ['AMIGOS', 'FRIENDS', 'AMIGOS', 'AMICI', 'PENGYOU|朋友']),
  ],
  'casa': [
    ('🛋️', ['SOFÁ', 'SOFA', 'SOFÁ', 'DIVANO', 'SHAFA|沙发']),
    ('🛏️', ['CAMA', 'BED', 'CAMA', 'LETTO', 'CHUANG|床']),
    ('🚪', ['PORTA', 'DOOR', 'PUERTA', 'PORTA', 'DAMEN|大门']),
    ('🪑', ['CADEIRA', 'CHAIR', 'SILLA', 'SEDIA', 'YIZI|椅子']),
    ('📺', ['TELEVISÃO', 'TELEVISION', 'TELEVISIÓN', 'TELEVISIONE', 'DIANSHI|电视']),
    ('🚿', ['CHUVEIRO', 'SHOWER', 'DUCHA', 'DOCCIA', 'LINYU|淋浴']),
    ('🛁', ['BANHEIRA', 'BATHTUB', 'BAÑERA', 'VASCA', 'YUGANG|浴缸']),
    ('🚽', ['BANHEIRO', 'BATHROOM', 'BAÑO', 'BAGNO', 'CESUO|厕所']),
    ('🔑', ['CHAVE', 'KEY', 'LLAVE', 'CHIAVE', 'YAOSHI|钥匙']),
    ('⏰', ['RELÓGIO', 'CLOCK', 'RELOJ', 'OROLOGIO', 'NAOZHONG|闹钟']),
    ('💡', ['LÂMPADA', 'LIGHT', 'LÁMPARA', 'LAMPADA', 'DENGPAO|灯泡']),
    ('🧸', ['PELÚCIA', 'TEDDY', 'PELUCHE', 'PELUCHE', 'WANJU|玩具']),
    ('🍽️', ['PRATO', 'PLATE', 'PLATO', 'PIATTO', 'PANZI|盘子']),
    ('🥄', ['COLHER', 'SPOON', 'CUCHARA', 'CUCCHIAIO', 'SHAOZI|勺子']),
    ('🍴', ['GARFO', 'FORK', 'TENEDOR', 'FORCHETTA', 'CHAZI|叉子']),
    ('🧹', ['VASSOURA', 'BROOM', 'ESCOBA', 'SCOPA', 'SAOZHOU|扫帚']),
    ('🧺', ['CESTO', 'BASKET', 'CESTA', 'CESTINO', 'LANZI|篮子']),
    ('☎️', ['TELEFONE', 'PHONE', 'TELÉFONO', 'TELEFONO', 'DIANHUA|电话']),
    ('🖼️', ['QUADRO', 'PICTURE', 'CUADRO', 'QUADRO', 'HUAKUANG|画框']),
    ('🕯️', ['VELA', 'CANDLE', 'VELA', 'CANDELA', 'LAZHU|蜡烛']),
    ('☕', ['XÍCARA', 'CUP', 'TAZA', 'TAZZA', 'BEIZI|杯子']),
    ('', ['ESPELHO', 'MIRROR', 'ESPEJO', 'SPECCHIO', 'JINGZI|镜子']),
    ('', ['JANELA', 'WINDOW', 'VENTANA', 'FINESTRA', 'CHUANGHU|窗户']),
    ('', ['GELADEIRA', 'FRIDGE', 'NEVERA', 'FRIGO', 'BINGXIANG|冰箱']),
    ('', ['CORTINA', 'CURTAIN', 'CORTINA', 'TENDA', 'CHUANGLIAN|窗帘']),
    ('', ['TAPETE', 'RUG', 'ALFOMBRA', 'TAPPETO', 'DITAN|地毯']),
    ('', ['COZINHA', 'KITCHEN', 'COCINA', 'CUCINA', 'CHUFANG|厨房']),
    ('', ['MESA', 'TABLE', 'MESA', 'TAVOLO', 'ZHUOZI|桌子']),
    ('', ['TRAVESSEIRO', 'PILLOW', 'ALMOHADA', 'CUSCINO', 'ZHENTOU|枕头']),
  ],
};
