import 'package:material_ui/material_ui.dart';

import 'look.dart';
import 'ort.dart';
import 'store.dart';

Future<T?> sheet<T>(BuildContext c, Widget child) => showModalBottomSheet<T>(
  context: c,
  isScrollControlled: true,
  useSafeArea: true,
  constraints: const BoxConstraints(maxWidth: 560),
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
  ),
  builder: (c) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(c).bottom),
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      child: SafeArea(top: false, child: child),
    ),
  ),
);

/// Kurze Meldung unten, meist mit Rückgängig.
void say(BuildContext c, String text, [String? label, VoidCallback? undo]) {
  final l = Look.of(c);
  ScaffoldMessenger.of(c)
    ..removeCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: l.ink,
        persist: false,
        duration: Duration(seconds: undo == null ? 3 : 5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: Text(text, style: ui(16, w: 600, color: l.foam)),
        action: undo == null
            ? null
            : SnackBarAction(
                label: label!,
                textColor: l == Look.day ? Look.gold : Look.red,
                onPressed: undo,
              ),
      ),
    );
}

class BigButton extends StatelessWidget {
  const BigButton(this.text, this.onTap, {super.key});
  final String text;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final l = Look.of(context);
    return FilledButton(
      onPressed: onTap,
      style: FilledButton.styleFrom(
        backgroundColor: l.ink,
        foregroundColor: l.foam,
        minimumSize: const Size.fromHeight(58),
        shape: const StadiumBorder(),
        textStyle: ui(18, w: 800),
      ),
      child: Text(text, textAlign: TextAlign.center),
    );
  }
}

class Pill extends StatelessWidget {
  const Pill(this.text, this.onTap, {super.key, this.on = false});
  final String text;
  final VoidCallback? onTap;
  final bool on;
  @override
  Widget build(BuildContext context) {
    final l = Look.of(context);
    return Semantics(
      selected: on,
      child: TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(
          backgroundColor: on ? Look.red : l.chip,
          foregroundColor: on ? Colors.white : l.ink,
          disabledForegroundColor: l.soft,
          minimumSize: const Size(44, 46),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          shape: const StadiumBorder(),
          textStyle: ui(16, w: 600),
        ),
        child: Text(text),
      ),
    );
  }
}

class Head extends StatelessWidget {
  const Head(this.title, {super.key});
  final String title;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Row(
      children: [
        Expanded(
          child: Text(title, style: brew(34, color: Look.of(context).ink)),
        ),
        const SizedBox(width: 8),
        Pill('Schließen', () => Navigator.pop(context)),
      ],
    ),
  );
}

/// Zeile mit Titel, Zusatz und Betrag.
class Line extends StatelessWidget {
  const Line(this.title, this.sub, {super.key, this.sum, this.onTap, this.end});
  final String title;
  final String? sub;
  final int? sum;
  final VoidCallback? onTap;
  final Widget? end;
  @override
  Widget build(BuildContext context) {
    final l = Look.of(context);
    return Container(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: l.line)),
      ),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 11),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title, style: ui(17, w: 800, color: l.ink)),
                          if (sub != null)
                            Text(sub!, style: ui(14, color: l.soft)),
                        ],
                      ),
                    ),
                    if (sum != null)
                      Text(eur(sum!), style: ui(17, w: 800, color: l.ink)),
                  ],
                ),
              ),
            ),
          ),
          ?end,
        ],
      ),
    );
  }
}

class _Total extends StatelessWidget {
  const _Total(this.label, this.sum, {this.note});
  final String label;
  final int sum;
  final String? note;
  @override
  Widget build(BuildContext context) {
    final l = Look.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Row(
          children: [
            Text(label, style: ui(18, w: 800, color: l.ink)),
            const SizedBox(width: 12),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(eur(sum), style: ui(38, w: 800, color: l.ink)),
              ),
            ),
          ],
        ),
        if (note != null) Text(note!, style: ui(16, w: 600, color: l.soft)),
      ],
    );
  }
}

Widget _field(
  BuildContext c,
  Key key,
  String label,
  TextEditingController t, {
  String? hint,
  bool money = false,
  bool auto = false,
  ValueChanged<String>? changed,
}) => Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    ExcludeSemantics(
      child: Text(label, style: ui(16, w: 600, color: Look.of(c).ink)),
    ),
    const SizedBox(height: 6),
    Semantics(
      label: label,
      child: TextField(
        key: key,
        controller: t,
        autofocus: auto,
        maxLength: money ? 8 : 40,
        onChanged: changed,
        style: ui(18, color: Look.of(c).ink),
        textCapitalization: TextCapitalization.sentences,
        keyboardType: money
            ? const TextInputType.numberWithOptions(decimal: true)
            : TextInputType.text,
        textInputAction: money ? TextInputAction.done : TextInputAction.next,
        decoration: InputDecoration(hintText: hint, counterText: ''),
      ),
    ),
    const SizedBox(height: 14),
  ],
);

Widget _check(BuildContext c, String text, bool v, ValueChanged<bool> on) =>
    CheckboxListTile(
      value: v,
      onChanged: (x) => on(x!),
      contentPadding: EdgeInsets.zero,
      controlAffinity: ListTileControlAffinity.leading,
      activeColor: Look.red,
      checkColor: Colors.white,
      title: Text(text, style: ui(16, w: 600, color: Look.of(c).ink)),
    );

class ErrorLine extends StatelessWidget {
  const ErrorLine(this.text, {super.key});
  final String? text;
  @override
  Widget build(BuildContext context) => text == null
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Semantics(
            liveRegion: true,
            child: Text(
              text!,
              style: ui(16, w: 600, color: Look.of(context).warn),
            ),
          ),
        );
}

Widget _delete(BuildContext c, String text, VoidCallback on) => Center(
  child: TextButton(
    onPressed: on,
    style: TextButton.styleFrom(
      foregroundColor: Look.of(c).warn,
      minimumSize: const Size(44, 48),
      textStyle: ui(16, w: 600),
    ),
    child: Text(text),
  ),
);

String far(double m) => m < 1000
    ? '${(m / 10).round() * 10} m'
    : '${(m / 1000).toStringAsFixed(1).replaceAll('.', ',')} km';
const _wd = ['Mo.', 'Di.', 'Mi.', 'Do.', 'Fr.', 'Sa.', 'So.'];
const _mo = [
  'Januar', 'Februar', 'März', 'April', 'Mai', 'Juni', //
  'Juli', 'August', 'September', 'Oktober', 'November', 'Dezember',
];
String day(DateTime d) =>
    '${_wd[d.weekday - 1]}, ${d.day}. ${_mo[d.month - 1]} ${d.year}';
String clock(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
String striche(int n) => n == 1 ? '1 Strich' : '$n Striche';

/// Kneipe, Lieblingsgetränk, Preis: mehr braucht es zum Anfangen nicht.
class PlaceForm extends StatefulWidget {
  const PlaceForm(this.s, this.ort, {super.key, this.done});
  final Store s;
  final Ort ort;
  final VoidCallback? done;
  @override
  State<PlaceForm> createState() => _PlaceFormState();
}

class _PlaceFormState extends State<PlaceForm> {
  final name = TextEditingController(),
      drink = TextEditingController(),
      price = TextEditingController();
  Pos? me;
  List<({String name, double m})>? found;
  String? info, err;
  bool remember = false;

  @override
  void dispose() {
    name.dispose();
    drink.dispose();
    price.dispose();
    super.dispose();
  }

  Future<void> _near() async {
    setState(() => info = 'Suche läuft …');
    final p = await widget.ort.find(ask: true);
    if (!mounted) return;
    if (p == null) {
      return setState(
        () => info = 'Ich darf oder kann deinen Standort gerade nicht sehen. Trag den Namen einfach ein.',
      );
    }
    me = p;
    remember = true;
    try {
      final f = await widget.ort.near(p);
      if (!mounted) return;
      setState(() {
        found = f;
        info = f.isEmpty
            ? 'Hier ist nichts eingetragen. Trag den Namen einfach ein.'
            : null;
      });
    } catch (_) {
      if (mounted) {
        setState(
          () => info =
              'Die Suche klappt gerade nicht. Trag den Namen einfach ein.',
        );
      }
    }
  }

  Future<void> _save() async {
    final n = name.text.trim(), d = drink.text.trim(), c = cents(price.text);
    String? e;
    if (n.isEmpty) {
      e = 'Wie heißt die Kneipe?';
    } else if (widget.s.places.any(
      (p) => p.name.toLowerCase() == n.toLowerCase(),
    )) {
      e = 'Die Kneipe hast du schon angelegt.';
    } else if (d.isNotEmpty && c == null) {
      e = 'Was kostet es? Zum Beispiel 4,80.';
    } else if (d.isEmpty && price.text.trim().isNotEmpty) {
      e = 'Welches Getränk ist das?';
    }
    if (e != null) return setState(() => err = e);
    final p = Place(
      Store.id(),
      n,
      drinks: [if (d.isNotEmpty) Drink(Store.id(), d, c!)],
    );
    p.fav = p.drinks.firstOrNull?.id;
    if (remember) p.pos = me;
    final s = widget.s, ort = widget.ort, ask = remember && me == null;
    FocusScope.of(context).unfocus();
    s.places.add(p);
    s.current = p.id;
    s.save();
    widget.done?.call();
    if (ask) {
      p.pos = await ort.find(ask: true);
      if (p.pos != null) s.save();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = Look.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _field(
          context,
          const Key('kneipe'),
          'Wo sitzt du?',
          name,
          hint: 'Name der Kneipe',
        ),
        Pill('Kneipen in der Nähe suchen', _near),
        if (info != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(info!, style: ui(15, color: l.soft)),
          ),
        if (found != null && found!.isNotEmpty) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final f in found!)
                Pill(
                  '${f.name}, ${far(f.m)}',
                  () => setState(() => name.text = f.name),
                  on: name.text == f.name,
                ),
            ],
          ),
          Text(
            'Daten: © OpenStreetMap-Mitwirkende',
            style: ui(13, color: l.soft),
          ),
        ],
        const SizedBox(height: 14),
        _field(
          context,
          const Key('lieblings'),
          'Was trinkst du am liebsten?',
          drink,
          hint: 'zum Beispiel Pils 0,5',
        ),
        _field(
          context,
          const Key('preis'),
          'Was kostet es?',
          price,
          hint: '0,00 €',
          money: true,
        ),
        _check(
          context,
          'Standort merken, dann liegt beim nächsten Mal gleich der richtige Deckel da',
          remember,
          (v) => setState(() => remember = v),
        ),
        const SizedBox(height: 8),
        ErrorLine(err),
        BigButton('Deckel anfangen', _save),
      ],
    );
  }
}

class PlacesSheet extends StatefulWidget {
  const PlacesSheet(this.s, this.ort, {super.key});
  final Store s;
  final Ort ort;
  @override
  State<PlacesSheet> createState() => _PlacesSheetState();
}

class _PlacesSheetState extends State<PlacesSheet> {
  Pos? me;
  @override
  void initState() {
    super.initState();
    if (widget.s.places.any((p) => p.pos != null)) {
      widget.ort.find(ask: false).then((p) {
        if (mounted) setState(() => me = p);
      });
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.s,
    builder: (context, _) {
      final s = widget.s;
      return Column(
        children: [
          const Head('Wo sitzt du?'),
          for (final p in s.sorted(me))
            Line(
              p.name,
              [
                if (me != null && p.pos != null)
                  '${far(meters(me!, p.pos!))} entfernt',
                (s.open(p)?.items.isNotEmpty ?? false)
                    ? 'Deckel offen'
                    : 'kein offener Deckel',
              ].join(', '),
              sum: (s.open(p)?.items.isNotEmpty ?? false)
                  ? s.open(p)!.sum
                  : null,
              onTap: () {
                s.current = p.id;
                s.save();
                Navigator.pop(context);
              },
              end: IconButton(
                tooltip: '${p.name} bearbeiten',
                icon: Icon(
                  Icons.edit_outlined,
                  size: 21,
                  color: Look.of(context).ink,
                ),
                onPressed: () => sheet(context, EditPlace(s, widget.ort, p)),
              ),
            ),
          const SizedBox(height: 18),
          BigButton('Neue Kneipe', () {
            final nav = Navigator.of(context);
            nav.pop();
            sheet(
              nav.context,
              Column(
                children: [
                  const Head('Neue Kneipe'),
                  Builder(
                    builder: (c) =>
                        PlaceForm(s, widget.ort, done: () => Navigator.pop(c)),
                  ),
                ],
              ),
            );
          }),
        ],
      );
    },
  );
}

class EditPlace extends StatefulWidget {
  const EditPlace(this.s, this.ort, this.p, {super.key});
  final Store s;
  final Ort ort;
  final Place p;
  @override
  State<EditPlace> createState() => _EditPlaceState();
}

class _EditPlaceState extends State<EditPlace> {
  late final name = TextEditingController(text: widget.p.name);
  String? err, geo;

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s, p = widget.p, l = Look.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Head('Kneipe ändern'),
        _field(context, const Key('kneipe'), 'Name', name),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            Pill('Ich bin gerade hier', () async {
              setState(() => geo = 'Standort wird gesucht …');
              final x = await widget.ort.find(ask: true);
              if (x != null) {
                p.pos = x;
                s.save();
              }
              if (mounted) {
                setState(
                  () => geo = x == null
                      ? 'Dein Standort ist gerade nicht verfügbar.'
                      : 'Standort gemerkt.',
                );
              }
            }),
            if (p.pos != null)
              Pill('Standort vergessen', () {
                p.pos = null;
                s.save();
                setState(() => geo = 'Standort vergessen.');
              }),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(top: 6, bottom: 16),
          child: Text(
            geo ??
                (p.pos == null
                    ? 'Für diese Kneipe ist kein Standort gemerkt.'
                    : 'Für diese Kneipe ist ein Standort gemerkt.'),
            style: ui(15, color: l.soft),
          ),
        ),
        ErrorLine(err),
        BigButton('Speichern', () {
          final n = name.text.trim();
          if (n.isEmpty) return setState(() => err = 'Wie heißt die Kneipe?');
          p.name = n;
          s.open(p)?.name = n;
          s.save();
          Navigator.pop(context);
        }),
        _delete(context, 'Kneipe löschen', () {
          if (s.open(p)?.items.isNotEmpty ?? false) {
            return setState(
              () =>
                  err = 'Hier ist noch ein Deckel offen. Bitte erst bezahlen.',
            );
          }
          final nav = Navigator.of(context), cur = s.current;
          nav.popUntil((r) => r.isFirst);
          s.removePlace(p);
          say(nav.context, '${p.name} gelöscht', 'Rückgängig', () {
            s.places.add(p);
            s.current = cur;
            s.save();
          });
        }),
      ],
    );
  }
}

const _presets = [
  'Pils 0,3', 'Pils 0,5', 'Helles 0,5', 'Weizen 0,5', 'Kölsch 0,2', //
  'Alt 0,2', 'Radler 0,5', 'Wein 0,2', 'Kurzer', 'Cola 0,3', 'Wasser', 'Kaffee',
];

class DrinkSheet extends StatefulWidget {
  const DrinkSheet(this.s, this.p, this.d, {super.key});
  final Store s;
  final Place p;
  final Drink? d;
  @override
  State<DrinkSheet> createState() => _DrinkSheetState();
}

class _DrinkSheetState extends State<DrinkSheet> {
  late final name = TextEditingController(text: widget.d?.name),
      price = TextEditingController(
        text: widget.d == null ? '' : plain(widget.d!.price),
      );
  late bool fav =
      widget.p.drinks.isEmpty ||
      (widget.d != null && widget.p.fav == widget.d!.id);
  String? err;

  @override
  void dispose() {
    name.dispose();
    price.dispose();
    super.dispose();
  }

  void _save() {
    final s = widget.s, p = widget.p;
    final n = name.text.trim(), c = cents(price.text);
    if (n.isEmpty) return setState(() => err = 'Wie heißt das Getränk?');
    if (c == null) {
      return setState(() => err = 'Was kostet es? Zum Beispiel 4,80.');
    }
    var d = widget.d;
    if (d == null) {
      p.drinks.add(d = Drink(Store.id(), n, c));
    } else {
      s.editDrink(p, d, n, c);
    }
    if (fav) {
      p.fav = d.id;
    } else if (p.fav == d.id) {
      p.fav = null;
    }
    s.save();
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s, p = widget.p, d = widget.d;
    final names = {
      for (final x in s.places)
        for (final y in x.drinks) y.name,
      ..._presets,
    }.where((n) => !p.drinks.any((x) => x.name == n)).take(12);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Head(d == null ? 'Was gibt es noch?' : 'Getränk ändern'),
        if (d == null) ...[
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final n in names)
                Pill(
                  n,
                  () => setState(() => name.text = n),
                  on: name.text == n,
                ),
            ],
          ),
          const SizedBox(height: 14),
        ],
        _field(
          context,
          const Key('getraenk'),
          'Name und Größe',
          name,
          hint: 'zum Beispiel Weizen 0,5',
          changed: (_) => setState(() {}),
        ),
        _field(
          context,
          const Key('preis'),
          'Preis',
          price,
          hint: '0,00 €',
          money: true,
        ),
        _check(
          context,
          'Mein Lieblingsgetränk hier',
          fav,
          (v) => setState(() => fav = v),
        ),
        if (d != null &&
            (s.open(p)?.items.any((i) => i.drink == d.id) ?? false))
          Text(
            'Änderungen gelten auch für die Striche auf dem offenen Deckel.',
            style: ui(15, color: Look.of(context).soft),
          ),
        const SizedBox(height: 12),
        ErrorLine(err),
        BigButton(d == null ? 'Auf die Karte' : 'Speichern', _save),
        if (d != null)
          _delete(context, 'Von der Karte nehmen', () {
            final nav = Navigator.of(context), f = p.fav;
            final x = p.drinks.indexOf(d);
            p.drinks.remove(d);
            if (f == d.id) p.fav = null;
            s.save();
            nav.pop();
            say(nav.context, '${d.name} entfernt', 'Rückgängig', () {
              p.drinks.insert(x.clamp(0, p.drinks.length), d);
              p.fav = f;
              s.save();
            });
          }),
      ],
    );
  }
}

class ItemsSheet extends StatelessWidget {
  const ItemsSheet(this.t, this.strike, {super.key});
  final Deckel t;
  final ValueChanged<Item> strike;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      const Head('Deine Striche'),
      for (final i in t.items.reversed)
        Line(
          i.name,
          '${clock(i.at)} Uhr',
          sum: i.price,
          end: IconButton(
            tooltip: '${i.name} von ${clock(i.at)} Uhr streichen',
            icon: Icon(Icons.close, color: Look.of(context).ink),
            onPressed: () {
              Navigator.pop(context);
              strike(i);
            },
          ),
        ),
    ],
  );
}

class PaySheet extends StatefulWidget {
  const PaySheet(this.t, {super.key});
  final Deckel t;
  @override
  State<PaySheet> createState() => _PaySheetState();
}

class _PaySheetState extends State<PaySheet> {
  final own = TextEditingController();
  bool isOwn = false;
  int tip = 0, people = 1;
  String? err;

  @override
  void dispose() {
    own.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.t, l = Look.of(context), sum = t.sum;
    final up = (sum / 100).ceil() * 100, ten = (sum * 11 / 1000).ceil() * 100;
    final all = sum + tip;
    Widget step(IconData i, String tipText, int d) => IconButton(
      tooltip: tipText,
      icon: Icon(i, color: l.ink),
      onPressed: people + d < 1 || people + d > 30
          ? null
          : () => setState(() => people += d),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Head('Zahlen, bitte'),
        for (final x in t.lines)
          Line('${x.n} × ${x.name}', 'je ${eur(x.price)}', sum: x.n * x.price),
        const SizedBox(height: 16),
        Text('Trinkgeld', style: ui(16, w: 600, color: l.ink)),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final (v, text) in [
              (0, 'Ohne'),
              if (up > sum) (up - sum, 'Auf ${eur(up)}'),
              if (ten > up) (ten - sum, 'Auf ${eur(ten)}'),
            ])
              Pill(
                text,
                () => setState(() {
                  tip = v;
                  isOwn = false;
                  err = null;
                }),
                on: !isOwn && tip == v,
              ),
            Pill(
              'Eigener Betrag',
              () => setState(() {
                isOwn = true;
                tip = cents(own.text) ?? 0;
              }),
              on: isOwn,
            ),
          ],
        ),
        if (isOwn) ...[
          const SizedBox(height: 12),
          _field(
            context,
            const Key('trinkgeld'),
            'Trinkgeld in Euro',
            own,
            hint: '0,00 €',
            money: true,
            auto: true,
            changed: (v) => setState(() {
              tip = cents(v) ?? 0;
              err = null;
            }),
          ),
        ],
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: Text('Personen', style: ui(16, w: 600, color: l.ink)),
            ),
            step(Icons.remove, 'Eine Person weniger', -1),
            SizedBox(
              width: 34,
              child: Text(
                '$people',
                textAlign: TextAlign.center,
                style: ui(22, w: 800, color: l.ink),
              ),
            ),
            step(Icons.add, 'Eine Person mehr', 1),
          ],
        ),
        Divider(height: 24, thickness: 2, color: l.ink),
        _Total(
          'Zu zahlen',
          all,
          note: people == 1
              ? null
              : '${eur((all / people).ceil())} pro Person${all % people == 0 ? '' : ', aufgerundet'}',
        ),
        const SizedBox(height: 18),
        ErrorLine(err),
        BigButton('Bezahlt, Deckel ist zu', () {
          if (isOwn && own.text.trim().isNotEmpty && cents(own.text) == null) {
            return setState(
              () => err = 'Bitte prüfe das Trinkgeld, zum Beispiel 2,50.',
            );
          }
          t
            ..tip = tip
            ..split = people;
          Navigator.pop(context, true);
        }),
      ],
    );
  }
}

class HistorySheet extends StatelessWidget {
  const HistorySheet(this.s, {super.key});
  final Store s;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: s,
    builder: (context, _) {
      final now = DateTime.now(), old = s.old, l = Look.of(context);
      final month = old.where(
        (t) => t.opened.year == now.year && t.opened.month == now.month,
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Head('Alte Deckel'),
          if (old.isEmpty)
            Text(
              'Hier landen deine bezahlten Deckel, mit allem, was drauf stand.',
              style: ui(17, color: l.ink),
            )
          else
            _Total(
              _mo[now.month - 1],
              month.fold(0, (a, t) => a + t.paid),
              note: '${month.length} Deckel in diesem Monat',
            ),
          const SizedBox(height: 10),
          for (final t in old)
            Line(
              t.name,
              '${day(t.opened)}, ${striche(t.items.length)}',
              sum: t.paid,
              onTap: () => sheet(context, OldSheet(s, t)),
            ),
        ],
      );
    },
  );
}

class OldSheet extends StatelessWidget {
  const OldSheet(this.s, this.t, {super.key});
  final Store s;
  final Deckel t;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Head(t.name),
      Text(
        '${day(t.opened)}, ${clock(t.opened)} bis ${clock(t.closed ?? t.opened)} Uhr',
        style: ui(15, color: Look.of(context).soft),
      ),
      for (final x in t.lines)
        Line('${x.n} × ${x.name}', 'je ${eur(x.price)}', sum: x.n * x.price),
      if (t.tip > 0) Line('Trinkgeld', null, sum: t.tip),
      const SizedBox(height: 12),
      _Total('Bezahlt', t.paid, note: t.split > 1 ? 'zu ${t.split}t' : null),
      _delete(context, 'Deckel löschen', () {
        final nav = Navigator.of(context);
        nav.popUntil((r) => r.isFirst);
        s.deckel.remove(t);
        s.save();
        say(nav.context, 'Deckel gelöscht', 'Rückgängig', () {
          s.deckel.add(t);
          s.save();
        });
      }),
    ],
  );
}
