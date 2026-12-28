import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:zechkumpel/banner.dart';
import 'package:zechkumpel/handy.dart';
import 'package:zechkumpel/look.dart';
import 'package:zechkumpel/main.dart';
import 'package:zechkumpel/ort.dart';
import 'package:zechkumpel/store.dart';

class FakeOrt extends Ort {
  FakeOrt(this.pos, {this.fail = false});
  Pos? pos;
  bool fail;
  @override
  Future<Pos?> find({required bool ask}) async => pos;
  @override
  Future<List<({String name, double m})>> near(Pos me) async =>
      fail ? throw StateError('offline') : [(name: 'Zum Anker', m: 40)];
}

class FakeHandy extends Handy {
  FakeHandy({this.neu, this.kaputt = false, this.pin = true});
  Neuheit? neu;
  bool kaputt, pin, fehlt = false, store = false, playNeu = false;
  int gesucht = 0;
  final auto_ = <bool>[];
  int erlaubt = 0;
  int aufgefrischt = 0;
  final angeheftet = <String>[], installiert = <String>[];
  late VoidCallback aenderung;
  @override
  void beiAenderung(VoidCallback f) => aenderung = f;
  @override
  Future<void> widgetsAuffrischen() async => aufgefrischt++;
  @override
  Future<bool> anheften(String art) async {
    angeheftet.add(art);
    return pin;
  }

  Werbung? banner;
  final geoeffnet = <String>[];
  @override
  Future<Werbung?> werbung() async => banner;
  @override
  Future<void> gesehen(Werbung w) async {}
  @override
  Future<void> oeffnen(String url) async => geoeffnet.add(url);
  @override
  Future<void> auto(bool an) async => auto_.add(an);
  @override
  Future<void> erlauben() async {
    erlaubt++;
    fehlt = false;
  }

  @override
  Future<AppInfo?> info() async =>
      (version: '1.1.0', build: 2, store: store, fehlt: fehlt, ordner: '/tmp');
  @override
  Future<bool> playUpdate() async {
    gesucht++;
    return kaputt ? throw const HttpException('404') : playNeu;
  }

  @override
  Future<Neuheit?> suchen(AppInfo i) async =>
      kaputt ? throw const HttpException('404') : neu;
  @override
  Future<File> laden(Neuheit n, AppInfo i, ValueChanged<double> f) async {
    f(.5);
    if (kaputt) throw const FormatException('Prüfsumme');
    return File('/tmp/Zechkumpel.apk');
  }

  @override
  Future<void> installieren(File f) async => installiert.add(f.path);
}

String manifest(int build, String sha, [String? apk]) => jsonEncode({
  'version': '1.2.0',
  'build': build,
  'apk': apk ?? '${Handy.basis}Zechkumpel-1.2.0.apk',
  'sha256': sha,
  'neu': ['Schönere Gläser', 'Neues Widget'],
});

Future<Store> fresh([Map<String, Object> v = const {}]) async {
  SharedPreferences.setMockInitialValues(v);
  return Store(await SharedPreferences.getInstance());
}

const shots = bool.fromEnvironment('shots');
Future<void> shot(WidgetTester t, String n) async {
  if (shots) {
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('bilder/$n.png'),
    );
  }
}

void main() {
  setUpAll(() async {
    for (final (f, p) in [
      ('Figtree', 'assets/Figtree.ttf'),
      ('GrenzeGotisch', 'assets/GrenzeGotisch.ttf'),
      (
        'MaterialIcons',
        '${Platform.environment['FLUTTER_ROOT'] ?? '/opt/fl/flutter'}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
      ),
    ]) {
      final b = File(p).readAsBytesSync();
      await (FontLoader(
        f,
      )..addFont(Future.value(ByteData.sublistView(b)))).load();
    }
  });
  void phone(WidgetTester t, [Size s = const Size(390, 844)]) {
    t.view
      ..physicalSize = s * 2
      ..devicePixelRatio = 2;
    addTearDown(t.view.reset);
  }

  Finder field(String k) => find.byKey(Key(k));

  test('Geld', () {
    expect(cents('4,80'), 480);
    expect(cents('4.8 €'), 480);
    expect(cents('4'), 400);
    expect(cents('0,05'), 5);
    for (final x in ['', '4,805', 'x', '-1', ',5']) {
      expect(cents(x), null, reason: x);
    }
    expect(eur(123456), '1.234,56\u00a0€');
    expect(eur(5), '0,05\u00a0€');
  });
  test('Overpass-Antwort', () {
    final r = Ort.parse(
      '{"elements":[{"center":{"lat":52.502,"lon":13.4},"tags":{"name":"B"}},{"lat":52.5,"lon":13.4,"tags":{"name":"Ä"}}]}',
      (lat: 52.5, lon: 13.4),
    );
    expect(r.map((x) => x.name), ['Ä', 'B']);
    expect(r[1].m, closeTo(222, 2));
  });
  test('Symbole', () {
    expect(glasOf('Pils 0,5'), Glas.bier);
    expect(glasOf('Hefeweizen'), Glas.weizen);
    expect(glasOf('Rotwein'), Glas.wein);
    expect(glasOf('Kurzer'), Glas.kurz);
    expect(glasOf('Currywurst'), Glas.teller);
  });
  test('Defekter Stand geht nicht verloren', () async {
    final s = await fresh({'stand-1': '{kaputt'});
    s.save();
    expect(
      (await SharedPreferences.getInstance()).getString('stand-1-defekt'),
      '{kaputt',
    );
  });

  testWidgets('Ein Abend von der Kneipe bis zur Rechnung', (t) async {
    phone(t);
    final s = await fresh();
    await t.pumpWidget(ZechkumpelApp(s, FakeHandy(), ort: FakeOrt(null)));
    await t.pumpAndSettle();
    await shot(t, '1-start');
    await t.enterText(field('kneipe'), 'Zur alten Linde');
    await t.enterText(field('lieblings'), 'Pils 0,5');
    await t.enterText(field('preis'), '4,8x');
    Future<void> tap(Finder f) async {
      await t.ensureVisible(f);
      await t.pumpAndSettle();
      await t.tap(f);
      await t.pumpAndSettle();
    }

    await tap(find.text('Deckel anfangen'));
    expect(find.text('Was kostet es? Zum Beispiel 4,80.'), findsOneWidget);
    await t.enterText(field('preis'), '4,80');
    await tap(find.text('Deckel anfangen'));
    for (final (n, p) in [
      ('Kurzer', '3'),
      ('Weizen 0,5', '5.20'),
      ('Currywurst', '6,50'),
    ]) {
      await tap(find.text('+ Getränk oder Essen'));
      await t.enterText(field('getraenk'), n);
      await t.enterText(field('preis'), p);
      await t.pump();
      if (n == 'Kurzer') await shot(t, '2-getraenk');
      await tap(find.text('Auf die Karte'));
    }
    for (var i = 0; i < 7; i++) {
      await tap(find.byKey(const Key('add-Pils 0,5')));
    }
    await tap(find.text('Rückgängig'));
    expect(s.open(s.place!)!.sum, 6 * 480);
    await tap(find.byKey(const Key('add-Kurzer')));
    await tap(find.byKey(const Key('add-Kurzer')));
    await tap(find.byTooltip('Kurzer: einen Strich weg'));
    await tap(find.byKey(const Key('add-Currywurst')));
    expect(find.text(eur(6 * 480 + 300 + 650)), findsOneWidget);
    await t.pump(const Duration(seconds: 6));
    await t.pumpAndSettle();
    await t.drag(find.byType(SingleChildScrollView), const Offset(0, 900));
    await t.pumpAndSettle();
    await shot(t, '3-deckel');

    // Preis korrigieren wirkt auf den offenen Deckel
    s.editDrink(s.place!, s.place!.drinks[1], 'Kurzer', 350);
    s.save();
    expect(s.open(s.place!)!.sum, 6 * 480 + 350 + 650); // 38,80

    // alles übersteht einen Neustart
    final again = Store(await SharedPreferences.getInstance());
    expect(again.open(again.place!)!.sum, 3880);

    await tap(find.text('Zahlen, bitte'));
    await tap(find.text('Auf ${eur(4300)}'));
    await tap(find.byTooltip('Eine Person mehr'));
    await tap(find.byTooltip('Eine Person mehr'));
    expect(find.text('${eur(1434)} pro Person, aufgerundet'), findsOneWidget);
    await shot(t, '4-zahlen');
    await tap(find.text('Bezahlt, Deckel ist zu'));
    expect(s.open(s.place!), null);
    expect(s.old.single.paid, 4300);
    await tap(find.text('Alte Deckel'));
    expect(find.text(eur(4300)), findsNWidgets(2));
    await tap(find.textContaining('8 Striche'));
    expect(find.text('Trinkgeld'), findsOneWidget);
    await tap(find.text('Deckel löschen'));
    expect(s.old, isEmpty);
    await tap(find.text('Rückgängig'));
    expect(s.old.length, 1);
  });

  testWidgets('Werbebanner auf der Startseite', (t) async {
    phone(t);
    final h = FakeHandy()
      ..banner = (
        nr: 7,
        marke: 'Eigenwerbung',
        titel: 'Testbanner',
        url: 'https://oneberlinmedia.de/?zhk_klick=7',
        seite: 'https://oneberlinmedia.de/?zhk_live=7',
      );
    await t.pumpWidget(ZechkumpelApp(await fresh(), h, ort: FakeOrt(null)));
    await t.pumpAndSettle();
    // Beschriftung erst, wenn die Bannerseite ihre Höhe gemeldet hat
    expect(find.text('Eigenwerbung'), findsNothing);
    final platz = t.state(find.byType(Bannerplatz)) as dynamic;
    platz.melden('hoehe', 150);
    await t.pump();
    expect(find.text('Eigenwerbung'), findsOneWidget);
    expect(t.getSize(find.byKey(const ValueKey('banner'))).height, 150);
    platz.melden('tippen');
    expect(h.geoeffnet, ['https://oneberlinmedia.de/?zhk_klick=7']);
  });

  test('Werbebanner holen und zählen, Fenster bleiben weg', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final rufe = <String>[], handy = <String>[];
    final bote =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const k = MethodChannel('zechkumpel/handy');
    bote.setMockMethodCallHandler(k, (r) async {
      handy.add(r.method);
      return null;
    });
    addTearDown(() => bote.setMockMethodCallHandler(k, null));
    final h = Handy(
      client: MockClient((r) async {
        rufe.add(r.url.path);
        if (r.url.path.endsWith('hit')) return http.Response('{}', 200);
        return http.Response(
          '{"banner":{"ad":7,"label":"Anzeige","title":"T","url":"https://oneberlinmedia.de/x","seite":"https://oneberlinmedia.de/?zhk_live=7"},'
          '"fenster":{"ad":8,"art":"popup","url":"https://oneberlinmedia.de/y","seite":"https://oneberlinmedia.de/?zhk_live=8"}}',
          200,
        );
      }),
    );
    final w = (await h.werbung())!;
    expect(w.nr, 7);
    expect(handy, isEmpty);
    await h.werbung();
    await h.gesehen(w);
    await h.gesehen(w);
    expect(rufe.length, 2);
    final leer = Handy(
      client: MockClient((_) async => http.Response('{"banner":null}', 200)),
    );
    expect(await leer.werbung(), null);
  });

  testWidgets('Standort schlägt den richtigen Deckel auf', (t) async {
    phone(t);
    final s = await fresh(), o = FakeOrt((lat: 52.5, lon: 13.4));
    s.places = [
      Place('a', 'Linde', pos: (lat: 52.5001, lon: 13.4)),
      Place('b', 'Bar B', pos: (lat: 52.6, lon: 13.4)),
    ];
    s.current = 'b';
    await t.pumpWidget(ZechkumpelApp(s, FakeHandy(), ort: o));
    await t.pumpAndSettle();
    expect(s.place!.id, 'a');
    await t.tap(find.text('Zurück'));
    await t.pumpAndSettle();
    expect(s.place!.id, 'b');
    // zu weit weg: nichts passiert
    o.pos = (lat: 52.55, lon: 13.4);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pumpAndSettle();
    expect(s.place!.id, 'b');
  });

  testWidgets('Kneipensuche, auch offline', (t) async {
    phone(t);
    final s = await fresh(), o = FakeOrt((lat: 52.5, lon: 13.4), fail: true);
    await t.pumpWidget(ZechkumpelApp(s, FakeHandy(), ort: o));
    Future<void> tap(Finder f) async {
      await t.ensureVisible(f);
      await t.pumpAndSettle();
      await t.tap(f);
      await t.pumpAndSettle();
    }

    await tap(find.text('Kneipen in der Nähe suchen'));
    expect(find.textContaining('Suche klappt gerade nicht'), findsOneWidget);
    o.fail = false;
    await tap(find.text('Kneipen in der Nähe suchen'));
    await tap(find.text('Zum Anker, 40 m'));
    await tap(find.text('Deckel anfangen'));
    expect(s.place!.name, 'Zum Anker');
    expect(s.place!.pos, isNotNull);
    // Neue Kneipe, dann löschen und zurückholen
    await tap(find.text('Zum Anker').first);
    await tap(find.text('Neue Kneipe'));
    await t.enterText(field('kneipe'), 'Bar B');
    await tap(find.text('Deckel anfangen'));
    expect(s.place!.name, 'Bar B');
    await tap(find.text('Bar B').first);
    await tap(find.byTooltip('Bar B bearbeiten'));
    await tap(find.text('Kneipe löschen'));
    expect(s.places.length, 1);
    await tap(find.text('Rückgängig'));
    expect(s.place!.name, 'Bar B');
  });

  test('Update: suchen, laden, prüfen', () async {
    final apk = utf8.encode('neue App' * 1000),
        ordner = Directory.systemTemp.createTempSync();
    final i = (
      version: '1.1.0',
      build: 2,
      store: false,
      fehlt: false,
      ordner: ordner.path,
    );
    var antwort = manifest(3, sha256.convert(apk).toString());
    var status = 200;
    final h = Handy(
      client: MockClient(
        (r) async => r.url == Handy.adresse
            ? http.Response.bytes(utf8.encode(antwort), status)
            : http.Response.bytes(apk, 200),
      ),
    );
    final n = (await h.suchen(i))!;
    expect(n.neu.first, 'Schönere Gläser');
    final f = await h.laden(n, i, (_) {});
    expect(f.readAsBytesSync(), apk);
    antwort = manifest(3, 'falsch');
    await expectLater(
      h.laden((await h.suchen(i))!, i, (_) {}),
      throwsFormatException,
    );
    expect(f.existsSync(), false);
    antwort = manifest(2, 'x');
    expect(await h.suchen(i), null);
    antwort = manifest(3, 'x', 'https://example.com/Zechkumpel.apk');
    await expectLater(h.suchen(i), throwsFormatException);
    status = 404;
    await expectLater(h.suchen(i), throwsA(isA<HttpException>()));
  });

  testWidgets('Update und Widgets in der App', (t) async {
    phone(t);
    final s = await fresh();
    s.places = [
      Place('a', 'Linde', drinks: [Drink('1', 'Pils', 480)], fav: '1'),
    ];
    s.save();
    final h = FakeHandy(neu: Neuheit.parse(manifest(3, 'x')));
    await t.pumpWidget(ZechkumpelApp(s, h, ort: FakeOrt(null)));
    await t.pumpAndSettle();
    await t.tap(find.text('Ansehen'));
    await t.pumpAndSettle();
    expect(find.text('Neues Widget'), findsOneWidget);
    await shot(t, '8-update');
    h.kaputt = true;
    await t.tap(find.text('Jetzt aktualisieren'));
    await t.pumpAndSettle();
    expect(find.textContaining('nicht heil an'), findsOneWidget);
    h.kaputt = false;
    await t.tap(find.text('Jetzt aktualisieren'));
    await t.pumpAndSettle();
    expect(h.installiert.length, 1);
    await t.tap(find.text('Schließen'));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Mehr, Update verfügbar'));
    await t.pumpAndSettle();
    expect(find.text('Zechkumpel 1.2.0 ist da'), findsOneWidget);
    await shot(t, '9-mehr');
    await t.tap(find.text('Widgets'));
    await t.pumpAndSettle();
    expect(find.byType(Image), findsNWidgets(3));
    await t.runAsync(() async {
      for (final e in find.byType(Image).evaluate()) {
        await precacheImage((e.widget as Image).image, e);
      }
    });
    await t.pumpAndSettle();
    await shot(t, '10-widgets');
    h.pin = false;
    await t.ensureVisible(find.byKey(const ValueKey('pin-karte')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('pin-karte')));
    await t.pumpAndSettle();
    expect(h.angeheftet, ['karte']);
    expect(find.textContaining('nur von Hand an'), findsOneWidget);
  });

  testWidgets('Abgeschaltete Suche bleibt still', (t) async {
    phone(t);
    final s = await fresh();
    s.places = [Place('a', 'Linde')];
    s.autoUpdate = false;
    await t.pumpWidget(
      ZechkumpelApp(
        s,
        FakeHandy(neu: Neuheit.parse(manifest(3, 'x'))),
        ort: FakeOrt(null),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Ansehen'), findsNothing);
    await t.tap(find.byTooltip('Mehr'));
    await t.pumpAndSettle();
    expect(find.text('Nach Updates suchen'), findsOneWidget);
  });

  testWidgets('Updates von selbst: einmal erlauben, abschalten', (t) async {
    phone(t);
    final s = await fresh();
    s.places = [Place('a', 'Linde')];
    final h = FakeHandy()..fehlt = true;
    await t.pumpWidget(ZechkumpelApp(s, h, ort: FakeOrt(null)));
    await t.pumpAndSettle();
    expect(h.auto_, [true]);
    await t.tap(find.byTooltip('Mehr'));
    await t.pumpAndSettle();
    await shot(t, '9-erlauben');
    await t.tap(find.text('Einmal erlauben'));
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pumpAndSettle();
    expect(h.erlaubt, 1);
    expect(find.text('Einmal erlauben'), findsNothing);
    await t.tap(find.text('Updates von selbst suchen und einspielen'));
    await t.pumpAndSettle();
    expect(h.auto_, [true, false]);
    expect(s.autoUpdate, false);
  });

  testWidgets('Strich vom Widget kommt in der App an', (t) async {
    phone(t);
    final s = await fresh();
    final d = Drink('2', 'Pils 0,5', 480),
        p = Place('a', 'Linde', drinks: [d], fav: '2');
    s.places = [p];
    s.add(p, d);
    final h = FakeHandy();
    await t.pumpWidget(ZechkumpelApp(s, h, ort: FakeOrt(null)));
    await t.pumpAndSettle();
    expect(h.aufgefrischt, greaterThan(0));
    await t.tap(find.text('Zahlen, bitte'));
    await t.pumpAndSettle();
    // So speichert android/.../Stand.kt
    final j = jsonDecode(File('test/vom_widget.json').readAsStringSync());
    SharedPreferences.setMockInitialValues({'stand-1': jsonEncode(j)});
    h.aenderung();
    await t.pumpAndSettle();
    expect(s.place!.name, 'Zur alten Linde');
    expect(s.open(s.place!)!.sum, 2400);
    expect(find.text('Bezahlt, Deckel ist zu'), findsNothing);
    await t.tap(find.byKey(const Key('add-Pils 0,5')));
    await t.pumpAndSettle();
    expect(s.open(s.place!)!.sum, 2880);
  });

  for (final (n, size, dark, scale) in [
    ('5-nacht', const Size(390, 844), true, 1.0),
    ('6-tablet', const Size(1024, 700), false, 1.0),
    ('7-gross', const Size(320, 640), false, 1.6),
  ]) {
    testWidgets('Passt: $n', (t) async {
      phone(t, size);
      t.platformDispatcher
        ..platformBrightnessTestValue = dark
            ? Brightness.dark
            : Brightness.light
        ..textScaleFactorTestValue = scale;
      addTearDown(t.platformDispatcher.clearAllTestValues);
      final s = await fresh();
      final d = [
        Drink('1', 'Helles 0,5', 460),
        Drink('2', 'Rotwein 0,2', 620),
        Drink('3', 'Kaffee', 280),
        Drink('4', 'Cola 0,3', 340),
      ];
      final p = Place(
        'a',
        'Gaststätte zum goldenen Hirschen',
        drinks: d,
        fav: '1',
      );
      s.places = [p];
      for (var i = 0; i < 23; i++) {
        s.add(p, d[i % 7 == 0 ? 1 : 0]);
      }
      await t.pumpWidget(ZechkumpelApp(s, FakeHandy(), ort: FakeOrt(null)));
      await t.pumpAndSettle();
      await shot(t, n);
      await t.tap(find.text('Zahlen, bitte'));
      await t.pumpAndSettle();
      expect(t.takeException(), null);
    });
  }

  testWidgets('Play Store: Updates laufen über Google', (t) async {
    phone(t);
    final s = await fresh(), h = FakeHandy()..store = true;
    s.places = [Place('a', 'Linde', drinks: [], fav: null)];
    await t.pumpWidget(ZechkumpelApp(s, h, ort: FakeOrt(null)));
    await t.pumpAndSettle();
    expect(h.gesucht, 1);
    await t.tap(find.byTooltip('Mehr'));
    await t.pumpAndSettle();
    await t.tap(find.text('Nach Updates suchen'));
    await t.pumpAndSettle();
    expect(find.text('Du hast die neueste Fassung.'), findsOneWidget);
    h.playNeu = true;
    await t.tap(find.text('Nach Updates suchen'));
    await t.pumpAndSettle();
    expect(find.text('Eine neue Fassung ist da'), findsOneWidget);
    expect(h.gesucht, 3);
  });

  testWidgets('Datenschutz steht in der App', (t) async {
    phone(t, const Size(320, 640));
    final s = await fresh();
    s.places = [Place('a', 'Linde', drinks: [], fav: null)];
    await t.pumpWidget(ZechkumpelApp(s, FakeHandy(), ort: FakeOrt(null)));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Mehr'));
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('Datenschutz'));
    await t.pumpAndSettle();
    await t.tap(find.text('Datenschutz'));
    await t.pumpAndSettle();
    expect(find.textContaining('overpass-api.de'), findsOneWidget);
    expect(find.textContaining('GitHub'), findsOneWidget);
    await shot(t, 'datenschutz');
    expect(t.takeException(), null);
  });

  // Bilder für den Play Store: flutter test --dart-define=shots=true --update-goldens --name Play-Bilder
  if (shots) {
    testWidgets('Play-Bilder', (t) async {
      phone(t);
      addTearDown(t.platformDispatcher.clearAllTestValues);
      final s = await fresh();
      final d = [
        Drink('1', 'Pils 0,5', 480),
        Drink('2', 'Currywurst', 650),
        Drink('3', 'Cola 0,3', 340),
        Drink('4', 'Kaffee', 280),
        Drink('5', 'Rotwein 0,2', 620),
      ];
      final p = Place('a', 'Zur alten Linde', drinks: d, fav: '1');
      s.places = [p];
      for (final i in [0, 1, 2, 0, 1, 3]) {
        s.add(p, d[i]);
      }
      Future<void> zeig(String n) async {
        await t.pumpAndSettle();
        await shot(t, n);
      }

      await t.pumpWidget(ZechkumpelApp(s, FakeHandy(), ort: FakeOrt(null)));
      await zeig('play-deckel');
      await t.tap(find.text('Zahlen, bitte'));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Eine Person mehr'));
      await zeig('play-rechnung');
      await t.tap(find.text('Schließen'));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Mehr'));
      await t.pumpAndSettle();
      await t.tap(find.text('Widgets'));
      await zeig('play-widgets');
      t.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      await t.tap(find.text('Schließen').last);
      await t.pumpAndSettle();
      if (find.text('Schließen').evaluate().isNotEmpty) {
        await t.tap(find.text('Schließen').last);
      }
      await zeig('play-nacht');
    });
  }
}
