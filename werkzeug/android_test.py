"""Ein Abend auf einem echten Android: anlegen, anschreiben, Widget benutzen, Update einspielen, bezahlen."""
import base64, functools, html, http.server, io, json, re, shutil, subprocess, sys, threading, time, urllib.request
ORDNER, PKG = sys.argv[1], "de.zechkumpel.app"


def adb(*a, roh=False):
    r = subprocess.run(["adb", *a], capture_output=True, timeout=120)
    return r.stdout if roh else r.stdout.decode(errors="replace").strip()


def sh(c): return adb("shell", c)


def bild(n):
    """Speichert den Bildschirm und schreibt ihn klein ins Protokoll."""
    b = adb("exec-out", "screencap", "-p", roh=True)
    open(f"out/{n}.png", "wb").write(b)
    try:
        from PIL import Image
        k = Image.open(io.BytesIO(b)).convert("RGB")
        k.thumbnail((360, 800))
        o = io.BytesIO()
        k.save(o, "WEBP", quality=55)
        print(f"BILD {n} {base64.b64encode(o.getvalue()).decode()}", flush=True)
    except ImportError:
        pass


def knoten():
    sh("uiautomator dump /sdcard/ui.xml >/dev/null 2>&1")
    out = []
    for n in re.findall(r"<node [^>]*>", sh("cat /sdcard/ui.xml")):
        a = {k: html.unescape(v) for k, v in re.findall(r'([\w-]+)="([^"]*)"', n)}
        x = list(map(int, re.findall(r"-?\d+", a["bounds"])))
        a["mitte"] = ((x[0] + x[2]) // 2, (x[1] + x[3]) // 2)
        a["was"] = " ".join(filter(None, [a.get("text"), a.get("content-desc"), a.get("hint")]))
        out.append(a)
    if any("isn't responding" in n["was"] and "Zechkumpel" not in n["was"] for n in out):
        for n in out:  # Der Emulator ist langsam, das hat nichts mit der App zu tun
            if n["was"] == "Wait":
                sh("input tap %d %d" % n["mitte"])
        time.sleep(3)
        return knoten()
    return out


def finde(muster, sek=40, wischen=False):
    ende = time.time() + sek
    while time.time() < ende:
        alle = knoten()
        for n in alle:
            if re.search(muster, n["was"]):
                return n
        if wischen:
            sh("input swipe 540 1500 540 1000 400")
        time.sleep(1)
    bild("fehler")
    raise SystemExit(f"FEHLER nicht gefunden: {muster}\nSichtbar: {[(n['was'], n['class'].split('.')[-1], n['clickable'], n['bounds']) for n in alle]}")


def tippe(muster, **k):
    x, y = finde(muster, **k)["mitte"]
    sh(f"input tap {x} {y}")
    time.sleep(1.5)


def feld(i, text):
    for _ in range(10):
        f = [n for n in knoten() if n["class"].endswith("EditText")]
        if f: break
        time.sleep(1)
    x, y = f[i]["mitte"]
    sh(f"input tap {x} {y}")
    time.sleep(1)
    sh(f"input text '{text}'")
    sh("input keyevent 111")  # Tastatur zu
    time.sleep(1)


def mehr():
    """Der Knopf ganz rechts in der Kopfzeile. Sein Name ist ein Tooltip, den uiautomator nicht ausgibt."""
    k = [n for n in knoten() if n["clickable"] == "true" and n["package"] == PKG and n["mitte"][1] < 400]
    x, y = max(n["mitte"] for n in k)
    sh(f"input tap {x} {y}")
    time.sleep(1.5)


def stand():
    x = sh(f"cat /data/data/{PKG}/shared_prefs/FlutterSharedPreferences.xml")
    return json.loads(html.unescape(re.search(r'name="flutter.stand-1">(.*?)</string>', x, re.S)[1]))


def striche(n, was):
    for _ in range(15):
        d = stand()["deckel"]
        da = len(d[-1]["items"]) if d else 0
        if da == n:
            return print("ok ", was, flush=True)
        time.sleep(1)
    bild("fehler")
    raise SystemExit(f"FEHLER {was}: {da} statt {n} Striche")


def warte_auf(version):
    for _ in range(90):
        if version in sh(f"dumpsys package {PKG} | grep versionName"):
            return time.sleep(10)  # Android beendet die App erst kurz danach
        time.sleep(1)
    bild("fehler")
    print("\n".join([l for l in adb("logcat", "-d").splitlines() if re.search("Zechkumpel|INSTALL_FAILED|PackageManager|PackageInstall|signature|JobSched", l)][-40:]))
    raise SystemExit(f"FEHLER {version} nicht eingespielt")


def warum_weg():
    """Was Android zum Ende der App protokolliert hat."""
    z = [l for l in adb("logcat", "-b", "events,system,crash,main", "-d").splitlines()
         if (PKG in l and re.search("am_|wm_|Killing|died|kill|crash|ANR|Force|exit", l)) or re.search("lowmemorykiller|lmkd|FATAL|F DEBUG|F libc|chromium.*(ERROR|FATAL)|RenderProcess", l)]
    return "\n".join(l[:260] for l in z[-70:]) + "\n" + sh(f"dumpsys activity exit-info {PKG} | head -40; free -m")


def start():
    sh(f"am start -W -n {PKG}/.MainActivity")
    time.sleep(3)


server = http.server.ThreadingHTTPServer(("", 8098), functools.partial(http.server.SimpleHTTPRequestHandler, directory=ORDNER))
threading.Thread(target=server.serve_forever, daemon=True).start()
try:
    adb("root"); time.sleep(3); adb("wait-for-device")
    sh("settings put global hide_error_dialogs 1; am broadcast -a android.intent.action.CLOSE_SYSTEM_DIALOGS >/dev/null")
    # Die Play-Dienste starten im frischen Emulator neu. Android beendet dann jede App, deren Banner gerade eine Schrift
    # von ihnen geladen hat ("DEPENDENCY DIED"). Das kann die App nicht verhindern, für den Test bleiben sie deshalb aus.
    sh("settings put global heads_up_notifications_enabled 0; pm disable-user --user 0 com.google.android.gms")
    sh("pm disable-user --user 0 com.google.android.googlequicksearchbox; input keyevent 3"); time.sleep(20)
    sh("settings put global verifier_verify_adb_installs 0; settings put global package_verifier_enable 0")
    print(adb("install", f"{ORDNER}/9.0.1.apk"))
    sh(f"appops set {PKG} REQUEST_INSTALL_PACKAGES allow")
    # Erster Start mit dem echten Banner, danach ohne.
    q = urllib.request.Request("https://oneberlinmedia.de/wp-json/holdir-plus/v1/banner", b'{"form":"handy","live":true}', {"Content-Type": "application/json", "User-Agent": "Zechkumpel-Test"})
    laeuft = json.load(urllib.request.urlopen(q, timeout=30))
    start()
    for i in range(1, 7):  # Mehrmals kalt mit Banner starten: Die App muss jedes Mal stehen bleiben
        time.sleep(7)
        if PKG not in sh("dumpsys window | grep mCurrentFocus"):
            bild("fehler"); print(warum_weg())
            raise SystemExit(f"FEHLER App ist nach Start {i} weg")
        if i < 6:
            sh(f"am force-stop {PKG}"); start()
    print("ok  6 Starts mit Banner", flush=True)
    if laeuft["banner"]:
        finde("^hoehe:[1-9]"); time.sleep(3); bild("0-banner")
    print("ok  Werbung läuft", flush=True)
    sh(f"settings put global holdir_ohne_werbung 1; am force-stop {PKG}")
    start(); finde("Kneipen in der Nähe suchen"); bild("1-start")
    feld(0, "Linde"); feld(1, "Pils")
    sh("input swipe 540 1500 540 900 400"); time.sleep(1)
    feld(-1, "4.80"); bild("1-ausgefuellt")
    tippe("Deckel anfangen", wischen=True)
    tippe("Pils.*anschreiben"); striche(1, "Strich in der App"); bild("2-deckel")

    mehr(); tippe("^Widgets"); finde("Noch eins"); time.sleep(2); bild("3-widgets")
    tippe("Zum Startbildschirm"); time.sleep(2); bild("4-anheften")
    tippe("(?i)add (to home screen|automatically)|^add$|hinzuf")
    time.sleep(3); sh("input keyevent 3"); time.sleep(3)
    tippe("Pils anschreiben"); striche(2, "Strich im Widget bei offener App"); bild("5-startbildschirm")
    start(); finde("2 Striche"); print("ok  App zeigt den Strich vom Widget", flush=True)
    sh("input keyevent 3"); time.sleep(2); sh(f"am kill {PKG}"); time.sleep(1)
    tippe("Pils anschreiben"); striche(3, "Strich im Widget bei beendeter App")
    tippe("einen Strich weg"); striche(2, "Strich im Widget weggenommen")

    start(); finde("2 Striche"); mehr(); tippe("9.0.2 ist da|Nach Updates suchen"); finde("Testupdate"); bild("6-update")
    tippe("Jetzt aktualisieren")
    warte_auf("9.0.2")  # ab Android 12 ohne Rückfrage
    print("ok  Update ohne Rückfrage eingespielt", flush=True)

    # Und jetzt ganz von selbst, bei geschlossener App
    start(); finde("2 Striche"); sh("input keyevent 3")
    time.sleep(45)  # Android lässt stille Updates derselben App nur alle 30 Sekunden zu
    shutil.copy(f"{ORDNER}/3.json", f"{ORDNER}/version.json")
    print(sh(f"cmd jobscheduler run -f {PKG} 1"))
    warte_auf("9.0.3")
    print("ok  Update im Hintergrund eingespielt", flush=True)
    assert "UpdateDienst" in sh("dumpsys jobscheduler"), "Nächste Suche nicht geplant"
    start()
    finde("2 Striche"); striche(2, "Deckel nach dem Update noch da")
    tippe("Zahlen, bitte"); finde("9,60"); bild("8-zahlen"); tippe("Bezahlt, Deckel ist zu", wischen=True)
    time.sleep(2); assert stand()["deckel"][-1]["closed"]; print("ok  Bezahlt")
    ab = [l for l in adb("logcat", "-b", "crash", "-d").splitlines() if PKG in l]
    if ab: raise SystemExit("FEHLER Absturz:\n" + "\n".join(ab))
    print("ALLES OK")
except BaseException:
    bild("fehler")
    print(adb("logcat", "-b", "crash", "-d")[-3000:])
    raise
