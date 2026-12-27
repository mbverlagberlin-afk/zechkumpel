import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoLocalizations, DefaultCupertinoLocalizations;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'handy.dart';
import 'look.dart';
import 'mehr.dart';
import 'ort.dart';
import 'sheets.dart';
import 'store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    for (final f in ['Figtree', 'GrenzeGotisch']) {
      yield LicenseEntryWithLineBreaks([
        f,
      ], await rootBundle.loadString('assets/OFL-$f.txt'));
    }
  });
  runApp(ZechkumpelApp(Store(await SharedPreferences.getInstance()), Handy()));
}

class _Deutsch extends DefaultMaterialLocalizations {
  const _Deutsch();
  @override
  String get pasteButtonLabel => 'Einfügen';
  @override
  String get copyButtonLabel => 'Kopieren';
  @override
  String get cutButtonLabel => 'Ausschneiden';
  @override
  String get selectAllButtonLabel => 'Alles auswählen';
  @override
  String get modalBarrierDismissLabel => 'Schließen';
}

class _DeutschDelegate extends LocalizationsDelegate<MaterialLocalizations> {
  const _DeutschDelegate();
  @override
  bool isSupported(Locale locale) => true;
  @override
  Future<MaterialLocalizations> load(Locale locale) =>
      SynchronousFuture(const _Deutsch());
  @override
  bool shouldReload(_DeutschDelegate old) => false;
}

class _DeutschCupertino extends DefaultCupertinoLocalizations {
  const _DeutschCupertino();
  @override
  String get pasteButtonLabel => 'Einfügen';
  @override
  String get copyButtonLabel => 'Kopieren';
  @override
  String get cutButtonLabel => 'Ausschneiden';
  @override
  String get selectAllButtonLabel => 'Alles auswählen';
}

class _DeutschCupertinoDelegate
    extends LocalizationsDelegate<CupertinoLocalizations> {
  const _DeutschCupertinoDelegate();
  @override
  bool isSupported(Locale locale) => true;
  @override
  Future<CupertinoLocalizations> load(Locale locale) =>
      SynchronousFuture(const _DeutschCupertino());
  @override
  bool shouldReload(_DeutschCupertinoDelegate old) => false;
}

class ZechkumpelApp extends StatelessWidget {
  const ZechkumpelApp(
    this.store,
    this.handy, {
    super.key,
    this.ort = const Ort(),
  });
  final Store store;
  final Handy handy;
  final Ort ort;

  ThemeData _theme(Brightness b) {
    final l = b == Brightness.dark ? Look.night : Look.day;
    OutlineInputBorder border(Color c) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: c, width: 2),
    );
    return ThemeData(
      brightness: b,
      fontFamily: 'Figtree',
      scaffoldBackgroundColor: l.foam,
      colorScheme: ColorScheme.fromSeed(
        seedColor: Look.red,
        brightness: b,
        primary: b == Brightness.dark ? l.warn : Look.red,
        surface: l.foam,
        onSurface: l.ink,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: l.field,
        hintStyle: ui(18, color: l.soft),
        enabledBorder: border(l.line),
        focusedBorder: border(b == Brightness.dark ? l.warn : Look.red),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: l.foam,
        surfaceTintColor: Colors.transparent,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Zechkumpel',
    debugShowCheckedModeBanner: false,
    locale: const Locale('de'),
    supportedLocales: const [Locale('de')],
    localizationsDelegates: const [
      _DeutschDelegate(),
      _DeutschCupertinoDelegate(),
      DefaultWidgetsLocalizations.delegate,
    ],
    theme: _theme(Brightness.light),
    darkTheme: _theme(Brightness.dark),
    home: Home(store, handy, ort),
  );
}

class Home extends StatefulWidget {
  const Home(this.store, this.handy, this.ort, {super.key});
  final Store store;
  final Handy handy;
  final Ort ort;
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> with WidgetsBindingObserver {
  Store get s => widget.store;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    s.gespeichert = widget.handy.widgetsAuffrischen;
    widget.handy.beiAenderung(_nachladen);
    widget.handy.widgetsAuffrischen();
    _whereAmI();
    widget.handy.auto(s.autoUpdate);
    _updates();
    _werben();
  }

  Werbung? _werbung;

  Future<void> _werben() async {
    final w = await widget.handy.werbung();
    if (!mounted) return;
    setState(() => _werbung = w);
    if (w != null) widget.handy.gesehen(w);
  }

  Widget _banner(Look l, Werbung w) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 520),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: Material(
          color: l.foam,
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: const ValueKey('werbung'),
            onTap: () => widget.handy.oeffnen(w.url),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 5, 12, 5),
                  child: Text(w.marke, style: ui(13, color: l.soft)),
                ),
                Image.memory(
                  w.bild,
                  semanticLabel: w.titel,
                  fit: BoxFit.fitWidth,
                  gaplessPlayback: true,
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Neuheit? _neu;
  DateTime? _geschaut;

  /// Meldet sich nur, wenn es etwas Neues gibt. Ohne Netz bleibt es still.
  Future<void> _updates() async {
    final jetzt = DateTime.now();
    if (!s.autoUpdate ||
        _neu != null ||
        (_geschaut != null && jetzt.difference(_geschaut!).inHours < 12)) {
      return;
    }
    _geschaut = jetzt;
    final i = await widget.handy.info();
    if (i == null) return;
    try {
      if (i.store) {
        await widget.handy.playUpdate();
        return;
      }
      final n = await widget.handy.suchen(i);
      if (n == null || !mounted) return;
      setState(() => _neu = n);
      if (ModalRoute.of(context)?.isCurrent != true) return;
      say(
        context,
        'Zechkumpel ${n.version} ist da',
        'Ansehen',
        () => sheet(context, UpdateSheet(widget.handy, i, n)),
      );
    } catch (_) {}
  }

  Future<void> _nachladen() async {
    if (!await s.nachladen() || !mounted) return;
    // Offene Fenster und Rückgängig beziehen sich auf den alten Stand.
    Navigator.of(context).popUntil((r) => r.isFirst);
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _nachladen().then((_) => _whereAmI());
      _updates();
      _werben();
    }
  }

  /// Schlägt beim Öffnen den passenden Deckel auf.
  Future<void> _whereAmI() async {
    if (!s.places.any((p) => p.pos != null)) return;
    final me = await widget.ort.find(ask: false);
    if (me == null || !mounted) return;
    final p = s.sorted(me).first;
    if (p.pos == null || meters(me, p.pos!) > 150 || p == s.place) return;
    if (ModalRoute.of(context)?.isCurrent != true) return;
    final before = s.place?.id;
    s.current = p.id;
    s.save();
    say(context, 'Du bist hier: ${p.name}', 'Zurück', () {
      s.current = before;
      s.save();
    });
  }

  void _add(Place p, Drink d) {
    HapticFeedback.lightImpact();
    final i = s.add(p, d);
    say(context, '${d.name} angeschrieben', 'Rückgängig', () {
      s.open(p)?.items.remove(i);
      s.save();
    });
  }

  void _strike(Place p, Item i) {
    final t = s.open(p)!, x = t.items.indexOf(i);
    t.items.removeAt(x);
    s.save();
    say(context, '${i.name} gestrichen', 'Rückgängig', () {
      t.items.insert(x.clamp(0, t.items.length), i);
      s.save();
    });
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: s,
    builder: (context, _) {
      final l = Look.of(context), p = s.place, t = p == null ? null : s.open(p);
      final n = t?.items.length ?? 0;
      return Scaffold(
        extendBody: true,
        body: Column(
          children: [
            _top(l, p),
            Expanded(
              child: CustomPaint(
                painter: BeerPainter(l),
                child: LayoutBuilder(
                  builder: (context, box) {
                    final wide = box.maxWidth >= 720;
                    final coaster = Center(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: wide ? 460 : 360),
                        child: Coaster(
                          title: p?.name ?? 'Noch kein Strich',
                          sum: p == null ? null : t?.sum ?? 0,
                          note: p == null
                              ? 'Sag mir, wo du bist und was du trinkst'
                              : n == 0
                              ? 'Noch kein Strich'
                              : n == 1
                              ? '1 Strich'
                              : '$n Striche',
                          n: n,
                          onTap: n == 0
                              ? null
                              : () => sheet(
                                  context,
                                  ItemsSheet(t!, (i) => _strike(p!, i)),
                                ),
                        ),
                      ),
                    );
                    final card = Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 520),
                        child: p == null ? _first(l) : _menu(l, p, t),
                      ),
                    );
                    final werbung = _werbung == null
                        ? null
                        : _banner(l, _werbung!);
                    final end = SizedBox(
                      height: 100 + MediaQuery.paddingOf(context).bottom,
                    );
                    return SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(16, 44, 16, 0),
                      child: wide
                          ? Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(child: coaster),
                                const SizedBox(width: 32),
                                Expanded(child: Column(children: [?werbung, card, end])),
                              ],
                            )
                          : Column(
                              children: [
                                coaster,
                                const SizedBox(height: 24),
                                ?werbung,
                                card,
                                end,
                              ],
                            ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: n == 0
            ? null
            : DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.center,
                    colors: [l.beer2.withValues(alpha: 0), l.beer2],
                  ),
                ),
                child: SafeArea(
                  minimum: const EdgeInsets.fromLTRB(14, 22, 14, 14),
                  child: Center(
                    heightFactor: 1,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: BigButton('Zahlen, bitte', () => _pay(t!)),
                    ),
                  ),
                ),
              ),
      );
    },
  );

  Future<void> _pay(Deckel t) async {
    final done = await sheet<bool>(context, PaySheet(t));
    if (done != true || !mounted) return;
    t.closed = DateTime.now();
    s.save();
    say(context, '${eur(t.paid)} bezahlt', 'Wieder öffnen', () {
      t
        ..closed = null
        ..tip = 0
        ..split = 1;
      s.save();
    });
  }

  Widget _top(Look l, Place? p) => SafeArea(
    bottom: false,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: p == null
          ? Align(
              alignment: Alignment.centerLeft,
              child: Text('Zechkumpel', style: brew(38, color: l.ink)),
            )
          : Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () => sheet(context, PlacesSheet(s, widget.ort)),
                    borderRadius: BorderRadius.circular(12),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: Row(
                        children: [
                          const Icon(Icons.place, color: Look.red, size: 26),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              p.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: ui(18, w: 800, color: l.ink),
                            ),
                          ),
                          Icon(Icons.expand_more, color: l.ink),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                if (MediaQuery.textScalerOf(context).scale(16) > 21)
                  IconButton(
                    tooltip: 'Alte Deckel',
                    icon: Icon(Icons.history, size: 30, color: l.ink),
                    onPressed: () => sheet(context, HistorySheet(s)),
                  )
                else
                  Pill('Alte Deckel', () => sheet(context, HistorySheet(s))),
                IconButton(
                  tooltip: _neu == null ? 'Mehr' : 'Mehr, Update verfügbar',
                  icon: Badge(
                    isLabelVisible: _neu != null,
                    backgroundColor: Look.red,
                    smallSize: 11,
                    child: Icon(Icons.more_vert, color: l.ink),
                  ),
                  onPressed: () => sheet(
                    context,
                    MehrSheet(s, widget.handy, _neu, (n) {
                      if (mounted) setState(() => _neu = n);
                    }),
                  ),
                ),
              ],
            ),
    ),
  );

  Widget _first(Look l) => Material(
    color: l.foam,
    borderRadius: BorderRadius.circular(20),
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: PlaceForm(s, widget.ort),
    ),
  );

  Widget _menu(Look l, Place p, Deckel? t) {
    final huge = MediaQuery.textScalerOf(context).scale(16) > 21;
    final fav = p.drinks.where((d) => d.id == p.fav).firstOrNull;
    Widget row(Drink d, {bool big = false}) {
      final mine = [...?t?.items.where((i) => i.drink == d.id)];
      final ink = big ? Colors.white : l.ink;
      final add = Semantics(
        button: true,
        label: '${d.name} für ${eur(d.price)} anschreiben',
        excludeSemantics: true,
        onTap: () => _add(p, d),
        child: InkWell(
          key: ValueKey('add-${d.name}'),
          onTap: () => _add(p, d),
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, big ? 18 : 12, 0, big ? 18 : 12),
            child: Row(
              children: [
                CustomPaint(
                  size: big ? const Size(41, 48) : const Size(32, 38),
                  painter: GlasPainter(glasOf(d.name), ink),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        big && mine.isNotEmpty ? 'Noch mal ${d.name}' : d.name,
                        style: ui(big ? 20 : 17, w: 800, color: ink),
                      ),
                      Text(eur(d.price), style: ui(16, color: ink)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      final tools = [
        if (mine.isNotEmpty) ...[
          IconButton(
            tooltip: '${d.name}: einen Strich weg',
            onPressed: () => _strike(p, mine.last),
            icon: Icon(Icons.remove, color: ink),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 26),
            child: Text(
              '${mine.length}',
              textAlign: TextAlign.center,
              style: ui(22, w: 800, color: ink),
            ),
          ),
        ],
        IconButton(
          tooltip: '${d.name} bearbeiten',
          onPressed: () => sheet(context, DrinkSheet(s, p, d)),
          icon: Icon(Icons.edit_outlined, size: 21, color: ink),
        ),
      ];
      return huge
          ? Column(
              children: [
                add,
                Row(mainAxisAlignment: MainAxisAlignment.end, children: tools),
              ],
            )
          : Row(
              children: [
                Expanded(child: add),
                ...tools,
              ],
            );
    }

    Widget box(Color c, Widget child) => Material(
      color: c,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
    return Column(
      children: [
        if (fav != null) ...[
          box(Look.red, row(fav, big: true)),
          const SizedBox(height: 12),
        ],
        box(
          l.foam,
          Column(
            children: [
              for (final d in p.drinks)
                if (d != fav) ...[row(d), Divider(height: 1, color: l.line)],
              InkWell(
                onTap: () => sheet(context, DrinkSheet(s, p, null)),
                child: SizedBox(
                  height: 58,
                  width: double.infinity,
                  child: Center(
                    child: Text(
                      '+ Getränk oder Essen',
                      style: ui(17, w: 800, color: l.ink),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class Coaster extends StatefulWidget {
  const Coaster({
    super.key,
    required this.title,
    required this.sum,
    required this.note,
    required this.n,
    this.onTap,
  });
  final String title, note;
  final int? sum;
  final int n;
  final VoidCallback? onTap;
  @override
  State<Coaster> createState() => _CoasterState();
}

class _CoasterState extends State<Coaster> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
    value: 1,
  );

  @override
  void didUpdateWidget(Coaster old) {
    super.didUpdateWidget(old);
    if (widget.n == old.n + 1 && widget.title == old.title) {
      MediaQuery.disableAnimationsOf(context)
          ? _c.value = 1
          : _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    button: widget.onTap != null,
    label:
        '${widget.title}, ${widget.note}${widget.sum == null ? '' : ', ${eur(widget.sum!)}'}',
    excludeSemantics: true,
    onTap: widget.onTap,
    child: GestureDetector(
      onTap: widget.onTap,
      child: AspectRatio(
        aspectRatio: 1,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, child) => CustomPaint(
            painter: CoasterPainter(
              widget.n,
              _c.value,
              Look.of(context).shadow,
            ),
            child: child,
          ),
          child: FractionallySizedBox(
            widthFactor: .54,
            heightFactor: .46,
            child: FittedBox(
              child: SizedBox(
                width: 200,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      widget.title,
                      textAlign: TextAlign.center,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      textScaler: TextScaler.noScaling,
                      style: brew(
                        widget.title.length > 22 ? 25 : 31,
                        color: Colors.white,
                      ),
                    ),
                    if (widget.sum != null)
                      FittedBox(
                        child: Text(
                          eur(widget.sum!),
                          textScaler: TextScaler.noScaling,
                          style: ui(42, w: 800, color: Colors.white),
                        ),
                      ),
                    Text(
                      widget.note,
                      textAlign: TextAlign.center,
                      textScaler: TextScaler.noScaling,
                      style: ui(16, w: 600, color: Colors.white),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
