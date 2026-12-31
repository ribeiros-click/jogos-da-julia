import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'common.dart';
import 'i18n.dart';

final linkPrivacidade = Uri.parse('https://juju.ribeiros.click/privacidade.html');

/// Abre um endereço no navegador. Trocado nos testes.
Future<bool> Function(Uri) abrirNoNavegador = (uri) => launchUrl(uri, mode: LaunchMode.externalApplication);

/// Abre a política de privacidade depois da continha para adultos.
Future<void> abrirPrivacidade(BuildContext context) => abrirParaAdulto(context, linkPrivacidade);

/// Sai do app só depois da continha; true se abriu mesmo.
Future<bool> abrirParaAdulto(BuildContext context, Uri link) async {
  if (await pedirAdulto(context) != true) return false;
  var abriu = false;
  try {
    abriu = await abrirNoNavegador(link);
  } catch (_) {}
  if (!abriu && context.mounted) avisar(context, tr('sem_navegador'));
  return abriu;
}

/// Continha que evita a criança sair do app sem querer; true se acertou.
Future<bool?> pedirAdulto(BuildContext context, {String motivo = 'so_adultos_sub'}) =>
    showDialog<bool>(context: context, builder: (_) => _PortaoAdulto(motivo));

class _PortaoAdulto extends StatefulWidget {
  final String motivo;
  const _PortaoAdulto(this.motivo);
  @override
  State<_PortaoAdulto> createState() => _PortaoAdultoState();
}

class _PortaoAdultoState extends State<_PortaoAdulto> {
  final _c = TextEditingController();
  late int _a, _b;
  bool _errou = false;

  @override
  void initState() {
    super.initState();
    _sortear();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _sortear() {
    final r = Random();
    _a = 12 + r.nextInt(8); // 12 a 19: fora da tabuada que ela treina no app
    _b = 6 + r.nextInt(4);
  }

  void _conferir() {
    if (int.tryParse(_c.text.trim()) == _a * _b) return Navigator.pop(context, true);
    setState(() {
      _errou = true;
      _c.clear();
      _sortear();
    });
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        scrollable: true,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(tr('so_adultos'), style: fonte(22)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(tr(widget.motivo), style: fonte(17, w: FontWeight.w400, color: Cores.ink2)),
          const SizedBox(height: 14),
          Text('$_a × $_b = ?', key: const Key('continha'), style: fonte(30, w: FontWeight.w700, color: Cores.purpleDark)),
          TextField(
            key: const Key('resposta_adulto'),
            controller: _c,
            autofocus: true,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            decoration: InputDecoration(errorText: _errou ? tr('conta_errada') : null),
            style: fonte(24),
            onSubmitted: (_) => _conferir(),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('voltar'), style: fonte(18, color: Cores.ink2))),
          TextButton(
              key: const Key('confirmar_adulto'),
              onPressed: _conferir,
              child: Text(tr('continuar_adulto'), style: fonte(18, color: Cores.pinkDark))),
        ],
      );
}
