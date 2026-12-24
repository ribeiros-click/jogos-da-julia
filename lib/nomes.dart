import 'package:material_ui/material_ui.dart';

import 'common.dart';
import 'i18n.dart';

/// Os dois jogadores (Papai Zé e Filhinha Julia), usados no contador de
/// pontos e no jogo da velha. O nome pode ser trocado e fica salvo.
class Jogadores {
  static const icones = ['🧔', '👧'];
  static const cores = [Cores.purple, Cores.pink];
  static const sombras = [Cores.purpleDark, Cores.pinkDark];

  static String nome(int i) => Store.prefs.getString('jogador_$i') ?? tr('jogador_$i');

  /// Nome vazio volta ao original.
  static void setNome(int i, String nome) {
    final n = nome.trim();
    n.isEmpty || n == tr('jogador_$i') ? Store.prefs.remove('jogador_$i') : Store.prefs.setString('jogador_$i', n);
  }
}

/// Janela para trocar o nome do jogador [i].
Future<void> editarNome(BuildContext context, int i) async {
  final novo = await showDialog<String>(context: context, builder: (_) => _EditarNome(Jogadores.nome(i)));
  if (novo != null) Jogadores.setNome(i, novo);
}

class _EditarNome extends StatefulWidget {
  final String atual;
  const _EditarNome(this.atual);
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
        title: Text(tr('nome_jogador'), style: fonte(22)),
        content: TextField(
          controller: _c,
          autofocus: true,
          maxLength: 18,
          textCapitalization: TextCapitalization.words,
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
