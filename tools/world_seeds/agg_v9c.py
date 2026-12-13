"""Auswerter für die V9c-Messung (Star-Forderungen, Offseason-Wege, Titel je Region).

Liest probe_<n>.txt (Ausgabe von tools/world_seeds/v9c_probe.gd) aus einem Ordner,
alle vorhandenen Seeds.

Aufruf:  python tools/world_seeds/agg_v9c.py <Ordner>
"""
import collections, glob, re, statistics as st, sys

LG = ["LCK", "LPL", "LEC", "LCS", "CBLOL", "LCP"]
REG = {"LCK": "Korea", "LPL": "China", "LEC": "EMEA", "LCS": "Nordamerika", "CBLOL": "Brasilien und Lateinamerika",
       "LCP": "APAC"}
LG_OF = {v: k for k, v in REG.items()}
CAP_REG = {"Korea", "China", "EMEA"}


def pct(n, d):
    return f"{100 * n / d:3.0f} %" if d else "  – "


def load(folder):
    d = {"star": [], "lref": {}, "champ": collections.defaultdict(list), "loss": [], "tax": [], "frei": [], "seeds": set()}
    for path in sorted(glob.glob(f"{folder}/probe_*.txt")):
        for line in open(path, encoding="utf-8", errors="replace"):
            p = line.rstrip("\n").split("|")
            if p[0] == "STAR":
                d["star"].append({"seed": int(p[1]), "year": int(p[2]), "name": p[3], "ovr": float(p[4]),
                                  "rep": int(p[5]), "age": int(p[6]), "region": p[7], "team": p[8], "exp": p[9] == "1",
                                  "sal0": int(p[10]), "demand": int(p[11]), "plain": int(p[12]), "thr": int(p[13]),
                                  "icap": int(p[14]), "ext": p[15] == "1", "out": p[16], "reg1": p[17], "team1": p[18],
                                  "sal1": int(p[19]), "honors": p[20] if len(p) > 20 else ""})
                d["seeds"].add(int(p[1]))
            elif p[0] == "LREF":
                d["lref"][(int(p[1]), int(p[2]), p[3])] = {"thr": int(p[4]), "lim_max": int(p[5]), "lim3": int(p[6]),
                                                           "bud_max": int(p[7]), "bud3": int(p[8])}
            elif p[0] == "CHAMP":
                d["champ"][(int(p[1]), p[3])].extend([p[4], p[5], p[6]])
            elif p[0] == "MEISTERVERLUST":
                d["loss"].append({"seed": int(p[1]), "year": int(p[2]), "lg": p[3], "team": p[4], "gone": int(p[5]),
                                  "bench": int(p[6]), "last": p[7] == "1"})
            elif p[0] == "TAX":
                d["tax"].append((p[3], int(p[4])))
            elif p[0] == "FREI":
                d["frei"].append((int(p[1]), int(p[2]), p[3], int(p[4]), int(p[5])))
    return d


def streak(seq):
    best = run = 0
    prev = None
    for c in seq:
        run = run + 1 if c == prev else 1
        prev = c
        best = max(best, run)
    return best


def part1(d):
    print("=== 1. Star-Forderungen (OVR >= 85 vor der Offseason) ===")
    stars = [s for s in d["star"] if s["ovr"] >= 85.0 and s["team"] != ""]
    print("Forderung (mit REP und Leistung) / Bezug. Bezug Cap-Region: Schwelle; ohne Cap: Gehaltsrahmen Ø der 3 "
          "reichsten Teams der Liga (zum Vergleich auch in Cap-Regionen).")
    print(f"  {'Region':28s} {'n':>5s} {'Median':>8s} {'>40%':>6s} {'>60%':>6s} {'>100%':>6s} | Rahmen-Top3: "
          f"{'Median':>6s} {'>40%':>6s} {'>60%':>6s} | Forderung Median, max (Tsd.)")
    for reg in ["Korea", "China", "EMEA", "Nordamerika", "Brasilien und Lateinamerika", "APAC"]:
        rows = [s for s in stars if s["region"] == reg]
        if not rows:
            continue
        lim = [s["demand"] / max(1, d["lref"][(s["seed"], s["year"], LG_OF[reg])]["lim3"]) for s in rows]
        dem = [s["demand"] for s in rows]
        if reg in CAP_REG:
            r = [s["demand"] / s["thr"] for s in rows]
            a = (f"{st.median(r) * 100:6.0f} % {pct(sum(x > .4 for x in r), len(r)):>6s} "
                 f"{pct(sum(x > .6 for x in r), len(r)):>6s} {pct(sum(x > 1 for x in r), len(r)):>6s}")
        else:
            a = f"{'–':>8s} {'–':>6s} {'–':>6s} {'–':>6s}"
        print(f"  {reg:28s} {len(rows):5d} {a} | {st.median(lim) * 100:9.0f} % {pct(sum(x > .4 for x in lim), len(lim)):>6s} "
              f"{pct(sum(x > .6 for x in lim), len(lim)):>6s} | {st.median(dem) / 1000:.0f}, {max(dem) / 1000:.0f}")
    ch = [s for s in stars if s["region"] == "China"]
    if ch:
        over = [s for s in ch if s["icap"] > 0 and s["demand"] > s["icap"]]
        print(f"  China: Forderung über der Einzel-Obergrenze bei {pct(len(over), len(ch))} der Stars "
              f"(Median Forderung/Obergrenze {st.median(s['demand'] / s['icap'] for s in ch if s['icap'] > 0) * 100:.0f} %)")
    # Forderung vs. tatsächlich gezahltes Gehalt der Stars mit laufendem Vertrag
    print("\nWas Stars mit laufendem Vertrag verdienen (Gehalt / Forderung heute, Median):")
    for reg in ["Korea", "China", "EMEA", "Nordamerika", "Brasilien und Lateinamerika", "APAC"]:
        rows = [s for s in stars if s["region"] == reg and not s["exp"] and s["sal0"] > 0]
        if rows:
            print(f"  {reg:28s} n {len(rows):4d}: Gehalt/Forderung {st.median(s['sal0'] / s['demand'] for s in rows) * 100:3.0f} %, "
                  f"Gehalt Median {st.median(s['sal0'] for s in rows) / 1000:.0f} Tsd.")

    print("\nOffseason-Wege der Stars mit auslaufendem Vertrag (OVR >= 85):")
    print(f"  {'Region':28s} {'n':>4s} {'verl.':>6s} {'zurück':>6s} {'Wechsel':>8s} {'davon Region':>12s} {'vereinsl.':>9s} "
          f"{'Rücktr.':>7s} | Gehalt/Forderung: verl. / Wechsel | Gehalt/Schwelle Wechsel")
    allmoves = collections.Counter()
    for reg in ["Korea", "China", "EMEA", "Nordamerika", "Brasilien und Lateinamerika", "APAC"]:
        rows = [s for s in stars if s["region"] == reg and s["exp"]]
        if not rows:
            continue
        c = collections.Counter(s["out"] for s in rows)
        sw = [s for s in rows if s["out"] == "gewechselt"]
        other = [s for s in sw if s["reg1"] != reg]
        for s in other:
            allmoves[(reg, s["reg1"])] += 1
        ext = [s["sal1"] / s["demand"] for s in rows if s["out"] in ("verlaengert", "zurueck") and s["demand"]]
        swr = [s["sal1"] / s["demand"] for s in sw if s["demand"]]
        thr = [s["sal1"] / s["thr"] for s in sw if s["thr"] > 0 and s["reg1"] == reg]
        n = len(rows)
        print(f"  {reg:28s} {n:4d} {pct(c['verlaengert'], n):>6s} {pct(c['zurueck'], n):>6s} {pct(len(sw), n):>8s} "
              f"{pct(len(other), n):>12s} {pct(c['vereinslos'], n):>9s} {pct(c['ruecktritt'], n):>7s} | "
              f"{(st.median(ext) * 100 if ext else float('nan')):4.0f} % / {(st.median(swr) * 100 if swr else float('nan')):4.0f} %"
              f" | {(st.median(thr) * 100 if thr else float('nan')):4.0f} %")
    if allmoves:
        print("  Wechsel in andere Regionen (auslaufend, OVR>=85): " + ", ".join(f"{a} -> {b}: {n}" for (a, b), n in allmoves.most_common()))
    # Stars mit Vertrag, die trotzdem wechseln
    bought = [s for s in stars if not s["exp"] and s["out"] == "gewechselt"]
    print(f"  Stars mit laufendem Vertrag, die wechseln: {len(bought)} (je Seed-Jahr {len(bought) / max(1, len(d['seeds']) * 10):.2f})")
    # Vereinslose Stars: Forderung bei Vertragsende
    fa = [s for s in stars if s["exp"] and s["out"] == "vereinslos"]
    if fa:
        print(f"  Vereinslos geblieben: {len(fa)}, Forderung/Bezug Median "
              f"{st.median(s['demand'] / (s['thr'] if s['thr'] > 0 else d['lref'][(s['seed'], s['year'], LG_OF[s['region']])]['lim3']) for s in fa) * 100:.0f} %"
              f", Alter Median {st.median(s['age'] for s in fa)}")

    print("\nMeisterteams: Starter verloren (weg = nicht mehr im Kader) in der folgenden Offseason")
    for title, rows in [("Meister Split 3", [r for r in d["loss"] if r["last"]]), ("alle Split-Meister", d["loss"])]:
        n = len(rows)
        g3 = sum(1 for r in rows if r["gone"] >= 3)
        gb3 = sum(1 for r in rows if r["gone"] + r["bench"] >= 3)
        print(f"  {title}: {n} Team-Jahre, 3+ Starter weg {pct(g3, n)} ({g3}), 3+ weg oder Bank {pct(gb3, n)}, "
              f"Ø weg {st.mean(r['gone'] for r in rows):.2f}")
        per = []
        for lg in LG:
            lr = [r for r in rows if r["lg"] == lg]
            if lr:
                per.append(f"{lg} {sum(1 for r in lr if r['gone'] >= 3)}/{len(lr)}")
        print("    je Liga (3+ weg / Team-Jahre): " + ", ".join(per))


def part2(d):
    seeds = sorted(d["seeds"])
    print(f"\n=== 2. Titel je Liga ({len(seeds)} Seeds × 30 Split-Titel) ===")
    print(f"  {'Liga':6s} {'höchster Anteil max':>20s} {'Ø':>5s} {'Anteil>40%':>11s} {'längste Serie max':>18s} {'Ø':>5s} "
          f"{'Serie>5':>8s} {'Teams Steuer/Jahr':>18s} {'Jahre ohne':>10s}")
    for lg in LG:
        shares, streaks = [], []
        for sd in seeds:
            seq = d["champ"][(sd, lg)]
            if seq:
                shares.append(collections.Counter(seq).most_common(1)[0][1] / len(seq))
                streaks.append(streak(seq))
        tax = [o for l, o in d["tax"] if l == lg]
        print(f"  {lg:6s} {max(shares) * 100:19.0f} % {st.mean(shares) * 100:4.0f} % {sum(x > .4 for x in shares):6d} v. {len(shares):2d} "
              f"{max(streaks):18d} {st.mean(streaks):5.1f} {sum(x > 5 for x in streaks):4d} v. {len(streaks):2d} "
              f"{st.mean(tax):18.2f} {sum(1 for x in tax if x == 0):6d} v. {len(tax)}")
    for ovr in (80.0, 85.0):
        moves = collections.Counter()
        back = collections.Counter()
        for s in d["star"]:
            if s["ovr"] < ovr or s["team"] == "" or s["team1"] == "" or s["out"] != "gewechselt":
                continue
            if s["region"] in CAP_REG and s["reg1"] not in CAP_REG:
                moves[(s["region"], s["reg1"])] += 1
            elif s["region"] not in CAP_REG and s["reg1"] in CAP_REG:
                back[(s["region"], s["reg1"])] += 1
        yrs = len(seeds) * 10
        print(f"  Stars OVR>={ovr:.0f} von Cap- in Nicht-Cap-Regionen: {sum(moves.values())} ({sum(moves.values()) / yrs:.2f} je Jahr)"
              f" – {', '.join(f'{a}->{b} {n}' for (a, b), n in moves.most_common())}")
        print(f"     umgekehrt (ohne Cap -> Cap): {sum(back.values())} ({sum(back.values()) / yrs:.2f} je Jahr)"
              f" – {', '.join(f'{a}->{b} {n}' for (a, b), n in back.most_common())}")
    tot = collections.defaultdict(lambda: [0, 0])
    for sd, yr, reg, a, b in d["frei"]:
        tot[(sd, yr)][0] += a
        tot[(sd, yr)][1] += b
    print(f"  Vereinslose Stars nach der Offseason OVR>=80 / >=85: Ø {st.mean(v[0] for v in tot.values()):.1f} / "
          f"{st.mean(v[1] for v in tot.values()):.1f}")
    print("  Bezug je Liga Ø (Tsd. €): Schwelle / Gehaltsrahmen reichstes / Ø Top-3 / Kontostand reichstes")
    for lg in LG:
        rows = [v for (sd, yr, l), v in d["lref"].items() if l == lg]
        print(f"    {lg:6s} {rows[0]['thr'] / 1000 if rows[0]['thr'] > 0 else 0:5.0f} / {st.mean(r['lim_max'] for r in rows) / 1000:5.0f}"
              f" / {st.mean(r['lim3'] for r in rows) / 1000:5.0f} / {st.mean(r['bud_max'] for r in rows) / 1000:5.0f}")


d = load(sys.argv[1])
part1(d)
part2(d)
