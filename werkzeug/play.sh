#!/usr/bin/env bash
# Baut die Fassung für den Google Play Store (AAB, ohne eigene Updates) nach fertig/ und prüft sie.
# Zum Hochladen braucht es android/play-key.properties, sonst entsteht nur eine Probe.
set -euo pipefail
cd "$(dirname "$0")/.."
v=$(sed -n 's/^version: *//p' pubspec.yaml)
flutter build appbundle --release --dart-define=PLAY=true
aab=build/app/outputs/bundle/release/app-release.aab
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
unzip -q "$aab" -d "$t"
# Google lehnt Apps ab, die sich selbst aktualisieren. Davon darf nichts übrig sein.
for w in REQUEST_INSTALL_PACKAGES UPDATE_PACKAGES_WITHOUT_USER_ACTION UpdateDienst UpdateEmpfaenger PackageInstaller\$SessionParams \
         zechkumpel/main/update; do
  if grep -rqaF "$w" "$t/base"; then echo "Darf nicht in die Play-Fassung: $w"; exit 1; fi
done
if [ -f android/play-key.properties ]; then
  mkdir -p fertig; cp "$aab" "fertig/Zechkumpel-${v%+*}-play.aab"; echo "Fertig: fertig/Zechkumpel-${v%+*}-play.aab"
else echo "Probe in Ordnung, aber nicht für Google signiert."; fi
