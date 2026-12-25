#!/usr/bin/env bash
# Baut und signiert die App und legt sie mit version.json in update/ bereit. Danach committen und pushen.
# Aufruf: werkzeug/veroeffentlichen.sh "Neuerung 1" "Neuerung 2"
set -euo pipefail
cd "$(dirname "$0")/.."
[ $# -gt 0 ] || { echo "Bitte mindestens eine Neuerung angeben."; exit 1; }
[ -f android/key.properties ] || { echo "Signaturschlüssel fehlt (android/key.properties)."; exit 1; }
v=$(sed -n 's/^version: *//p' pubspec.yaml); version=${v%+*}; build=${v#*+}
flutter build apk --release --target-platform android-arm64,android-arm --android-project-arg nurArm=1
mkdir -p update; rm -f update/*.apk update/version.json
apk="update/Zechkumpel-$version.apk"
cp build/app/outputs/flutter-apk/app-release.apk "$apk"
"$(ls -d "$ANDROID_HOME"/build-tools/* | sort -V | tail -1)/apksigner" verify --print-certs "$apk" 2>/dev/null \
  | grep -q "SHA-256 digest: $(cat android/signatur.sha256)" || { echo "Falscher Signaturschlüssel"; exit 1; }
python3 werkzeug/version_json.py "$apk" "$version" "$build" https://raw.githubusercontent.com/mbverlagberlin-afk/zechkumpel/main/update/ "$@"
cp "$apk" update/Zechkumpel.apk # fester Name für den Store
echo "Zechkumpel $version liegt in update/"
