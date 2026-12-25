import 'dart:convert';

import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

import 'store.dart';

/// Standort und Suche, in Tests austauschbar.
class Ort {
  const Ort();

  /// Fragt nur nach Erlaubnis, wenn [ask] gesetzt ist.
  Future<Pos?> find({required bool ask}) async {
    try {
      var p = await Geolocator.checkPermission();
      if (p == LocationPermission.denied && ask) {
        p = await Geolocator.requestPermission();
      }
      if (p != LocationPermission.always &&
          p != LocationPermission.whileInUse) {
        return null;
      }
      final g = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 12),
        ),
      );
      return (lat: g.latitude, lon: g.longitude);
    } catch (_) {
      return null;
    }
  }

  /// Lokale im Umkreis aus OpenStreetMap, auf etwa zehn Meter gerundet gefragt.
  Future<List<({String name, double m})>> near(Pos me) async {
    final q =
        '[out:json][timeout:10];nwr(around:250,${me.lat.toStringAsFixed(4)},${me.lon.toStringAsFixed(4)})'
        '[amenity~"^(pub|bar|biergarten|restaurant|cafe)\$"][name];out center 30;';
    final r = await http
        .post(
          Uri.parse('https://overpass-api.de/api/interpreter'),
          headers: {'User-Agent': 'Zechkumpel/1.0'},
          body: {'data': q},
        )
        .timeout(const Duration(seconds: 15));
    if (r.statusCode != 200) throw StateError('HTTP ${r.statusCode}');
    return parse(utf8.decode(r.bodyBytes), me);
  }

  static List<({String name, double m})> parse(String body, Pos me) {
    final out = <({String name, double m})>[];
    for (final e in jsonDecode(body)['elements'] as List) {
      final c = (e['center'] ?? e) as Map;
      out.add((
        name: e['tags']['name'] as String,
        m: meters(me, (
          lat: (c['lat'] as num).toDouble(),
          lon: (c['lon'] as num).toDouble(),
        )),
      ));
    }
    out.sort((a, b) => a.m.compareTo(b.m));
    return out.take(10).toList();
  }
}
