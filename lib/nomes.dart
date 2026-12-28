import 'package:material_ui/material_ui.dart';

import 'common.dart';
import 'familia/perfis.dart';
import 'i18n.dart';

/// Os dois jogadores (Papai Zé e Filhinha Julia), usados no contador de
/// pontos e nos jogos para dois. O nome pode ser trocado e fica salvo.
class Jogadores {
  static const icones = ['🧔', '👧'];
  static const cores = [Cores.purple, Cores.pink];
  static const sombras = [Cores.purpleDark, Cores.pinkDark];

  /// Sem nome trocado, a filha do contador é quem está jogando.
  static String _padrao(int i) => i == 0 || Perfis.atual.nome == 'Julia' ? tr('jogador_$i') : Perfis.atual.nome;

  static String nome(int i) => Store.prefs.getString('jogador_$i') ?? _padrao(i);

  /// Só os nomes trocados; null é o original.
  static List<String?> get trocados => [for (var i = 0; i < 2; i++) Store.prefs.getString('jogador_$i')];
  static set trocados(List<String?> nomes) {
    for (var i = 0; i < 2; i++) {
      setNome(i, nomes[i] ?? '');
    }
  }

  /// Nome vazio volta ao original.
  static void setNome(int i, String nome) {
    final n = nome.trim();
    n.isEmpty || n == _padrao(i) ? Store.prefs.remove('jogador_$i') : Store.prefs.setString('jogador_$i', n);
  }
}

/// Janela para trocar o nome do jogador [i].
Future<void> editarNome(BuildContext context, int i) async {
  final novo = await pedirNome(context, tr('nome_jogador'), Jogadores.nome(i));
  if (novo != null) Jogadores.setNome(i, novo);
}

/// Pede um nome; devolve null se a pessoa voltar sem salvar.
Future<String?> pedirNome(BuildContext context, String titulo, String atual, {String? dica, int max = 18}) =>
    showDialog<String>(context: context, builder: (_) => _EditarNome(titulo, atual, dica, max));

class _EditarNome extends StatefulWidget {
  final String titulo, atual;
  final String? dica;
  final int max;
  const _EditarNome(this.titulo, this.atual, this.dica, this.max);
  @override
  State<_EditarNome> createState() => _EditarNomeState();
}

class _EditarNomeState extends State<_EditarNome> {
  late final _c = TextEditingController(text: widget.atual)
    ..selection = TextSelection(baseOffset: 0, extentOffset: widget.atual.length);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(widget.titulo, style: fonte(22)),
        content: TextField(
          controller: _c,
          autofocus: true,
          maxLength: widget.max,
          decoration: InputDecoration(hintText: widget.dica),
          textCapitalization: TextCapitalization.sentences,
          style: fonte(20),
          onSubmitted: (v) => Navigator.pop(context, v),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('voltar'), style: fonte(18, color: Cores.ink2))),
          TextButton(
              onPressed: () => Navigator.pop(context, _c.text), child: Text(tr('salvar'), style: fonte(18, color: Cores.pinkDark))),
        ],
      );
}
