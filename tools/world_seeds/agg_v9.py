"""Auswerter für die Mehr-Seed-Messung V9 (Mindestgehalt, Salary Cap, Gehaltsanstieg).

Liest aus einem Ordner je Seed (1-5) zwei Dateien:
  probe_<n>.txt  Ausgabe der Mess-Szene tools/world_seeds/v9_probe.gd (Zeilen LIGA|, FREI|)
  seed_<n>.txt   Ausgabe von scenes/screens/debug_world_seeds.tscn -- seeds=<n>
                 (Liga-Schnitt, Rücktrittsquote, Meister-Info)

Aufruf:  python tools/world_seeds/agg_v9.py <Ordner vorher> <Ordner nachher>
"""
import re, sys, collections, statistics as st

LG = ["LCK", "LPL", "LEC", "LCS", "CBLOL", "LCP"]
CAP = {"LCK": "Cap", "LPL": "Cap", "LEC": "Cap", "LCS": "ohne", "CBLOL": "ohne", "LCP": "ohne"}


def load(folder):
    res = {"liga": [], "frei": [], "dev": [], "rate": [], "aufschlag": [], "champs": collections.defaultdict(list)}
    for sd in range(1, 6):
        for line in open(f"{folder}/probe_{sd}.txt", encoding="utf-8", errors="replace"):
            p = line.rstrip("\n").split("|")
            if p[0] == "LIGA":
                res["liga"].append({"seed": sd, "year": int(p[2]), "lg": p[3], "avg": int(p[4]), "median": int(p[5]),
                                    "top5": int(p[6]), "top5max": int(p[7]), "payroll": int(p[8]), "budget": int(p[9]),
                                    "budget_max": int(p[10]), "tax": int(p[11]), "redis": int(p[12]), "over": int(p[13]),
                                    "min": int(p[14]), "max": int(p[15])})
            elif p[0] == "FREI":
                res["frei"].append((int(p[3]), int(p[4])))
            elif p[0] == "AUFSCHLAG":
                res["aufschlag"].append((int(p[3]), int(p[4]), int(p[5])))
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


def streak(seq):
    best = run = 0
    prev = None
    for c in seq:
        run = run + 1 if c == prev else 1
        prev = c
        best = max(best, run)
    return best


def summary(res, title):
    print(f"=== {title} ===")
    print("Titel je Liga (5 Seeds, je 30 Split-Titel): höchster Anteil eines Teams max / Ø, längste Serie Ø, Seeds mit Serie > 5")
    groups = collections.defaultdict(lambda: {"share": [], "streak": []})
    for lg in LG:
        shares, streaks = [], []
        for sd in range(1, 6):
            seq = res["champs"][(sd, lg)]
            if not seq:
                continue
            shares.append(collections.Counter(seq).most_common(1)[0][1] / len(seq))
            streaks.append(streak(seq))
        groups[CAP[lg]]["share"] += shares
        groups[CAP[lg]]["streak"] += streaks
        groups["alle"]["share"] += shares
        groups["alle"]["streak"] += streaks
        print(f"  {lg:6s} ({CAP[lg]:4s}) Anteil max {max(shares) * 100:3.0f} % / Ø {st.mean(shares) * 100:3.0f} %, "
              f"Serie Ø {st.mean(streaks):.1f}, Serie > 5: {sum(1 for x in streaks if x > 5)} von {len(streaks)}")
    for g in ["Cap", "ohne", "alle"]:
        d = groups[g]
        print(f"  {g:5s}: höchster Anteil {max(d['share']) * 100:.0f} % (Ø {st.mean(d['share']) * 100:.0f} %), Serie Ø "
              f"{st.mean(d['streak']):.1f}, Serie > 5: {sum(1 for x in d['streak'] if x > 5)} von {len(d['streak'])}, "
              f"Anteil über 40 %: {sum(1 for x in d['share'] if x > 0.4)}")
    print("Gehälter je Liga (Tsd. €, nach Offseason-Woche 6, Ø über Seeds; 2026 / 2030 / 2035):")
    for lg in LG:
        def v(key, y):
            rows = [r[key] for r in res["liga"] if r["lg"] == lg and r["year"] == y]
            return st.mean(rows) / 1000 if rows else float("nan")
        def avg_all(key):
            rows = [r[key] for r in res["liga"] if r["lg"] == lg]
            return st.mean(rows)
        over = [r["over"] for r in res["liga"] if r["lg"] == lg]
        print(f"  {lg:6s} Ø {v('avg', 2026):.0f}/{v('avg', 2030):.0f}/{v('avg', 2035):.0f}, Median {v('median', 2026):.0f}/"
              f"{v('median', 2030):.0f}/{v('median', 2035):.0f}, Top-5-Summe Ø {v('top5', 2026):.0f}/{v('top5', 2030):.0f}/"
              f"{v('top5', 2035):.0f} (max {v('top5max', 2030):.0f}), Mindest gezahlt {v('min', 2030):.0f}, "
              f"Teams mit Steuer je Jahr Ø {st.mean(over):.2f}, Steuer je Jahr Ø {avg_all('tax') / 1000:.0f}, "
              f"umverteilt Ø {avg_all('redis') / 1000:.0f}")
        print(f"         Budget Ø {v('budget', 2026):.0f} -> {v('budget', 2035):.0f}, reichstes {v('budget_max', 2026):.0f} -> "
              f"{v('budget_max', 2030):.0f} -> {v('budget_max', 2035):.0f}")
    s80 = [a for a, b in res["frei"]]
    s85 = [b for a, b in res["frei"]]
    if res["aufschlag"]:
        a = res["aufschlag"]
        print(f"Spieler mit Gehaltsaufschlag nach der Offseason: Ø {st.mean(x[0] for x in a):.0f} von {st.mean(x[2] for x in a):.0f}"
              f" (davon mit Erfolg/Titel {st.mean(x[1] for x in a):.0f})")
    over_rows = [r for r in res["liga"] if CAP[r["lg"]] == "Cap"]
    if over_rows:
        dist = collections.Counter(r["over"] for r in over_rows)
        print("Cap-Ligen, Teams mit Steuer je Liga und Jahr (Anzahl Liga-Jahre): "
              + ", ".join(f"{k}: {dist[k]}" for k in sorted(dist)))
    print(f"Vereinslose Stars nach der Offseason OVR>=80 / >=85: Ø {st.mean(s80):.1f} / {st.mean(s85):.1f}")
    print(f"Liga-Schnitt größte Abweichung je Seed: {', '.join('%.2f' % d for d in res['dev'])} (Ø {st.mean(res['dev']):.2f}); "
          f"Rücktrittsquote Ø {st.mean(res['rate']):.2f} %")


summary(load(sys.argv[1]), "vorher " + sys.argv[1].rstrip("/\\").split("/")[-1])
summary(load(sys.argv[2]), "nachher " + sys.argv[2].rstrip("/\\").split("/")[-1])
