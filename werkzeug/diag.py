import re, subprocess, sys, time
APK, PKG = sys.argv[1], "de.zechkumpel.app"
def adb(*a): return subprocess.run(["adb", *a], capture_output=True, timeout=120).stdout.decode(errors="replace").strip()
def sh(c): return adb("shell", c)
def warum_weg():
    """Was Android zum Ende der App protokolliert hat."""
    z = [l for l in adb("logcat", "-b", "events,system,crash,main", "-d").splitlines()
         if (PKG in l and re.search("am_|wm_|Killing|died|kill|crash|ANR|Force|exit", l)) or re.search("lowmemorykiller|lmkd|FATAL|F DEBUG|F libc|chromium.*(ERROR|FATAL)|RenderProcess", l)]
    return "\n".join(l[:260] for l in z[-70:]) + "\n" + sh(f"dumpsys activity exit-info {PKG} | head -40; free -m")



adb("root"); time.sleep(3); adb("wait-for-device")
sh("settings put global hide_error_dialogs 1; input keyevent 3"); time.sleep(20)
sh("settings put global verifier_verify_adb_installs 0")
weg = 0
for i in range(1, 9):
    adb("uninstall", PKG); print(adb("install", APK)); adb("logcat", "-b", "all", "-c")
    sh(f"am start -W -n {PKG}/.MainActivity")
    for k in range(12):
        time.sleep(1)
        if PKG not in sh("dumpsys window | grep mCurrentFocus") and k > 2:
            weg += 1; print(f"WEG bei Start {i} nach {k} s"); print(warum_weg(), flush=True); break
    else: print("STEHT", i, flush=True)
print("ERGEBNIS weg:", weg)
