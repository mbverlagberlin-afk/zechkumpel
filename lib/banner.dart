import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'handy.dart';

/// Das Banner von der Webseite, mit Bewegung. Bis es geladen ist, bleibt der Platz leer.
class Bannerplatz extends StatefulWidget {
  const Bannerplatz({
    super.key,
    required this.werbung,
    required this.stil,
    required this.tippen,
    required this.gesehen,
  });

  final Werbung werbung;
  final TextStyle stil;
  final VoidCallback tippen, gesehen;

  @override
  State<Bannerplatz> createState() => _BannerplatzState();
}

class _BannerplatzState extends State<Bannerplatz> {
  double _hoehe = 0;
  MethodChannel? _k;

  void _da(int id) {
    final k = _k = MethodChannel('zechkumpel/banner/$id');
    k.setMethodCallHandler((ruf) async => melden(ruf.method, ruf.arguments));
  }

  /// Meldung der Bannerseite.
  @visibleForTesting
  void melden(String was, [Object? wert]) {
    if (!mounted) return;
    if (was == 'tippen') widget.tippen();
    if (was == 'hoehe') {
      final neu = (wert! as int).toDouble();
      if (_hoehe == 0 && neu > 0) widget.gesehen();
      setState(() => _hoehe = neu);
    }
  }

  @override
  void dispose() {
    _k?.setMethodCallHandler(null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Auf dem iPhone gibt es noch keinen Bannerplatz.
    if (defaultTargetPlatform != TargetPlatform.android) {
      return const SizedBox.shrink();
    }
    final da = _hoehe > 0;
    return Padding(
      padding: EdgeInsets.only(bottom: da ? 20 : 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (da)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(widget.werbung.marke, style: widget.stil),
            ),
          SizedBox(
            key: const ValueKey('banner'),
            height: da ? _hoehe : 1,
            child: Semantics(
              label: widget.werbung.titel,
              child: AndroidView(
                viewType: 'zechkumpel/banner',
                creationParams: widget.werbung.seite,
                creationParamsCodec: const StandardMessageCodec(),
                onPlatformViewCreated: _da,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
