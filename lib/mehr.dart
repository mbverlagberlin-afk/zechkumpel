import 'dart:io';

import 'package:material_ui/material_ui.dart';

import 'handy.dart';
import 'look.dart';
import 'sheets.dart';
import 'store.dart';

class MehrSheet extends StatefulWidget {
  const MehrSheet(this.s, this.handy, this.neu, this.gefunden, {super.key});
  final Store s;
  final Handy handy;
  final Neuheit? neu;
  final ValueChanged<Neuheit> gefunden;
  @override
  State<MehrSheet> createState() => _MehrSheetState();
}

class _MehrSheetState extends State<MehrSheet> with WidgetsBindingObserver {
  AppInfo? info;
  late Neuheit? neu = widget.neu;
  String? stand;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _info();
  }

  void _info() => widget.handy.info().then((i) {
    if (mounted) setState(() => info = i);
  });

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Zurück aus den Einstellungen: Ist die Erlaubnis jetzt da?
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _info();
  }

  Future<void> _suchen() async {
    if (neu != null) return _zeigen();
    setState(() => stand = 'Suche läuft …');
    try {
      final n = await widget.handy.suchen(info!);
      if (!mounted) return;
      setState(() {
        neu = n;
        stand = n == null ? 'Du hast die neueste Fassung.' : null;
      });
      if (n != null) {
        widget.gefunden(n);
        _zeigen();
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => stand = 'Gerade nicht erreichbar. Versuch es später noch mal.',
        );
      }
    }
  }

  Future<void> _play() async {
    setState(() => stand = 'Suche läuft …');
    String s;
    try {
      s = await widget.handy.playUpdate()
          ? 'Eine neue Fassung ist da'
          : 'Du hast die neueste Fassung.';
    } catch (_) {
      s = 'Gerade nicht erreichbar. Versuch es später noch mal.';
    }
    if (mounted) setState(() => stand = s);
  }

  void _zeigen() => sheet(context, UpdateSheet(widget.handy, info!, neu!));

  @override
  Widget build(BuildContext context) {
    final l = Look.of(context), i = info;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Head('Mehr'),
        if (i != null) ...[
          Line(
            'Widgets',
            'Anschreiben direkt vom Startbildschirm',
            onTap: () => sheet(context, WidgetsSheet(widget.handy)),
            end: Icon(Icons.chevron_right, color: l.ink),
          ),
          if (i.store)
            Line(
              'Nach Updates suchen',
              stand ?? 'Version ${i.version} aus dem Play Store',
              onTap: _play,
              end: Icon(Icons.refresh, color: l.ink),
            )
          else ...[
            Line(
              neu == null
                  ? 'Nach Updates suchen'
                  : 'Zechkumpel ${neu!.version} ist da',
              stand ??
                  (neu == null
                      ? 'Installiert ist Version ${i.version}'
                      : 'Tippen zum Aktualisieren'),
              onTap: _suchen,
              end: Icon(
                neu == null ? Icons.refresh : Icons.system_update,
                color: neu == null ? l.ink : l.warn,
              ),
            ),
            CheckboxListTile(
              value: widget.s.autoUpdate,
              onChanged: (v) => setState(() {
                widget.s.autoUpdate = v!;
                widget.handy.auto(v);
              }),
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              activeColor: Look.red,
              checkColor: Colors.white,
              title: Text(
                'Updates von selbst suchen und einspielen',
                style: ui(16, w: 600, color: l.ink),
              ),
            ),
            if (i.fehlt && widget.s.autoUpdate)
              Line(
                'Einmal erlauben',
                'Dann kommen Updates im WLAN ohne Nachfrage',
                onTap: widget.handy.erlauben,
                end: Icon(Icons.chevron_right, color: l.ink),
              ),
          ],
        ],
        const SizedBox(height: 10),
        Text(
          'Deine Deckel bleiben auf diesem Handy. Ein Konto brauchst du nicht.',
          style: ui(14, color: l.soft),
        ),
        TextButton(
          onPressed: () => sheet(context, const DatenschutzSheet()),
          style: TextButton.styleFrom(
            padding: EdgeInsets.zero,
            foregroundColor: l.soft,
            textStyle: ui(14),
          ),
          child: const Text('Datenschutz'),
        ),
        TextButton(
          onPressed: () =>
              showLicensePage(context: context, applicationName: 'Zechkumpel'),
          style: TextButton.styleFrom(
            padding: EdgeInsets.zero,
            foregroundColor: l.soft,
            textStyle: ui(14),
          ),
          child: const Text('Lizenzen'),
        ),
      ],
    );
  }
}

class DatenschutzSheet extends StatelessWidget {
  const DatenschutzSheet({super.key});

  static const _text = [
    (
      'Auf deinem Handy',
      'Kneipen, Getränke, Preise und Deckel bleiben in der App auf diesem Handy. Es gibt kein Konto und keine Auswertung.',
    ),
    (
      'Werbung',
      'Auf der Startseite steht ein Banner für unsere eigenen Angebote, für Firmen, die direkt bei uns gebucht haben, oder mit Empfehlungslinks zu anderen Anbietern. Dafür können wir eine Vergütung oder einen Vorteil erhalten. Es kommt von oneberlinmedia.de, dabei wird technisch bedingt deine IP-Adresse übertragen, aber nichts von deinen Deckeln. Werbenetzwerke sind nicht beteiligt. Wir zählen nur, wie oft ein Banner gezeigt und angetippt wird.',
    ),
    (
      'Standort',
      'Nur wenn du es erlaubst: Beim Öffnen vergleicht die App deinen Standort auf dem Handy mit deinen gemerkten Kneipen. Suchst du Kneipen in der Nähe, geht dein Standort, auf etwa zehn Meter gerundet, an den Kartendienst Overpass (overpass-api.de) von OpenStreetMap. Der sieht dabei auch deine IP-Adresse.',
    ),
    if (Handy.play)
      (
        'Updates',
        'Nach neuen Fassungen fragt die App beim Google Play Store. Dafür gilt die Datenschutzerklärung von Google.',
      )
    else
      (
        'Updates',
        'Nach neuen Fassungen fragt die App bei GitHub, das dabei deine IP-Adresse sieht. Das kannst du unter „Mehr“ abschalten.',
      ),
    (
      'Löschen',
      'Alles ist weg, wenn du die App entfernst oder in Android ihre Daten löschst.',
    ),
    (
      'Kontakt',
      'Verantwortlich ist OneBerlinMedia. Anschrift und ausführliche Fassung: oneberlinmedia.de/app-store/zechkumpel-datenschutz, E-Mail: kontakt@oneberlinmedia.de',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final l = Look.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Head('Datenschutz'),
        for (final (titel, text) in _text) ...[
          Text(titel, style: ui(17, w: 700, color: l.ink)),
          const SizedBox(height: 4),
          SelectableText(text, style: ui(16, color: l.ink)),
          const SizedBox(height: 16),
        ],
      ],
    );
  }
}

class UpdateSheet extends StatefulWidget {
  const UpdateSheet(this.handy, this.info, this.neu, {super.key});
  final Handy handy;
  final AppInfo info;
  final Neuheit neu;
  @override
  State<UpdateSheet> createState() => _UpdateSheetState();
}

class _UpdateSheetState extends State<UpdateSheet> {
  double? fort;
  File? datei;
  bool spielt = false;
  String? err;

  Future<void> _los() async {
    setState(() {
      err = null;
      fort = datei == null ? 0 : null;
    });
    try {
      final f = datei ??= await widget.handy.laden(widget.neu, widget.info, (
        x,
      ) {
        if (mounted) setState(() => fort = x);
      });
      if (!mounted) return;
      setState(() {
        fort = null;
        spielt = true;
      });
      await widget.handy.installieren(f);
      if (mounted) setState(() => spielt = false);
    } on FormatException {
      _fehler('Die Datei kam nicht heil an. Bitte noch mal versuchen.');
    } catch (_) {
      _fehler(
        datei == null ? 'Das Laden hat nicht geklappt. Hast du gerade Netz?' : 'Android hat das Update nicht angenommen. Bitte noch mal versuchen.',
      );
    }
  }

  void _fehler(String t) {
    if (mounted) {
      setState(() {
        fort = null;
        spielt = false;
        err = t;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = Look.of(context), n = widget.neu;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Head('Zechkumpel ${n.version}'),
        for (final x in n.neu)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.check, color: Look.red, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(x, style: ui(17, color: l.ink)),
                ),
              ],
            ),
          ),
        const SizedBox(height: 8),
        Text(
          'Deine Kneipen und Deckel bleiben erhalten. Beim ersten Mal möchte Android, dass du Zechkumpel das Installieren erlaubst. Zum Schluss schließt sich die App kurz, danach öffnest du sie einfach wieder.',
          style: ui(15, color: l.soft),
        ),
        const SizedBox(height: 16),
        ErrorLine(err),
        if (fort != null) ...[
          LinearProgressIndicator(
            value: fort == 0 ? null : fort,
            minHeight: 12,
            borderRadius: BorderRadius.circular(6),
            color: Look.red,
            backgroundColor: l.chip,
          ),
          const SizedBox(height: 8),
          Text(
            'Wird geladen, ${(fort! * 100).round()} %',
            style: ui(16, w: 600, color: l.ink),
          ),
        ] else if (spielt)
          Text('Wird eingespielt …', style: ui(16, w: 600, color: l.ink))
        else
          BigButton(
            datei == null ? 'Jetzt aktualisieren' : 'Installieren',
            _los,
          ),
      ],
    );
  }
}

class WidgetsSheet extends StatefulWidget {
  const WidgetsSheet(this.handy, {super.key});
  final Handy handy;
  @override
  State<WidgetsSheet> createState() => _WidgetsSheetState();
}

class _WidgetsSheetState extends State<WidgetsSheet> {
  bool vonHand = false;
  @override
  Widget build(BuildContext context) {
    final l = Look.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Head('Widgets'),
        if (vonHand)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Text(
              'Dein Startbildschirm nimmt Widgets nur von Hand an: Halte dort eine freie Stelle gedrückt, wähle „Widgets“ und dann Zechkumpel.',
              style: ui(16, w: 600, color: l.warn),
            ),
          ),
        for (final (art, name, text, hoch) in const [
          (
            'nocheins',
            'Noch eins',
            'Ein Knopf für dein Lieblingsgetränk. Jeder Tipp ist ein Strich.',
            72.0,
          ),
          (
            'deckel',
            'Bierdeckel',
            'Striche und Summe im Blick, mit Plus für dein Lieblingsgetränk.',
            150.0,
          ),
          (
            'karte',
            'Getränkekarte',
            'Vier Getränke zum Antippen, das Lieblingsgetränk zuerst.',
            150.0,
          ),
        ])
          Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: l.chip,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Image.asset(
                    'assets/widgets/$art.png',
                    height: hoch,
                    excludeFromSemantics: true,
                  ),
                ),
                const SizedBox(height: 12),
                Text(name, style: ui(18, w: 800, color: l.ink)),
                Text(text, style: ui(15, color: l.ink)),
                const SizedBox(height: 10),
                BigButton('Zum Startbildschirm', () async {
                  final ok = await widget.handy.anheften(art);
                  if (mounted) setState(() => vonHand = !ok);
                }, key: ValueKey('pin-$art')),
              ],
            ),
          ),
        Text(
          'Widgets zeigen immer die Kneipe, die du in der App zuletzt gewählt hast.',
          style: ui(14, color: l.soft),
        ),
      ],
    );
  }
}
