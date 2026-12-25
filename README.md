# Zechkumpel

Von [OneBerlinMedia](https://oneberlinmedia.de/app-store/).

Dein Bierdeckel fürs Handy. Flutter-App für Android und iPhone, ohne Werbung und ohne Konto.

**Herunterladen (Android):**
[Zechkumpel.apk](https://raw.githubusercontent.com/mbverlagberlin-afk/zechkumpel/main/update/Zechkumpel.apk)
auf dem Handy öffnen und die Installation aus dieser Quelle erlauben. Spätere Updates holt sich die
App selbst, ab Android 12 ohne Nachfrage (einmal unter „Mehr“ erlauben).

## Was sie kann

- Ein Tipp aufs Getränk ist ein Strich auf dem Deckel, am Ende stehen Rechnung, Trinkgeld und Aufteilung
- Drei Widgets für den Android-Startbildschirm: Noch eins, Bierdeckel, Getränkekarte
- Erkennt auf Wunsch am Standort, in welcher Kneipe man sitzt

## Datenschutz

Kneipen, Getränke und Deckel bleiben auf dem Gerät. Ins Netz geht die App nur in zwei Fällen: Sie fragt bei
GitHub nach einer neuen Version (abschaltbar), und sie sucht auf Knopfdruck Kneipen in der Nähe. Dabei geht der
gerundete Standort an overpass-api.de (OpenStreetMap).

## Entwickeln

- App testen: `flutter test`
- Widgets testen: `cd android && ./gradlew :app:testDebugUnitTest`
- iPhone (nur auf einem Mac mit Xcode): `flutter build ipa`. Widgets und Update-Suche gibt es dort noch nicht.

### Neue Version veröffentlichen

1. In `pubspec.yaml` die Version erhöhen, auch die Zahl hinter dem Plus.
2. `werkzeug/veroeffentlichen.sh "Was ist neu" "Noch etwas Neues"` baut und signiert die APK und legt sie in `update/` ab.
3. Committen und pushen.

Mit dem Push ist die Version online, im Store und für installierte Apps. GitHub prüft Signatur und Prüfsumme nach.

`android/zapfstrich.jks` und `android/key.properties` sind der Signaturschlüssel und liegen absichtlich nicht im
Repository. Ohne ihn lassen sich keine Updates über die installierte App einspielen. Sicher aufbewahren, nie
veröffentlichen.
