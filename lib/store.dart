import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Alle Beträge sind ganze Cent.
String eur(int cent) {
  final s = (cent.abs() ~/ 100).toString().replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+$)'),
    (m) => '${m[1]}.',
  );
  return '${cent < 0 ? '−' : ''}$s,${(cent.abs() % 100).toString().padLeft(2, '0')}\u00a0€';
}

String plain(int cent) =>
    '${cent ~/ 100},${(cent % 100).toString().padLeft(2, '0')}';

/// "4,80", "4.8" und "4 €" werden zu Cent, alles andere zu null.
int? cents(String text) {
  final s = text.replaceAll(RegExp(r'[€\s]'), '').replaceAll(',', '.');
  final m = RegExp(r'^(\d{1,4})(?:\.(\d{1,2}))?$').firstMatch(s);
  if (m == null) return null;
  return int.parse(m[1]!) * 100 + int.parse((m[2] ?? '').padRight(2, '0'));
}

typedef Pos = ({double lat, double lon});

double meters(Pos a, Pos b) {
  const r = pi / 180;
  final x = (b.lon - a.lon) * r * cos((a.lat + b.lat) / 2 * r);
  final y = (b.lat - a.lat) * r;
  return sqrt(x * x + y * y) * 6371000;
}

class Drink {
  Drink(this.id, this.name, this.price);
  Drink.of(Map j) : this(j['id'], j['name'], j['price']);
  final String id;
  String name;
  int price;
  Map toJson() => {'id': id, 'name': name, 'price': price};
}

class Place {
  Place(this.id, this.name, {List<Drink>? drinks, this.fav, this.pos})
    : drinks = drinks ?? [];
  Place.of(Map j)
    : this(
        j['id'],
        j['name'],
        fav: j['fav'],
        drinks: [for (final d in j['drinks']) Drink.of(d)],
        pos: j['lat'] == null
            ? null
            : (
                lat: (j['lat'] as num).toDouble(),
                lon: (j['lon'] as num).toDouble(),
              ),
      );
  final String id;
  String name;
  List<Drink> drinks;
  String? fav;
  Pos? pos;
  Map toJson() => {
    'id': id,
    'name': name,
    'fav': fav,
    'drinks': drinks,
    'lat': pos?.lat,
    'lon': pos?.lon,
  };
}

class Item {
  Item(this.drink, this.name, this.price, this.at);
  Item.of(Map j)
    : this(
        j['drink'],
        j['name'],
        j['price'],
        DateTime.fromMillisecondsSinceEpoch(j['at']),
      );
  final String drink;
  String name;
  int price;
  final DateTime at;
  Map toJson() => {
    'drink': drink,
    'name': name,
    'price': price,
    'at': at.millisecondsSinceEpoch,
  };
}

class Deckel {
  Deckel(this.id, this.place, this.name, this.opened);
  Deckel.of(Map j)
    : id = j['id'],
      place = j['place'],
      name = j['name'],
      opened = DateTime.fromMillisecondsSinceEpoch(j['opened']),
      closed = j['closed'] == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(j['closed']),
      tip = j['tip'],
      split = j['split'],
      items = [for (final i in j['items']) Item.of(i)];
  final String id, place;
  String name;
  DateTime opened;
  DateTime? closed;
  int tip = 0, split = 1;
  List<Item> items = [];
  int get sum => items.fold(0, (s, i) => s + i.price);
  int get paid => sum + tip;

  /// Gleiche Posten zusammengefasst.
  List<({String name, int price, int n})> get lines {
    final m = <(String, int), int>{};
    for (final i in items) {
      m.update((i.name, i.price), (n) => n + 1, ifAbsent: () => 1);
    }
    return [
      for (final e in m.entries) (name: e.key.$1, price: e.key.$2, n: e.value),
    ];
  }

  Map toJson() => {
    'id': id,
    'place': place,
    'name': name,
    'opened': opened.millisecondsSinceEpoch,
    'closed': closed?.millisecondsSinceEpoch,
    'tip': tip,
    'split': split,
    'items': items,
  };
}

class Store extends ChangeNotifier {
  Store(this._prefs) {
    _lesen(_prefs.getString(_key));
  }

  void _lesen(String? raw) {
    _raw = raw;
    if (raw == null) return;
    try {
      final j = jsonDecode(raw) as Map;
      final p = [for (final x in j['places']) Place.of(x)];
      final d = [for (final x in j['deckel']) Deckel.of(x)];
      places = p;
      deckel = d;
      current = j['current'];
    } catch (_) {
      // Unlesbaren Stand aufheben statt überschreiben.
      _prefs.setString('$_key-defekt', raw);
    }
  }

  static const _key = 'stand-1';
  String? _raw;

  /// Wird gerufen, sobald ein neuer Stand sicher gespeichert ist.
  VoidCallback? gespeichert;

  bool get autoUpdate => _prefs.getBool('auto-update') ?? true;
  set autoUpdate(bool v) => _prefs.setBool('auto-update', v);
  final SharedPreferences _prefs;
  List<Place> places = [];
  List<Deckel> deckel = [];
  String? current;
  static final _rnd = Random();
  static String id() =>
      '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}${_rnd.nextInt(1 << 30).toRadixString(36)}';

  void save() {
    final raw = _raw = jsonEncode({
      'places': places,
      'deckel': deckel,
      'current': current,
    });
    _prefs.setString(_key, raw).then((_) => gespeichert?.call());
    notifyListeners();
  }

  /// Übernimmt Striche, die ein Widget gemacht hat. true, wenn es welche gab.
  Future<bool> nachladen() async {
    String? vorher;
    do {
      vorher = _raw;
      await _prefs.reload();
      // Wurde währenddessen hier gespeichert, noch einmal lesen.
    } while (vorher != _raw);
    final raw = _prefs.getString(_key);
    if (raw == null || raw == _raw) return false;
    _lesen(raw);
    notifyListeners();
    return true;
  }

  Place? get place =>
      places.where((p) => p.id == current).firstOrNull ?? places.firstOrNull;
  Deckel? open(Place p) =>
      deckel.where((d) => d.place == p.id && d.closed == null).firstOrNull;
  List<Deckel> get old =>
      deckel.where((d) => d.closed != null).toList()
        ..sort((a, b) => b.closed!.compareTo(a.closed!));

  /// Alphabetisch oder, wenn der Standort bekannt ist, nach Entfernung.
  List<Place> sorted(Pos? me) {
    double d(Place p) =>
        me == null || p.pos == null ? double.infinity : meters(me, p.pos!);
    return [...places]..sort((a, b) {
      final c = d(a).compareTo(d(b));
      return c != 0 ? c : a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
  }

  Item add(Place p, Drink d) {
    final now = DateTime.now();
    var t = open(p);
    if (t == null) deckel.add(t = Deckel(id(), p.id, p.name, now));
    if (t.items.isEmpty) t.opened = now;
    final i = Item(d.id, d.name, d.price, now);
    t.items.add(i);
    save();
    return i;
  }

  void removePlace(Place p) {
    places.remove(p);
    deckel.removeWhere((d) => d.place == p.id && d.items.isEmpty);
    save();
  }

  /// Korrekturen am Getränk gelten auch für den offenen Deckel.
  void editDrink(Place p, Drink d, String name, int price) {
    d
      ..name = name
      ..price = price;
    for (final i in open(p)?.items ?? <Item>[]) {
      if (i.drink == d.id) {
        i
          ..name = name
          ..price = price;
      }
    }
  }
}
