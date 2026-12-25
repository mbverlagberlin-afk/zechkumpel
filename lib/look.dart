import 'dart:math';

import 'package:material_ui/material_ui.dart';

/// Farben: Helles am Tag, Dunkelbier in der Nacht.
class Look {
  const Look(
    this.beer,
    this.beer2,
    this.foam,
    this.ink,
    this.soft,
    this.line,
    this.chip,
    this.field,
    this.warn,
    this.shadow,
  );
  final Color beer, beer2, foam, ink, soft, line, chip, field, warn, shadow;
  static const red = Color(0xFFBF1722);
  static const gold = Color(0xFFF7B51C);
  static const day = Look(
    Color(0xFFF7B51C),
    Color(0xFFEC9A0C),
    Color(0xFFFFFDF7),
    Color(0xFF2C0F0B),
    Color(0xFF6D4A40),
    Color(0xFFEADFCE),
    Color(0xFFFBE9C0),
    Colors.white,
    Color(0xFFA8121C),
    Color(0x80A95F00),
  );
  static const night = Look(
    Color(0xFF6B2D0A),
    Color(0xFF4A1C06),
    Color(0xFF26120A),
    Color(0xFFFDEEDA),
    Color(0xFFD3B199),
    Color(0xFF4A2C1E),
    Color(0xFF43220F),
    Color(0xFF180A05),
    Color(0xFFFF9A94),
    Color(0x80250C02),
  );
  static Look of(BuildContext c) =>
      Theme.of(c).brightness == Brightness.dark ? night : day;
}

TextStyle brew(double size, {Color? color}) => TextStyle(
  fontFamily: 'GrenzeGotisch',
  fontWeight: FontWeight.w700,
  fontVariations: const [FontVariation('wght', 700)],
  fontSize: size,
  height: 1.05,
  color: color,
);
TextStyle ui(double size, {int w = 400, Color? color}) => TextStyle(
  fontFamily: 'Figtree',
  fontWeight: FontWeight.values[w ~/ 100 - 1],
  fontVariations: [FontVariation('wght', w.toDouble())],
  fontFeatures: const [FontFeature.tabularFigures()],
  fontSize: size,
  color: color,
);

/// Bier mit ein paar Perlen und der Schaumkante oben.
class BeerPainter extends CustomPainter {
  BeerPainter(this.l);
  final Look l;
  @override
  void paint(Canvas c, Size s) {
    final r = Offset.zero & s;
    c.clipRect(r);
    c.drawRect(
      r,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [l.beer, l.beer2],
        ).createShader(r),
    );
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = Colors.white.withValues(alpha: l == Look.day ? .5 : .18);
    for (var i = 0; i < 18; i++) {
      c.drawCircle(
        Offset(
          ((i * 37 + 7) % 100) / 100 * s.width,
          (12 + (i * 29) % 86) / 100 * s.height,
        ),
        3 + i % 4 * 2,
        p,
      );
    }
    final f = Paint()..color = l.foam;
    for (var x = 0.0; x < s.width + 40; x += 260) {
      for (final (dx, rad) in const [
        (-4.0, 16.0),
        (22.0, 22.0),
        (62.0, 27.0),
        (104.0, 18.0),
        (142.0, 30.0),
        (184.0, 20.0),
        (220.0, 25.0),
      ]) {
        c.drawCircle(Offset(x + dx, 0), rad, f);
      }
    }
  }

  @override
  bool shouldRepaint(BeerPainter o) => o.l != l;
}

/// Der Deckel. Der Wirt macht die Striche am Rand, jeder fünfte liegt quer.
class CoasterPainter extends CustomPainter {
  CoasterPainter(this.n, this.last, this.shadow);
  final int n;
  final double last;
  final Color shadow;
  @override
  void paint(Canvas c, Size s) {
    c.scale(s.width / 400);
    const m = Offset(200, 198);
    Paint fill(Color x) => Paint()..color = x;
    Paint line(Color x, double w) => Paint()
      ..color = x
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    c.drawCircle(const Offset(206, 212), 196, fill(shadow));
    c.drawCircle(const Offset(200, 203), 197, fill(const Color(0xFFCDBFA6)));
    c.drawCircle(m, 197, fill(const Color(0xFFFBF7EE)));
    c.drawCircle(m, 142, fill(Look.red));
    c.drawCircle(m, 133, line(Look.gold, 3));
    c.drawCircle(m, 126, line(Colors.white60, 1));
    // Ährenkranz unten
    for (final side in [-1, 1]) {
      for (var i = 0; i < 4; i++) {
        final deg = 90.0 + side * (13 + i * 11), a = deg * pi / 180;
        c.save();
        c.translate(m.dx + 111 * cos(a), m.dy + 111 * sin(a));
        c.rotate(a + pi / 2 + side * .42);
        c.drawOval(
          Rect.fromCenter(center: Offset.zero, width: 20, height: 9),
          fill(Look.gold),
        );
        c.restore();
      }
    }
    c.drawCircle(m + const Offset(0, 111), 5, fill(Look.gold));

    final groups = max(1, (n / 5).ceil());
    final w = min(22.0, 356 / groups), st = w / 6.2;
    Offset at(double deg, double r) {
      final a = (deg - 90) * pi / 180;
      return m + Offset(cos(a), sin(a)) * r;
    }

    final pencil = line(const Color(0xFF33363D), n > 160 ? 2.5 : 4);
    for (var i = 0; i < n; i++) {
      final b = (i ~/ 5) * w, j = i % 5, z = ((i * 7919) % 13 - 6) / 13;
      final (p, q) = j < 4
          ? (
              at(b + j * st + z * w / 22, 154 + z * 4),
              at(b + j * st - z * w / 22, 186 + z * 5),
            )
          : (at(b - st * .9, 158), at(b + st * 3.9, 183));
      c.drawLine(p, i == n - 1 ? Offset.lerp(p, q, last)! : q, pencil);
    }
  }

  @override
  bool shouldRepaint(CoasterPainter o) =>
      o.n != n || o.last != last || o.shadow != shadow;
}

enum Glas { bier, weizen, wein, kurz, soft, tasse, teller }

Glas glasOf(String name) {
  final n = name.toLowerCase();
  bool h(String r) => RegExp(r).hasMatch(n);
  if (h(
    'schnaps|korn|kurz|shot|obstler|jäger|wodka|vodka|rum\\b|whisk|kümmel|ouzo|grappa|likör|weinbrand',
  )) {
    return Glas.kurz;
  }
  if (h('cola|wasser|saft|limo|fanta|sprite|apfelschorle|tonic|mate')) {
    return Glas.soft;
  }
  if (h('wein|sekt|prosecco|riesling|aperol|spritz|schorle')) return Glas.wein;
  if (h('kaffee|espresso|cappu|\\btee|kakao')) return Glas.tasse;
  if (h(
    'pommes|wurst|schnitzel|burger|brez|suppe|salat|pizza|essen|toast|flamm|bulette|frika|nüsse',
  )) {
    return Glas.teller;
  }
  if (h('weizen|weiß|weiss|hefe')) return Glas.weizen;
  return Glas.bier;
}

class GlasPainter extends CustomPainter {
  GlasPainter(this.g, this.ink);
  final Glas g;
  final Color ink;
  @override
  void paint(Canvas c, Size s) {
    c.scale(s.width / 34, s.height / 40);
    final glass = Paint()..color = Colors.white.withValues(alpha: .55);
    final edge = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    void body(Path p, Path content, Color x) {
      c.drawPath(p, glass);
      c.save();
      c.clipPath(p);
      c.drawPath(content, Paint()..color = Color(x.toARGB32()));
      c.restore();
      c.drawPath(p, edge);
    }

    Path poly(List<double> v) => Path()
      ..addPolygon([
        for (var i = 0; i < v.length; i += 2) Offset(v[i], v[i + 1]),
      ], true);
    Path below(double y) => Path()..addRect(Rect.fromLTRB(0, y, 34, 40));
    void foam(double y) {
      final f = Path()
        ..addOval(Rect.fromCircle(center: Offset(10, y + 1), radius: 4.5))
        ..addOval(Rect.fromCircle(center: Offset(17, y - 1), radius: 5.5))
        ..addOval(Rect.fromCircle(center: Offset(24, y + 1), radius: 4.5));
      final one = Path.combine(
        PathOperation.union,
        f,
        Path()..addRRect(
          RRect.fromLTRBR(7, y, 27, y + 5, const Radius.circular(2.5)),
        ),
      );
      c.drawPath(one, Paint()..color = Colors.white);
      c.drawPath(one, edge..strokeWidth = 1.5);
    }

    switch (g) {
      case Glas.bier:
        body(
          poly([8, 7, 26, 7, 24, 38, 10, 38]),
          below(11),
          const Color(0xFFF0A010),
        );
        foam(7);
      case Glas.weizen:
        body(
          Path()
            ..moveTo(8, 7)
            ..lineTo(26, 7)
            ..cubicTo(27, 17, 22, 20, 22, 27)
            ..lineTo(23, 38)
            ..lineTo(11, 38)
            ..lineTo(12, 27)
            ..cubicTo(12, 20, 7, 17, 8, 7)
            ..close(),
          below(11),
          const Color(0xFFE88F12),
        );
        foam(7);
      case Glas.wein:
        body(
          Path()
            ..moveTo(9, 4)
            ..lineTo(25, 4)
            ..cubicTo(27, 14, 23, 21, 17, 21)
            ..cubicTo(11, 21, 7, 14, 9, 4)
            ..close(),
          below(11),
          const Color(0xFF9B1238),
        );
        c.drawLine(const Offset(17, 21), const Offset(17, 37), edge);
        c.drawLine(const Offset(10, 37), const Offset(24, 37), edge);
      case Glas.kurz:
        body(
          poly([8, 14, 26, 14, 23, 37, 11, 37]),
          below(20),
          const Color(0xFFD9A441),
        );
      case Glas.soft:
        body(
          poly([8, 8, 26, 8, 24, 38, 10, 38]),
          below(14),
          const Color(0xFF7A2B12),
        );
        c.drawLine(
          const Offset(18, 30),
          const Offset(22, 3),
          Paint()
            ..color = const Color(0xFFFF8A80)
            ..strokeWidth = 3
            ..strokeCap = StrokeCap.round,
        );
      case Glas.tasse:
        c.drawArc(
          const Rect.fromLTRB(20, 17, 31, 27),
          -pi / 2,
          pi,
          false,
          edge,
        );
        body(
          Path()..addRRect(
            RRect.fromLTRBAndCorners(
              5,
              14,
              25,
              34,
              bottomLeft: const Radius.circular(9),
              bottomRight: const Radius.circular(9),
            ),
          ),
          below(18),
          const Color(0xFF6A3517),
        );
        c.drawLine(const Offset(11, 9), const Offset(11, 5), edge);
        c.drawLine(const Offset(18, 9), const Offset(18, 5), edge);
      case Glas.teller:
        c.drawCircle(const Offset(17, 21), 15, glass);
        c.drawCircle(const Offset(17, 21), 15, edge);
        c.drawCircle(
          const Offset(17, 21),
          8,
          Paint()..color = const Color(0xFFD98324),
        );
    }
  }

  @override
  bool shouldRepaint(GlasPainter o) => o.g != g || o.ink != ink;
}
