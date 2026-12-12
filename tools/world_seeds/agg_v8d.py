"""Auswerter für die Mehr-Seed-Messung V8d (Stars ohne Angebot, Rücktritte, Diagnose).

Liest aus einem Ordner je Seed (1-5) zwei Dateien:
  probe_<n>.txt  Ausgabe der Mess-Szene tools/world_seeds/v8d_probe.gd (Zeilen RET|, FREI|,
                 DIAG|; schaltet World.diag_on ein und spielt 10 Jahre; Aufruf dort)
  seed_<n>.txt   Ausgabe von scenes/screens/debug_world_seeds.tscn -- seeds=<n>
                 (Liga-Schnitt und Meister-Info)

Aufruf:  python tools/world_seeds/agg_v8d.py <Ordner> [<Ordner zum Vergleich>]
"""
import json, re, sys, collections, statistics as st

LG = ["LCK", "LPL", "LEC", "LCS", "CBLOL", "LCP"]


def bucket(o):
    return "<80" if o < 80 else ("80-85" if o < 85 else ">=85")


def load(folder):
    res = {"ret": [], "frei": [], "diag": [], "dev": [], "champs": collections.defaultdict(list)}
    for sd in range(1, 6):
        for line in open(f"{folder}/probe_{sd}.txt", encoding="utf-8", errors="replace"):
            if line.startswith("RET|"):
                p = line.strip().split("|")
                res["ret"].append({"seed": sd, "year": int(p[2]), "grund": p[3], "ovr": float(p[4]), "age": int(p[5]),
                                   "rep": int(p[6]), "frei_v4": p[7] == "frei_v4", "name": p[8] if len(p) > 8 else ""})
            elif line.startswith("FREI|"):
                p = line.strip().split("|")
                res["frei"].append((int(p[3]), int(p[4])))
            elif line.startswith("DIAG|"):
                res["diag"].append(json.loads(line[5:]))
        for line in open(f"{folder}/seed_{sd}.txt", encoding="utf-8", errors="replace"):
            m = re.search(r"Liga-Schnitt ±2 OVR: größte Abweichung ([\d.]+)", line)
            if m:
                res["dev"].append(float(m.group(1)))
            m = re.match(r"Meister-Info (\d{4}): (.*)", line)
            if m:
                for part in m.group(2).split(" | "):
                    lg, champs = part.split()
                    res["champs"][(sd, lg)].extend(champs.split("/"))
    return res


def streaks(res):
    longest = []
    for key, seq in res["champs"].items():
        best = run = 0
        prev = None
        for c in seq:
            run = run + 1 if c == prev else 1
            prev = c
            best = max(best, run)
        longest.append(best)
    return longest


def summary(res, title):
    print(f"=== {title} ===")
    ret = res["ret"]
    print(f"Rücktritte gesamt {len(ret)} (5 Seeds × 10 Jahre)")
    for g in ["alter", "kein_angebot", "nur_bank", "lange_vereinslos"]:
        c = collections.Counter(bucket(r["ovr"]) for r in ret if r["grund"] == g)
        print(f"  {g:17s} <80 {c['<80']:4d} | 80-85 {c['80-85']:3d} | >=85 {c['>=85']:3d}")
    stars = [a for a, b in res["frei"]]
    stars85 = [b for a, b in res["frei"]]
    print(f"Vereinslose Stars nach jeder Offseason: OVR>=80 Ø {st.mean(stars):.1f} (max {max(stars)}), "
          f"OVR>=85 Ø {st.mean(stars85):.1f} (max {max(stars85)})")
    print(f"Liga-Schnitt größte Abweichung je Seed: {', '.join('%.2f' % d for d in res['dev'])} (Ø {st.mean(res['dev']):.2f})")
    lo = streaks(res)
    print(f"Titel-Serien: längste Serie je Liga Ø {st.mean(lo):.1f}, Ligen mit Serie >5: {sum(1 for x in lo if x > 5)} von {len(lo)}")


def diagnose(res):
    ext = [d for d in res["diag"] if d["art"] == "verlaengerung"]
    print(f"\n--- Verlängerung (Woche 1): {len(ext)} Stars (OVR>=80) nicht verlängert ---")
    for b in ["80-85", ">=85"]:
        sub = [d for d in ext if bucket(d["ovr"]) == b]
        c = collections.Counter(d["grund"] for d in sub)
        print(f"  OVR {b}: {len(sub)}")
        for g, n in c.most_common():
            print(f"    {g}: {n} ({100 * n / max(1, len(sub)):.0f} %)")
    rows = [d for d in ext if d["grund"] == "Gehaltsrahmen zu klein"]
    if rows:
        print(f"  Gehaltsrahmen: Ø Gehaltsangebot {st.mean(d['gehalt'] for d in rows) / 1000:.0f} Tsd., Ø freier Rahmen "
              f"{st.mean(max(0, d['rahmen']) for d in rows) / 1000:.0f} Tsd.")
    rows = [d for d in ext if d["grund"].startswith("Angebot zu niedrig")]
    if rows:
        print(f"  Angebot zu niedrig: Ø Angebot/Forderung {st.mean(d['gehalt'] / max(1, d['forderung']) for d in rows):.2f}")
    off = [d for d in res["diag"] if d["art"] == "angebot"]
    by_star = collections.defaultdict(list)
    for d in off:
        by_star[(d["seed"], d["year"], d["name"])].append(d)
    none = {k: v for k, v in by_star.items() if all(x["gruende"]["Angebot gemacht"] == 0 for x in v)}
    fresh_none = {k: v for k, v in none.items() if v[0]["fresh"]}
    print(f"\n--- Angebote (Hauptfenster): {len(by_star)} vereinslose Stars, davon {len(none)} ohne jedes Angebot "
          f"({len(fresh_none)} frisch frei) ---")
    for label, key in [("alle Teams", "gruende"), ("eigene Region", "gruende_region")]:
        for rnd in [1, 4]:
            tot = collections.Counter()
            n = 0
            for v in fresh_none.values():
                for x in v:
                    if x["round"] == rnd:
                        tot.update(x[key])
                        n += 1
            if n == 0:
                continue
            fit = tot["Preis/Wert-Bewertung"] + tot["anderes Ziel gewählt"] + tot["sonstiges"]
            parts = ", ".join(f"{g} {tot[g] / n:.1f}" for g in ["kein Bedarf (Starter gleich gut)", "Kader voll",
                                                                   "Importplatz", "Gehaltsrahmen", "Preis/Wert-Bewertung",
                                                                   "anderes Ziel gewählt", "sonstiges"])
            print(f"  Runde {rnd}, {label}, Ø Teams je Star: {parts}; passend {fit / n:.1f}")


def link(res):
    ext = {(d["seed"], d["year"], d["name"]): d["grund"] for d in res["diag"] if d["art"] == "verlaengerung"}
    stars = [r for r in res["ret"] if r["grund"] == "kein_angebot" and r["ovr"] >= 80]
    c = collections.Counter()
    for r in stars:
        c["frei in Woche 1: " + ext[(r["seed"], r["year"], r.get("name", ""))] if (r["seed"], r["year"], r.get("name", "")) in ext
          else ("frei in Woche 1 (Grund nicht erfasst)" if r["frei_v4"] else "schon vorher vereinslos")] += 1
    print(f"\n--- Zurückgetretene Stars (kein Angebot, OVR>=80): {len(stars)} ---")
    for g, n in c.most_common():
        print(f"  {g}: {n}")


a = load(sys.argv[1])
summary(a, "Messung " + sys.argv[1].rstrip("/").split("/")[-1])
if len(sys.argv) > 2:
    b = load(sys.argv[2])
    summary(b, "Messung " + sys.argv[2].rstrip("/").split("/")[-1])
diagnose(a)
link(a)
