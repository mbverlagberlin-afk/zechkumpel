import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

/// fehlt: Die App könnte sich von selbst aktualisieren, darf aber noch nicht installieren.
typedef AppInfo = ({
  String version,
  int build,
  bool store,
  bool fehlt,
  String ordner,
});

/// Beschreibung der neuesten Fassung, liegt als version.json neben der APK.
class Neuheit {
  Neuheit(this.version, this.build, this.apk, this.sha256, this.neu);
  final String version, sha256;
  final int build;
  final Uri apk;
  final List<String> neu;

  static Neuheit parse(String body) {
    final j = jsonDecode(body) as Map;
    final u = Uri.parse(j['apk'] as String);
    // Nur Dateien von der eigenen Update-Adresse annehmen.
    if (!u.toString().startsWith(Handy.basis)) {
      throw const FormatException('fremde Adresse');
    }
    return Neuheit(
      j['version'] as String,
      j['build'] as int,
      u,
      (j['sha256'] as String).toLowerCase(),
      [for (final x in j['neu'] as List) x as String],
    );
  }
}

/// Werbebanner von oneberlinmedia.de. Welches läuft, entscheidet die Webseite.
/// [seite] zeigt das Banner so, wie es auf der Webseite angelegt ist.
typedef Werbung = ({
  int nr,
  String marke,
  String titel,
  String url,
  String seite,
});

/// Alles, was nur das Handy selbst kann: Widgets und Updates. In Tests austauschbar.
class Handy {
  Handy({http.Client? client}) : _http = client ?? http.Client();

  /// Eigene Update-Adresse. Nur der Test auf GitHub setzt eine andere.
  static const basis = String.fromEnvironment(
    'UPDATE_BASIS',
    defaultValue: 'https://raw.githubusercontent.com/mbverlagberlin-afk/zechkumpel/main/update/',
  );

  /// Fassung für den Play Store, dort laufen die Updates über Googles Update-Funktion.
  static const play = bool.fromEnvironment('PLAY');
  static final adresse = Uri.parse('${basis}version.json');
  static const _k = MethodChannel('zechkumpel/handy');
  final http.Client _http;

  bool get android => defaultTargetPlatform == TargetPlatform.android;

  void beiAenderung(VoidCallback f) {
    if (!android) return;
    _k.setMethodCallHandler((c) async {
      if (c.method == 'geaendert') f();
    });
  }

  Future<void> widgetsAuffrischen() async {
    if (!android) return;
    try {
      await _k.invokeMethod<void>('auffrischen');
    } catch (_) {}
  }

  Future<bool> anheften(String art) async {
    try {
      return await _k.invokeMethod<bool>('anheften', art) ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<AppInfo?> info() async {
    if (!android) return null;
    try {
      final m = (await _k.invokeMapMethod<String, Object?>('info'))!;
      return (
        version: m['version'] as String,
        build: m['build'] as int,
        store: m['store'] as bool,
        fehlt: m['fehlt'] as bool,
        ordner: m['ordner'] as String,
      );
    } catch (_) {
      return null;
    }
  }

  /// null heißt: Es gibt nichts Neueres. Fehler gehen an den Aufrufer.
  Future<Neuheit?> suchen(AppInfo i) async {
    if (play) return null;
    final r = await _http.get(adresse).timeout(const Duration(seconds: 12));
    if (r.statusCode != 200) throw HttpException('HTTP ${r.statusCode}');
    final n = Neuheit.parse(utf8.decode(r.bodyBytes));
    return n.build > i.build ? n : null;
  }

  static const _seite = 'https://oneberlinmedia.de/wp-json/';
  Werbung? _werbung;
  DateTime? _werbungBis;
  int? _gezaehlt;

  /// Holt das Banner, höchstens alle 10 Minuten. Daten aus der App gehen nicht mit.
  /// Ein Popup oder eine Leiste zeigt Android selbst über der App.
  Future<Werbung?> werbung() async {
    final bis = _werbungBis;
    if (bis != null && DateTime.now().isBefore(bis)) return _werbung;
    var gilt = const Duration(minutes: 5);
    Werbung? neu;
    try {
      final r = await _post('holdir-plus/v1/banner', {
        'form': 'handy',
        'live': true,
      });
      if (r.statusCode == 200) {
        gilt = const Duration(minutes: 10);
        final j = jsonDecode(utf8.decode(r.bodyBytes)) as Map;
        final b = j['banner'], f = j['fenster'];
        if (b is Map && _eigen(b)) {
          neu = (
            nr: b['ad'] as int,
            marke: b['label'] as String,
            titel: b['title'] as String,
            url: b['url'] as String,
            seite: b['seite'] as String,
          );
        }
        if (f is Map && _eigen(f)) await _fenster(jsonEncode(f));
      }
    } catch (_) {}
    _werbungBis = DateTime.now().add(gilt);
    return _werbung = neu;
  }

  static bool _eigen(Map<dynamic, dynamic> b) => [
    b['url'],
    b['seite'],
  ].every((u) => '$u'.startsWith('https://oneberlinmedia.de/'));

  Future<void> _fenster(String daten) async {
    try {
      await _k.invokeMethod<void>('werbefenster', daten);
    } catch (_) {}
  }

  /// Zählt die Einblendung, je Banner einmal pro Start der App.
  Future<void> gesehen(Werbung w) async {
    if (_gezaehlt == w.nr) return;
    _gezaehlt = w.nr;
    try {
      await _post('onestream/v1/hit', {'kind': 'view', 'id': w.nr});
    } catch (_) {}
  }

  Future<http.Response> _post(String pfad, Map<String, Object> daten) => _http
      .post(
        Uri.parse('$_seite$pfad'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(daten),
      )
      .timeout(const Duration(seconds: 12));

  /// Öffnet eine Seite im Browser.
  Future<void> oeffnen(String url) async {
    try {
      await _k.invokeMethod<void>('oeffnen', url);
    } catch (_) {}
  }

  /// Lädt die neue Fassung und prüft, ob sie vollständig angekommen ist.
  Future<File> laden(Neuheit n, AppInfo i, ValueChanged<double> fort) async {
    final f = File('${i.ordner}/Zechkumpel.apk');
    final r = await _http
        .send(http.Request('GET', n.apk))
        .timeout(const Duration(seconds: 20));
    if (r.statusCode != 200) throw HttpException('HTTP ${r.statusCode}');
    final out = f.openWrite();
    var da = 0;
    try {
      await for (final b in r.stream.timeout(const Duration(seconds: 30))) {
        out.add(b);
        da += b.length;
        final ganz = r.contentLength ?? 0;
        if (ganz > 0) fort(da / ganz);
      }
    } finally {
      await out.close();
    }
    if ((await sha256.bind(f.openRead()).first).toString() != n.sha256) {
      await f.delete();
      throw const FormatException('Prüfsumme');
    }
    return f;
  }

  /// Play Store: true heißt, es gibt etwas Neues und Googles Fenster geht auf.
  Future<bool> playUpdate() async =>
      (await _k.invokeMethod<bool>('playUpdate'))!;

  /// Schaltet Updates im Hintergrund ein oder aus.
  Future<void> auto(bool an) async {
    if (!android || play) return;
    try {
      await _k.invokeMethod<void>('auto', {'an': an, 'basis': basis});
    } catch (_) {}
  }

  /// Öffnet die Seite, auf der man Zechkumpel das Installieren erlaubt.
  Future<void> erlauben() async {
    try {
      await _k.invokeMethod<void>('erlauben');
    } catch (_) {}
  }

  /// Fertig, sobald Android nachfragt. Ohne Rückfrage beendet das Update die App.
  Future<void> installieren(File f) =>
      _k.invokeMethod<void>('installieren', f.path);
}
