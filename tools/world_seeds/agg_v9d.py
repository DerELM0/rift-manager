"""Auswerter für die V9d-Messung (Marktfaktor, Ablösen, Moral v1): vorher / nachher.

Liest aus je einem Ordner (alle Seeds):
  probe_<n>.txt  Ausgabe von tools/world_seeds/v9d_probe.gd
  seed_<n>.txt   Ausgabe von scenes/screens/debug_world_seeds.tscn -- seeds=<n> (Liga-Schnitt)

Aufruf:  python tools/world_seeds/agg_v9d.py <Ordner vorher> <Ordner nachher>
"""
import collections, glob, re, statistics as st, sys

LG = ["LCK", "LPL", "LEC", "LCS", "CBLOL", "LCP"]


def load(folder):
    d = {"champ": collections.defaultdict(list), "abl": [], "budget": [], "frei": collections.defaultdict(lambda: [0, 0]),
         "tax": collections.defaultdict(list), "moral": [], "wunsch": collections.Counter(), "wneu": collections.Counter(),
         "star": [], "dev": [], "rate": [], "seeds": set(), "champs_year": collections.defaultdict(set)}
    for path in sorted(glob.glob(f"{folder}/probe_*.txt")):
        for line in open(path, encoding="utf-8", errors="replace"):
            p = line.rstrip("\n").split("|")
            if p[0] == "CHAMP":
                sd, yr = int(p[1]), int(p[2])
                d["seeds"].add(sd)
                d["champ"][(sd, p[3])].extend([p[4], p[5], p[6]])
                for c in p[4:7]:
                    d["champs_year"][(sd, yr)].add(c)
            elif p[0] == "ABL":
                d["abl"].append({"seed": int(p[1]), "year": int(p[2]), "win": p[3], "from": p[4], "to": p[5],
                                 "fee": int(p[6]), "ovr": float(p[7]), "seller": p[8], "buyer": p[9]})
            elif p[0] == "BUDGET":
                d["budget"].append({"seed": int(p[1]), "year": int(p[2]), "lg": p[3], "team": p[4], "budget": int(p[5]),
                                    "fin": int(p[6]), "fout": int(p[7])})
            elif p[0] == "FREI":
                k = (int(p[1]), int(p[2]))
                d["frei"][k][0] += int(p[4])
                d["frei"][k][1] += int(p[5])
            elif p[0] == "TAX":
                d["tax"][p[3]].append(int(p[4]))
            elif p[0] == "MORAL":
                d["moral"].append([int(x) for x in p[3:11]] + [float(p[11])])
            elif p[0] == "WUNSCH":
                d["wunsch"][p[3]] += int(p[4])
            elif p[0] == "WNEU":
                d["wneu"][p[3]] += int(p[4])
            elif p[0] == "STAR":
                d["star"].append({"ovr": float(p[4]), "exp": p[9] == "1", "out": p[16], "region": p[7], "team": p[8]})
    for path in sorted(glob.glob(f"{folder}/seed_*.txt")):
        for line in open(path, encoding="utf-8", errors="replace"):
            m = re.search(r"Liga-Schnitt ±2 OVR: größte Abweichung ([\d.]+)", line)
            if m:
                d["dev"].append(float(m.group(1)))
            m = re.search(r"Rücktritte pro Jahr: Schnitt ([\d.]+) %", line)
            if m:
                d["rate"].append(float(m.group(1)))
    return d


def streak(seq):
    best = run = 0
    prev = None
    for c in seq:
        run = run + 1 if c == prev else 1
        prev = c
        best = max(best, run)
    return best


def titles(d):
    res = {}
    for lg in LG:
        shares, streaks = [], []
        for sd in sorted(d["seeds"]):
            seq = d["champ"][(sd, lg)]
            if seq:
                shares.append(collections.Counter(seq).most_common(1)[0][1] / len(seq))
                streaks.append(streak(seq))
        res[lg] = (max(shares), st.mean(shares), max(streaks), st.mean(streaks), sum(x > 5 for x in streaks),
                   sum(x > 8 for x in streaks), len(streaks))
    return res


def summary(d, title):
    n_seeds = len(d["seeds"])
    yrs = n_seeds * 10
    print(f"=== {title} ({n_seeds} Seeds) ===")
    t = titles(d)
    print(f"  {'Liga':6s} {'Anteil max':>10s} {'Ø':>5s} {'Serie max':>9s} {'Ø':>5s} {'>5':>4s} {'>8':>4s} {'Steuer':>7s} "
          f"{'Abl./Jahr':>9s} {'Ø Abl. Tsd':>10s} {'Stars85':>7s} {'Meister verk.':>13s}")
    for lg in LG:
        a = [x for x in d["abl"] if x["from"] == lg]
        champ_sales = sum(1 for x in a if x["seller"] in d["champs_year"][(x["seed"], x["year"])])
        tax = d["tax"].get(lg, [0])
        r = t[lg]
        print(f"  {lg:6s} {r[0] * 100:9.0f} % {r[1] * 100:4.0f} % {r[2]:9d} {r[3]:5.1f} {r[4]:4d} {r[5]:4d} {st.mean(tax):7.2f} "
              f"{len(a) / yrs:9.2f} {(st.mean(x['fee'] for x in a) / 1000 if a else 0):10.0f} "
              f"{sum(1 for x in a if x['ovr'] >= 85):7d} {champ_sales:13d}")
    allr = [t[lg] for lg in LG]
    print(f"  alle:  Ø höchster Anteil {st.mean(x[1] for x in allr) * 100:.0f} %, Serien > 5: {sum(x[4] for x in allr)}, "
          f"> 8: {sum(x[5] for x in allr)} (von {sum(x[6] for x in allr)} Liga-Seeds)")
    a = d["abl"]
    if a:
        win = collections.Counter(x["win"] for x in a)
        flows = collections.Counter((x["from"], x["to"]) for x in a if x["from"] != x["to"])
        print(f"  Ablöse-Wechsel gesamt {len(a)} ({len(a) / yrs:.1f} je Jahr, {len(a) / yrs / 6:.2f} je Liga und Jahr): "
              f"Fenster {dict(win)}, OVR Median {st.median(x['ovr'] for x in a):.1f}, ab 85: "
              f"{sum(1 for x in a if x['ovr'] >= 85)}, ab 80: {sum(1 for x in a if x['ovr'] >= 80)}")
        print("  zwischen Ligen: " + ", ".join(f"{f}->{to} {n}" for (f, to), n in flows.most_common(8)))
    # Budgets: Top-3 je Liga 2026 / 2035, Verkäufer gegen Käufer
    print("  Kontostand Ø Top-3 je Liga (Tsd. €) 2026 -> 2035:  " + ", ".join(
        f"{lg} {_top3(d, lg, 2026):.0f}->{_top3(d, lg, 2035):.0f}" for lg in LG))
    net = collections.defaultdict(int)
    final = {}
    for b in d["budget"]:
        net[(b["seed"], b["team"])] += b["fin"] - b["fout"]
        if b["year"] == 2035:
            final[(b["seed"], b["team"])] = b["budget"]
    sellers = [final[k] for k, v in net.items() if v > 200000 and k in final]
    buyers = [final[k] for k, v in net.items() if v < -200000 and k in final]
    rest = [final[k] for k, v in net.items() if -200000 <= v <= 200000 and k in final]
    if sellers or buyers:
        print(f"  Kontostand 2035 Ø (Tsd. €): Netto-Verkäufer (> +200 Tsd. Ablöse über 10 Jahre) {len(sellers)} Teams "
              f"{(st.mean(sellers) / 1000 if sellers else 0):.0f}, Netto-Käufer {len(buyers)} Teams "
              f"{(st.mean(buyers) / 1000 if buyers else 0):.0f}, übrige {st.mean(rest) / 1000:.0f}")
    frei = list(d["frei"].values())
    print(f"  vereinslose Stars nach der Offseason OVR>=80 / >=85: Ø {st.mean(x[0] for x in frei):.1f} / "
          f"{st.mean(x[1] for x in frei):.1f}")
    exp = [s for s in d["star"] if s["ovr"] >= 85 and s["exp"] and s["team"]]
    if exp:
        c = collections.Counter(s["out"] for s in exp)
        n = len(exp)
        print("  auslaufende Stars OVR>=85 je Region, vereinslos: " + ", ".join(
            f"{reg[:6]} {100 * sum(1 for s in exp if s['region'] == reg and s['out'] == 'vereinslos') / max(1, sum(1 for s in exp if s['region'] == reg)):.0f} %"
            for reg in ["Korea", "China", "EMEA", "Nordamerika", "Brasilien und Lateinamerika", "APAC"])
            + f" (alle: verlängert {100 * (c['verlaengert'] + c['zurueck']) / n:.0f} %, vereinslos {100 * c['vereinslos'] / n:.0f} %)")
    if d["dev"]:
        print(f"  Liga-Schnitt größte Abweichung Ø {st.mean(d['dev']):.2f} (max {max(d['dev']):.2f}), Rücktrittsquote Ø "
              f"{st.mean(d['rate']):.2f} %")
    if d["moral"]:
        m = d["moral"]
        tot = sum(x[0] for x in m)
        buckets = [sum(x[i] for x in m) / tot * 100 for i in range(1, 7)]
        print(f"  Zufriedenheit vor der Offseason: Ø {st.mean(x[8] for x in m):.1f}; <20 {buckets[0]:.0f} %, 20–35 "
              f"{buckets[1]:.0f} %, 35–50 {buckets[2]:.0f} %, 50–65 {buckets[3]:.0f} %, 65–80 {buckets[4]:.0f} %, ab 80 "
              f"{buckets[5]:.0f} %")
        print(f"  Wechselwunsch vor der Offseason: {sum(x[7] for x in m) / tot * 100:.1f} % der Kaderspieler "
              f"(Ø {st.mean(x[7] for x in m):.0f} von {st.mean(x[0] for x in m):.0f})")
        wn = sum(d["wneu"].values())
        print(f"  neue Wechselwünsche je Jahr: {wn / yrs:.1f}; Hauptgründe: " + ", ".join(
            f"{k} {100 * v / wn:.0f} %" for k, v in d["wneu"].most_common()))


def _top3(d, lg, year):
    vals = []
    for sd in d["seeds"]:
        b = sorted((x["budget"] for x in d["budget"] if x["seed"] == sd and x["year"] == year and x["lg"] == lg), reverse=True)
        if b:
            vals.append(st.mean(b[:3]))
    return st.mean(vals) / 1000 if vals else float("nan")


summary(load(sys.argv[1]), "vorher " + sys.argv[1].rstrip("/\\").split("/")[-1])
print()
summary(load(sys.argv[2]), "nachher " + sys.argv[2].rstrip("/\\").split("/")[-1])
