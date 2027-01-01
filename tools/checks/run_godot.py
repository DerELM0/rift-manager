"""Startet Godot-Prüfungen und Mess-Läufe headless mit Timeout und Zeitprotokoll.

Aufrufe (aus dem Repo-Root):
  python tools/checks/run_godot.py quick              # schnelle Debug-Prüfung (Timeout 5 min)
  python tools/checks/run_godot.py full               # volle Debug-Prüfung (Timeout 10 min)
  python tools/checks/run_godot.py import             # Projekt importieren (Timeout 5 min)
  python tools/checks/run_godot.py seeds 1-20         # Mehr-Seed-Messung, je Seed ein Prozess
  python tools/checks/run_godot.py probe tools/world_seeds/v9d_probe.gd 1-20
                                                      # Mess-Skript je Seed (PSEED=n)
Optionen:
  --jobs N        parallele Godot-Prozesse bei seeds/probe (Standard: CPU-Kerne minus 2)
  --timeout S     Timeout je Godot-Prozess in Sekunden (Standard: quick/import 300,
                  full 600, seeds/probe 900)
  --out DIR       Ausgabeordner für Logs (Standard: tools/checks/logs, nicht eingecheckt)
  --project DIR   Godot-Projekt (Standard: rift-manager)

Regeln:
  - Vor dem Start werden alte headless-Godot-Prozesse beendet (nie der Editor).
  - Läuft schon ein Aufruf dieses Skripts, bricht ein zweiter ab (Sperrdatei), damit
    Prüfungen und Mess-Läufe nicht gleichzeitig laufen.
  - Exit-Code: 0 alles OK, 1 Abweichung oder Skriptfehler, 2 Timeout oder Startfehler.

Die Debug-Szenen beenden sich headless selbst (Exit-Code 0/1); im Editor bleiben sie offen.
"""
import argparse
import datetime as dt
import os
import re
import subprocess
import sys
import tempfile
import time

GODOT = r"C:\Program Files (x86)\Steam\steamapps\common\Godot Engine\godot.windows.opt.tools.64.exe"
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
LOCK = os.path.join(tempfile.gettempdir(), "rift_manager_run_godot.lock")
SCENES = {"quick": "res://scenes/screens/debug_database.tscn",
          "full": "res://scenes/screens/debug_database_full.tscn",
          "seeds": "res://scenes/screens/debug_world_seeds.tscn"}


def stamp() -> str:
    return dt.datetime.now().strftime("%H:%M:%S")


def headless_godots() -> list:
    """Laufende headless-Godot-Prozesse als (pid, Kommandozeile). Der Editor fehlt (kein --headless)."""
    cmd = ["powershell", "-NoProfile", "-Command",
           "Get-CimInstance Win32_Process -Filter \"name like 'godot%'\" | "
           "ForEach-Object { \"$($_.ProcessId)`t$($_.CommandLine)\" }"]
    try:
        out = subprocess.run(cmd, capture_output=True, text=True, errors="replace", timeout=60).stdout
    except (OSError, subprocess.TimeoutExpired):
        return []
    result = []
    for line in out.splitlines():
        pid, _, cl = line.partition("\t")
        if pid.strip().isdigit() and "--headless" in cl:
            result.append((int(pid), cl.strip()))
    return result


def kill_tree(pid: int) -> None:
    subprocess.run(["taskkill", "/PID", str(pid), "/T", "/F"], capture_output=True)


def pid_alive(pid: int) -> bool:
    out = subprocess.run(["tasklist", "/FI", f"PID eq {pid}", "/NH"], capture_output=True, text=True, errors="replace").stdout
    return str(pid) in out


def take_lock() -> bool:
    if os.path.exists(LOCK):
        try:
            other = int(open(LOCK).read().strip() or 0)
        except ValueError:
            other = 0
        if other and other != os.getpid() and pid_alive(other):
            print(f"[{stamp()}] Abbruch: Es läuft schon ein Aufruf (PID {other}). Erst warten oder ihn beenden.")
            return False
    with open(LOCK, "w") as f:
        f.write(str(os.getpid()))
    return True


def release_lock() -> None:
    try:
        if os.path.exists(LOCK) and open(LOCK).read().strip() == str(os.getpid()):
            os.remove(LOCK)
    except OSError:
        pass


def cleanup_old() -> None:
    old = headless_godots()
    for pid, cl in old:
        print(f"[{stamp()}] beende alten headless-Godot-Prozess {pid}: {cl[:120]}")
        kill_tree(pid)


def start(args: list, log_path: str, env: dict | None = None) -> tuple:
    """Startet Godot, schreibt die Ausgabe ins Log. Gibt (Prozess, Startzeit) zurück."""
    log = open(log_path, "w", encoding="utf-8", errors="replace")
    proc = subprocess.Popen([GODOT] + args, stdout=log, stderr=subprocess.STDOUT, env=env)
    proc._log = log  # type: ignore[attr-defined]
    return proc, time.time()


def summarize(log_path: str) -> dict:
    text = open(log_path, encoding="utf-8", errors="replace").read()
    lines = text.splitlines()
    dev = [l for l in lines if "[ABWEICHUNG" in l or "[NEU:" in l or "[NEUER SOLLWERT" in l]
    goal = [l for l in lines if "[ZIEL VERFEHLT" in l]
    errors = [l for l in lines if l.startswith("SCRIPT ERROR") or "Parse Error" in l]
    done = [l for l in lines if "fertig in" in l or l.strip() == "FERTIG"]
    return {"ok": sum(1 for l in lines if "[OK]" in l), "dev": dev, "goal": goal, "errors": errors,
            "warnings": sum(1 for l in lines if l.startswith("WARNING:")), "lines": len(lines), "done": done}


def wait(proc, t0: float, timeout: float, log_path: str) -> tuple:
    """Wartet mit Timeout; merkt sich, wann die erste Zeile und 'fertig' kamen."""
    first = done = None
    while True:
        rc = proc.poll()
        size = os.path.getsize(log_path) if os.path.exists(log_path) else 0
        if first is None and size > 0:
            first = time.time()
        if done is None and size > 0:
            with open(log_path, encoding="utf-8", errors="replace") as f:
                tail = f.read()
            if "fertig in" in tail or "\nFERTIG" in tail:
                done = time.time()
        if rc is not None:
            proc._log.close()
            return rc, first, done, time.time(), False
        if time.time() - t0 > timeout:
            kill_tree(proc.pid)
            proc.wait()
            proc._log.close()
            return 2, first, done, time.time(), True
        time.sleep(0.5)


def fmt(t, t0) -> str:
    return "–" if t is None else f"{t - t0:7.1f} s"


def run_single(kind: str, project: str, out: str, timeout: float) -> int:
    log_path = os.path.join(out, f"{kind}.log")
    args = ["--path", project, "--headless"] + (["--import"] if kind == "import" else [SCENES[kind]])
    print(f"[{stamp()}] Start {kind} (Timeout {timeout:.0f} s), Log {log_path}")
    proc, t0 = start(args, log_path)
    rc, first, done, end, timed_out = wait(proc, t0, timeout, log_path)
    s = summarize(log_path)
    print(f"[{stamp()}] Godot-Ausgabe ab {fmt(first, t0)}, 'fertig' nach {fmt(done, t0)}, "
          f"Prozessende nach {fmt(end, t0)}" + ("  TIMEOUT, Prozess beendet" if timed_out else ""))
    if kind != "import":
        print(f"  [OK] {s['ok']}, Abweichungen {len(s['dev'])}, Ziel verfehlt {len(s['goal'])}, "
              f"Skriptfehler {len(s['errors'])}, Warnungen {s['warnings']}, Zeilen {s['lines']}")
        for l in s["dev"] + s["goal"] + s["errors"]:
            print("  " + l[:200])
    if timed_out:
        return 2
    if s["errors"] or s["dev"]:
        return 1
    return 0 if rc in (0, None) else rc


def parse_seeds(spec: str) -> list:
    seeds = []
    for part in spec.split(","):
        if "-" in part:
            a, b = part.split("-")
            seeds += list(range(int(a), int(b) + 1))
        elif part:
            seeds.append(int(part))
    return seeds


def run_many(kind: str, seeds: list, project: str, out: str, timeout: float, jobs: int, script: str = "",
             window: bool = False) -> int:
    """Seeds je ein Godot-Prozess, höchstens jobs gleichzeitig."""
    print(f"[{stamp()}] Start {kind}: {len(seeds)} Seeds, {jobs} parallel, Timeout je Seed {timeout:.0f} s, Logs {out}")
    pending = list(seeds)
    running = []
    worst = 0
    t_all = time.time()
    while pending or running:
        while pending and len(running) < jobs:
            sd = pending.pop(0)
            env = dict(os.environ)
            if kind == "probe":
                env["PSEED"] = str(sd)
                # --window: mit Fenster statt headless (z. B. Screenshot-Skripte, die rendern müssen)
                args = ["--path", project] + ([] if window else ["--headless"]) + ["--script", script]
                log_path = os.path.join(out, f"probe_{sd}.txt")
            else:
                args = ["--path", project, "--headless", SCENES["seeds"], "--", f"seeds={sd}"]
                log_path = os.path.join(out, f"seed_{sd}.txt")
            proc, t0 = start(args, log_path, env)
            running.append((sd, proc, t0, log_path))
        for item in list(running):
            sd, proc, t0, log_path = item
            rc = proc.poll()
            timed_out = rc is None and time.time() - t0 > timeout
            if rc is None and not timed_out:
                continue
            if timed_out:
                kill_tree(proc.pid)
                proc.wait()
                rc = 2
            proc._log.close()
            running.remove(item)
            s = summarize(log_path)
            state = "TIMEOUT" if timed_out else ("Skriptfehler" if s["errors"] else ("fertig" if s["done"] else "ohne 'fertig'"))
            if timed_out or not s["done"]:
                worst = 2
            elif s["errors"]:
                worst = max(worst, 1)
            print(f"[{stamp()}] Seed {sd}: {state} nach {time.time() - t0:.1f} s (Exit {rc})")
        time.sleep(0.5)
    print(f"[{stamp()}] alle Seeds nach {time.time() - t_all:.1f} s")
    return worst


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("kind", choices=["quick", "full", "import", "seeds", "probe"])
    ap.add_argument("rest", nargs="*")
    ap.add_argument("--jobs", type=int, default=max(1, (os.cpu_count() or 4) - 2))
    ap.add_argument("--timeout", type=float, default=0)
    ap.add_argument("--out", default=os.path.join(ROOT, "tools", "checks", "logs"))
    ap.add_argument("--project", default=os.path.join(ROOT, "rift-manager"))
    ap.add_argument("--window", action="store_true", help="probe mit Fenster statt headless (Screenshots)")
    a = ap.parse_args()
    os.makedirs(a.out, exist_ok=True)
    if not take_lock():
        return 2
    try:
        t0 = time.time()
        print(f"[{stamp()}] Aufruf {a.kind} {' '.join(a.rest)}")
        cleanup_old()
        if a.kind in ("quick", "full", "import"):
            timeout = a.timeout or {"quick": 300, "full": 600, "import": 300}[a.kind]
            rc = run_single(a.kind, a.project, a.out, timeout)
        elif a.kind == "seeds":
            rc = run_many("seeds", parse_seeds(a.rest[0] if a.rest else "1-5"), a.project, a.out,
                          a.timeout or 900, a.jobs)
        else:
            if not a.rest:
                print("probe braucht ein Skript: probe <pfad.gd> [seeds]")
                return 2
            script = a.rest[0]
            if not script.startswith("res://"):
                path = os.path.abspath(script)
                if not path.startswith(os.path.abspath(a.project)):
                    print("Das Mess-Skript muss im Projekt liegen (res://...), z. B. nach rift-manager/_tmp kopieren.")
                    return 2
                script = "res://" + os.path.relpath(path, a.project).replace("\\", "/")
            rc = run_many("probe", parse_seeds(a.rest[1] if len(a.rest) > 1 else "1-5"), a.project, a.out,
                          a.timeout or 900, a.jobs, script, a.window)
        print(f"[{stamp()}] Ende nach {time.time() - t0:.1f} s, Exit-Code {rc}")
        return rc
    finally:
        release_lock()


if __name__ == "__main__":
    sys.exit(main())
