#!/usr/bin/env bash
# Baut die signierte App und legt sie mit version.json als GitHub-Release ab.
# Aufruf: werkzeug/veroeffentlichen.sh "Neuerung 1" "Neuerung 2"
# Mit NUR_BAUEN=1 entstehen nur die Dateien in fertig/.
set -euo pipefail
cd "$(dirname "$0")/.."
[ $# -gt 0 ] || { echo "Bitte mindestens eine Neuerung angeben."; exit 1; }
[ -f android/key.properties ] || { echo "Signaturschlüssel fehlt (android/key.properties)."; exit 1; }
projekt=mbverlagberlin-afk/zechkumpel
v=$(sed -n 's/^version: *//p' pubspec.yaml); version=${v%+*}; build=${v#*+}
flutter build apk --release --target-platform android-arm64,android-arm
mkdir -p fertig
cp build/app/outputs/flutter-apk/app-release.apk fertig/Zechkumpel.apk
python3 - "$version" "$build" "$projekt" "$@" <<'P'
import hashlib, json, sys
version, build, projekt, *neu = sys.argv[1:]
json.dump({"version": version, "build": int(build),
           "apk": f"https://github.com/{projekt}/releases/download/v{version}/Zechkumpel.apk",
           "sha256": hashlib.sha256(open("fertig/Zechkumpel.apk", "rb").read()).hexdigest(),
           "neu": neu}, open("fertig/version.json", "w"), ensure_ascii=False, indent=2)
P
[ "${NUR_BAUEN:-}" = 1 ] && exit 0
gh release create "v$version" fertig/Zechkumpel.apk fertig/version.json --repo "$projekt" \
  --target "$(git rev-parse HEAD)" --title "Zechkumpel $version" --notes "$(printf -- '- %s\n' "$@")"
