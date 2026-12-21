import 'i18n.dart';

/// Palavras dos jogos de letras, por idioma.
/// Em chinês a palavra é o pinyin (sem tons) e, depois de `|`, os caracteres.

const iconesTemas = {'animais': '🐾', 'frutas': '🍓', 'cores': '🎨', 'escola': '✏️', 'casa': '🏠'};

/// Parte que se joga (letras) e parte extra (caracteres chineses), se houver.
String palavraBase(String p) => p.split('|').first;
String? palavraExtra(String p) => p.contains('|') ? p.split('|')[1] : null;

/// Como mostrar a palavra completa: "PINGGUO (苹果)".
String palavraMostrada(String p) {
  final e = palavraExtra(p);
  return e == null ? p : '${palavraBase(p)} ($e)';
}

/// Caça-palavras: no máximo 9 letras, só A-Z.
Map<String, List<String>> get temasCaca => _caca[idioma]!;

/// Forca: pode ter acento (o teclado aceita a letra sem acento).
Map<String, List<String>> get temasForca => _forca[idioma]!;

/// Letras usadas para completar a grade do caça-palavras.
String get letrasDeEnchimento => switch (idioma) {
      Idioma.pt => 'ABCDEFGHIJLMNOPRSTUVXZ',
      Idioma.en => 'ABCDEFGHIJKLMNOPRSTUVWY',
      Idioma.es => 'ABCDEFGHIJLMNOPRSTUVYZ',
      Idioma.it => 'ABCDEFGHILMNOPRSTUVZ',
      Idioma.zh => 'ABCDEFGHIJKLMNOPQRSTUWXYZ',
    };

const _caca = <Idioma, Map<String, List<String>>>{
  Idioma.pt: {
    'animais': ['GATO', 'PATO', 'LEAO', 'URSO', 'ZEBRA', 'COELHO', 'MACACO', 'GIRAFA', 'SAPO', 'TIGRE'],
    'frutas': ['UVA', 'MANGA', 'BANANA', 'MORANGO', 'PERA', 'LIMAO', 'MELAO', 'KIWI', 'CAQUI', 'GOIABA'],
    'cores': ['AZUL', 'ROSA', 'VERDE', 'ROXO', 'AMARELO', 'BRANCO', 'PRETO', 'LARANJA', 'CINZA', 'LILAS'],
    'escola': ['LAPIS', 'LIVRO', 'MOCHILA', 'CADERNO', 'ESCOLA', 'REGUA', 'ESTOJO', 'COLA', 'TESOURA', 'GIZ'],
  },
  Idioma.en: {
    'animais': ['CAT', 'DOG', 'DUCK', 'LION', 'BEAR', 'ZEBRA', 'RABBIT', 'MONKEY', 'GIRAFFE', 'TIGER'],
    'frutas': ['GRAPE', 'MANGO', 'BANANA', 'APPLE', 'PEAR', 'LEMON', 'MELON', 'KIWI', 'CHERRY', 'PEACH'],
    'cores': ['BLUE', 'PINK', 'GREEN', 'PURPLE', 'YELLOW', 'WHITE', 'BLACK', 'ORANGE', 'GRAY', 'RED'],
    'escola': ['PENCIL', 'BOOK', 'BACKPACK', 'NOTEBOOK', 'SCHOOL', 'RULER', 'ERASER', 'GLUE', 'SCISSORS', 'CHALK'],
  },
  Idioma.es: {
    'animais': ['GATO', 'PATO', 'LEON', 'OSO', 'CEBRA', 'CONEJO', 'MONO', 'JIRAFA', 'SAPO', 'TIGRE'],
    'frutas': ['UVA', 'MANGO', 'PLATANO', 'FRESA', 'PERA', 'LIMON', 'MELON', 'KIWI', 'CEREZA', 'MANZANA'],
    'cores': ['AZUL', 'ROSA', 'VERDE', 'MORADO', 'AMARILLO', 'BLANCO', 'NEGRO', 'NARANJA', 'GRIS', 'ROJO'],
    'escola': ['LAPIZ', 'LIBRO', 'MOCHILA', 'CUADERNO', 'ESCUELA', 'REGLA', 'ESTUCHE', 'PEGAMENTO', 'TIJERAS', 'TIZA'],
  },
  Idioma.it: {
    'animais': ['GATTO', 'ANATRA', 'LEONE', 'ORSO', 'ZEBRA', 'CONIGLIO', 'SCIMMIA', 'GIRAFFA', 'RANA', 'TIGRE'],
    'frutas': ['UVA', 'MANGO', 'BANANA', 'FRAGOLA', 'PERA', 'LIMONE', 'MELONE', 'KIWI', 'CILIEGIA', 'PESCA'],
    'cores': ['BLU', 'ROSA', 'VERDE', 'VIOLA', 'GIALLO', 'BIANCO', 'NERO', 'ARANCIONE', 'GRIGIO', 'ROSSO'],
    'escola': ['MATITA', 'LIBRO', 'ZAINO', 'QUADERNO', 'SCUOLA', 'RIGHELLO', 'ASTUCCIO', 'COLLA', 'FORBICI', 'GESSO'],
  },
  Idioma.zh: {
    'animais': ['XIONGMAO|熊猫', 'LAOHU|老虎', 'SHIZI|狮子', 'TUZI|兔子', 'HOUZI|猴子', 'XIAOMAO|小猫', 'XIAOGOU|小狗', 'YAZI|鸭子', 'BANMA|斑马', 'QINGWA|青蛙'],
    'frutas': ['PINGGUO|苹果', 'XIANGJIAO|香蕉', 'PUTAO|葡萄', 'CAOMEI|草莓', 'XIGUA|西瓜', 'LIZI|梨子', 'NINGMENG|柠檬', 'TAOZI|桃子', 'YINGTAO|樱桃', 'JUZI|橘子'],
    'cores': ['HONGSE|红色', 'LANSE|蓝色', 'LVSE|绿色', 'HUANGSE|黄色', 'ZISE|紫色', 'BAISE|白色', 'HEISE|黑色', 'FENSE|粉色', 'HUISE|灰色', 'CHENGSE|橙色'],
    'escola': ['SHUBAO|书包', 'QIANBI|铅笔', 'SHUBEN|书本', 'XUEXIAO|学校', 'LAOSHI|老师', 'CHIZI|尺子', 'JIANDAO|剪刀', 'XIANGPI|橡皮', 'BENZI|本子', 'HEIBAN|黑板'],
  },
};

const _forca = <Idioma, Map<String, List<String>>>{
  Idioma.pt: {
    'animais': ['ELEFANTE', 'BORBOLETA', 'TARTARUGA', 'CAVALO', 'GIRAFA', 'PINGUIM', 'JACARÉ', 'CORUJA', 'COELHO', 'GOLFINHO', 'CACHORRO', 'PAPAGAIO'],
    'frutas': ['ABACAXI', 'MORANGO', 'MELANCIA', 'BANANA', 'MAÇÃ', 'LIMÃO', 'PÊSSEGO', 'CEREJA', 'GOIABA', 'MARACUJÁ', 'LARANJA', 'ABACATE'],
    'escola': ['LÁPIS', 'CADERNO', 'MOCHILA', 'TESOURA', 'BORRACHA', 'ESTOJO', 'APONTADOR', 'PROFESSORA', 'RECREIO', 'QUADRO'],
    'casa': ['SOFÁ', 'GELADEIRA', 'ESPELHO', 'JANELA', 'TRAVESSEIRO', 'CORTINA', 'TELEVISÃO', 'COZINHA', 'BANHEIRO', 'CADEIRA'],
  },
  Idioma.en: {
    'animais': ['ELEPHANT', 'BUTTERFLY', 'TURTLE', 'HORSE', 'GIRAFFE', 'PENGUIN', 'ALLIGATOR', 'OWL', 'RABBIT', 'DOLPHIN', 'PUPPY', 'PARROT'],
    'frutas': ['PINEAPPLE', 'STRAWBERRY', 'WATERMELON', 'BANANA', 'APPLE', 'LEMON', 'PEACH', 'CHERRY', 'BLUEBERRY', 'ORANGE', 'AVOCADO', 'COCONUT'],
    'escola': ['PENCIL', 'NOTEBOOK', 'BACKPACK', 'SCISSORS', 'ERASER', 'CRAYON', 'SHARPENER', 'TEACHER', 'RECESS', 'BLACKBOARD'],
    'casa': ['SOFA', 'FRIDGE', 'MIRROR', 'WINDOW', 'PILLOW', 'CURTAIN', 'TELEVISION', 'KITCHEN', 'BATHROOM', 'CHAIR'],
  },
  Idioma.es: {
    'animais': ['ELEFANTE', 'MARIPOSA', 'TORTUGA', 'CABALLO', 'JIRAFA', 'PINGÜINO', 'COCODRILO', 'BÚHO', 'CONEJO', 'DELFÍN', 'PERRITO', 'LORO'],
    'frutas': ['PIÑA', 'FRESA', 'SANDÍA', 'PLÁTANO', 'MANZANA', 'LIMÓN', 'MELOCOTÓN', 'CEREZA', 'GUAYABA', 'MARACUYÁ', 'NARANJA', 'AGUACATE'],
    'escola': ['LÁPIZ', 'CUADERNO', 'MOCHILA', 'TIJERAS', 'BORRADOR', 'ESTUCHE', 'SACAPUNTAS', 'PROFESORA', 'RECREO', 'PIZARRA'],
    'casa': ['SOFÁ', 'NEVERA', 'ESPEJO', 'VENTANA', 'ALMOHADA', 'CORTINA', 'TELEVISIÓN', 'COCINA', 'BAÑO', 'SILLA'],
  },
  Idioma.it: {
    'animais': ['ELEFANTE', 'FARFALLA', 'TARTARUGA', 'CAVALLO', 'GIRAFFA', 'PINGUINO', 'COCCODRILLO', 'GUFO', 'CONIGLIO', 'DELFINO', 'CAGNOLINO', 'PAPPAGALLO'],
    'frutas': ['ANANAS', 'FRAGOLA', 'ANGURIA', 'BANANA', 'MELA', 'LIMONE', 'PESCA', 'CILIEGIA', 'ALBICOCCA', 'MIRTILLO', 'ARANCIA', 'AVOCADO'],
    'escola': ['MATITA', 'QUADERNO', 'ZAINO', 'FORBICI', 'GOMMA', 'ASTUCCIO', 'TEMPERINO', 'MAESTRA', 'RICREAZIONE', 'LAVAGNA'],
    'casa': ['DIVANO', 'FRIGORIFERO', 'SPECCHIO', 'FINESTRA', 'CUSCINO', 'TENDA', 'TELEVISIONE', 'CUCINA', 'BAGNO', 'SEDIA'],
  },
  Idioma.zh: {
    'animais': ['DAXIANG|大象', 'HUDIE|蝴蝶', 'WUGUI|乌龟', 'XIAOMA|小马', 'CHANGJINGLU|长颈鹿', 'QIE|企鹅', 'EYU|鳄鱼', 'MAOTOUYING|猫头鹰', 'TUZI|兔子', 'HAITUN|海豚', 'XIAOGOU|小狗', 'YINGWU|鹦鹉'],
    'frutas': ['BOLUO|菠萝', 'CAOMEI|草莓', 'XIGUA|西瓜', 'XIANGJIAO|香蕉', 'PINGGUO|苹果', 'NINGMENG|柠檬', 'TAOZI|桃子', 'YINGTAO|樱桃', 'PUTAO|葡萄', 'MANGGUO|芒果', 'JUZI|橘子', 'LIZHI|荔枝'],
    'escola': ['QIANBI|铅笔', 'BENZI|本子', 'SHUBAO|书包', 'JIANDAO|剪刀', 'XIANGPI|橡皮', 'BIHE|笔盒', 'LAOSHI|老师', 'KEBEN|课本', 'HEIBAN|黑板', 'XUEXIAO|学校'],
    'casa': ['SHAFA|沙发', 'BINGXIANG|冰箱', 'JINGZI|镜子', 'CHUANGHU|窗户', 'ZHENTOU|枕头', 'CHUANGLIAN|窗帘', 'DIANSHI|电视', 'CHUFANG|厨房', 'YIZI|椅子', 'CHUANG|床'],
  },
};
