"""Auswerter für die Mehr-Seed-Messung V8e (Markt-Korrektur für Stars, Comebacks).

Liest aus einem Ordner je Seed (1-5) zwei Dateien:
  probe_<n>.txt  Ausgabe der Mess-Szene tools/world_seeds/v8e_probe.gd (Zeilen JAHR|,
                 COMEBACK|, RET|; Aufruf dort)
  seed_<n>.txt   Ausgabe von scenes/screens/debug_world_seeds.tscn -- seeds=<n>
                 (Liga-Schnitt, Rücktrittsquote, Meister-Info)

Aufruf:  python tools/world_seeds/agg_v8e.py <Ordner vorher> <Ordner nachher>
"""
import re, sys, collections, statistics as st


def load(folder):
    res = {"jahr": [], "cb": [], "ret": [], "dev": [], "rate": [], "champs": collections.defaultdict(list)}
    for sd in range(1, 6):
        for line in open(f"{folder}/probe_{sd}.txt", encoding="utf-8", errors="replace"):
            p = line.rstrip("\n").split("|")
            if p[0] == "JAHR":
                budgets = {}
                for part in p[8].split(","):
                    lg, avg, top = part.split(":")
                    budgets[lg] = (int(avg), int(top))
                res["jahr"].append({"seed": sd, "year": int(p[2]), "s80": int(p[3]), "s85": int(p[4]),
                                    "rookies": int(p[5]), "pool": int(p[6]), "age": float(p[7]), "budgets": budgets,
                                    "ruhestand": int(p[9])})
            elif p[0] == "COMEBACK":
                res["cb"].append({"seed": sd, "year": int(p[2]), "name": p[3], "role": p[4], "age": int(p[6]),
                                  "ovr_ret": float(p[7]), "ovr": float(p[8]), "team": p[11]})
            elif p[0] == "RET":
                res["ret"].append({"grund": p[3], "ovr": float(p[4])})
        for line in open(f"{folder}/seed_{sd}.txt", encoding="utf-8", errors="replace"):
            m = re.search(r"Liga-Schnitt ±2 OVR: größte Abweichung ([\d.]+)", line)
            if m:
                res["dev"].append(float(m.group(1)))
            m = re.search(r"Rücktritte pro Jahr: Schnitt ([\d.]+) %", line)
            if m:
                res["rate"].append(float(m.group(1)))
            m = re.match(r"Meister-Info (\d{4}): (.*)", line)
            if m:
                for part in m.group(2).split(" | "):
                    lg, champs = part.split()
                    res["champs"][(sd, lg)].extend(champs.split("/"))
    return res


def titles(res):
    longest, share = [], []
    for seq in res["champs"].values():
        best = run = 0
        prev = None
        for c in seq:
            run = run + 1 if c == prev else 1
            prev = c
            best = max(best, run)
        longest.append(best)
        share.append(collections.Counter(seq).most_common(1)[0][1] / len(seq))
    return longest, share


def mean_by(rows, key, years):
    v = [r[key] for r in rows if r["year"] in years]
    return st.mean(v) if v else float("nan")


def summary(res, title):
    print(f"=== {title} ===")
    j = res["jahr"]
    early, late = range(2026, 2029), range(2029, 2036)
    print(f"Vereinslose Stars nach der Offseason OVR>=80 / >=85: Ø {mean_by(j, 's80', range(2026, 2036)):.1f} / "
          f"{mean_by(j, 's85', range(2026, 2036)):.1f} (Jahr 4-10: {mean_by(j, 's80', late):.1f} / {mean_by(j, 's85', late):.1f})")
    print(f"Rücktrittsquote je Seed: {', '.join('%.1f' % r for r in res['rate'])} % (Ø {st.mean(res['rate']):.2f} %)")
    c = collections.Counter(r["grund"] for r in res["ret"])
    print(f"Rücktritte gesamt {len(res['ret'])}: " + ", ".join(f"{k} {v}" for k, v in c.most_common()))
    print(f"Rookies je Jahr Ø {mean_by(j, 'rookies', range(2026, 2036)):.1f}; Pool nach der Offseason Ø "
          f"{mean_by(j, 'pool', range(2026, 2036)):.1f} (2035: {mean_by(j, 'pool', [2035]):.1f}); Ø Kaderalter "
          f"2026 {mean_by(j, 'age', [2026]):.2f} -> 2030 {mean_by(j, 'age', [2030]):.2f} -> 2035 {mean_by(j, 'age', [2035]):.2f}")
    print(f"Liga-Schnitt größte Abweichung je Seed: {', '.join('%.2f' % d for d in res['dev'])} (Ø {st.mean(res['dev']):.2f})")
    lo, sh = titles(res)
    print(f"Titelserien: längste je Liga Ø {st.mean(lo):.1f}, Ligen mit Serie >5: {sum(1 for x in lo if x > 5)} von {len(lo)}; "
          f"höchster Titelanteil eines Teams {max(sh) * 100:.0f} % (Ø je Liga {st.mean(sh) * 100:.0f} %, Ligen über 40 %: "
          f"{sum(1 for x in sh if x > 0.4)})")
    lgs = list(j[0]["budgets"].keys())
    parts = []
    for lg in lgs:
        def b(y, i):
            v = [r["budgets"][lg][i] for r in j if r["year"] == y]
            return st.mean(v) / 1000
        parts.append(f"{lg} reichstes {b(2026, 1):.0f}->{b(2030, 1):.0f}->{b(2035, 1):.0f} (Ø {b(2026, 0):.0f}->{b(2035, 0):.0f})")
    print("Budgets Tsd. € (nach Offseason-Woche 6): " + "; ".join(parts))
    cb = res["cb"]
    if cb:
        signed = sum(1 for x in cb if x["team"])
        print(f"Comebacks: {len(cb)} in 50 Welt-Jahren = {len(cb) / 50:.2f} je Jahr; mit Vertrag nach dem Fenster {signed}; "
              f"Ø Alter {st.mean(x['age'] for x in cb):.1f}, Ø OVR beim Rücktritt {st.mean(x['ovr_ret'] for x in cb):.1f}, "
              f"beim Comeback {st.mean(x['ovr'] for x in cb):.1f}; Ruhestand-Pool Ø {mean_by(j, 'ruhestand', late):.1f}")
        per_year = collections.Counter(x["year"] for x in cb)
        print("  je Jahr (Summe 5 Seeds): " + ", ".join(f"{y} {per_year.get(y, 0)}" for y in range(2026, 2036)))
        for x in cb:
            print(f"  {x['seed']} {x['year']} {x['name']} {x['role']} {x['age']} J., OVR {x['ovr_ret']:.1f} -> {x['ovr']:.1f}, "
                  f"{'Vertrag ' + x['team'] if x['team'] else 'ohne Vertrag'}")


summary(load(sys.argv[1]), "vorher " + sys.argv[1].rstrip("/\\").split("/")[-1])
summary(load(sys.argv[2]), "nachher " + sys.argv[2].rstrip("/\\").split("/")[-1])
