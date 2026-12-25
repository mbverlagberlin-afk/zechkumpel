"""Schreibt version.json neben die APK. Aufruf: apk version build basis neuerung..."""
import hashlib, json, os, sys
apk, version, build, basis, *neu = sys.argv[1:]
json.dump({"version": version, "build": int(build), "apk": basis + os.path.basename(apk),
           "size": os.path.getsize(apk), "sha256": hashlib.sha256(open(apk, "rb").read()).hexdigest(), "neu": neu},
          open(os.path.join(os.path.dirname(apk), "version.json"), "w"), ensure_ascii=False, indent=2)
