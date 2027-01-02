"""Auswerter für die Messung Welt-Standards (CEL 14/16, originalgetreue Formate, 19.12.2026).

Liest probe_<n>.txt aus tools/world_seeds/fmt_probe.gd (je Ordner alle Seeds) und vergleicht
vorher / nachher: Titelanteile (bestes Team je Liga in 10 Jahren), längste Titelserien,
Liga-Schnitt OVR (Jahr 1 und 10), Spiele je Team und Jahr, internationale Titel je Region.

Aufruf:  python tools/world_seeds/agg_fmt.py <Ordner vorher> <Ordner nachher>
"""
import collections, glob, statistics as st, sys

LG = ["KEL", "CEL", "EPL", "NAPL", "LBR", "PPC"]
REG = ["Korea", "China", "EMEA", "Nordamerika", "Brasilien und Lateinamerika", "APAC"]
TOUR = ["opener", "mym", "worlds"]


def load(folder):
    d = {"champ": collections.defaultdict(list), "games": collections.defaultdict(list),
         "avg": collections.defaultdict(list), "intl": collections.defaultdict(collections.Counter),
         "final": collections.defaultdict(collections.Counter), "seeds": set(),
         "wslot": collections.defaultdict(list)}
    for path in sorted(glob.glob(f"{folder}/probe_*.txt")):
        for line in open(path, encoding="utf-8", errors="replace"):
            p = line.rstrip("\n").split("|")
            if p[0] == "CHAMP":
                sd, yr, lg = int(p[1]), int(p[2]), p[3]
                d["seeds"].add(sd)
                d["champ"][(sd, lg)].append((yr, p[4:]))
            elif p[0] == "GAMES":
                sd, yr, lg, split, teams, series, games = int(p[1]), int(p[2]), p[3], int(p[4]), int(p[5]), int(p[6]), int(p[7])
                d["games"][(lg, sd, yr)].append((split, teams, series, games))
            elif p[0] == "AVG":
                d["avg"][(p[3], int(p[2]))].append(float(p[5]))
            elif p[0] == "WSLOT":
                d["wslot"][p[3]].append(int(p[4]))
            elif p[0] == "INTL":
                d["intl"][p[3]][p[5]] += 1
                d["final"][p[3]][p[7]] += 1
    return d


def title_stats(d, lg):
    shares, streaks, distinct = [], [], []
    for sd in sorted(d["seeds"]):
        years = sorted(d["champ"].get((sd, lg), []))
        titles = [c for _, cs in years for c in cs if c]
        if not titles:
            continue
        cnt = collections.Counter(titles)
        shares.append(cnt.most_common(1)[0][1] / len(titles))
        distinct.append(len(cnt))
        best, cur, last = 0, 0, None
        for c in titles:
            cur = cur + 1 if c == last else 1
            last = c
            best = max(best, cur)
        streaks.append(best)
    return shares, streaks, distinct


def games_per_team(d, lg):
    vals = []
    for (l, sd, yr), rows in d["games"].items():
        if l != lg:
            continue
        teams = max(r[1] for r in rows)
        vals.append(sum(r[3] for r in rows) / teams)
    return vals


def fmt(v, digits=2):
    return f"{st.mean(v):.{digits}f}" if v else "–"


def main():
    a, b = load(sys.argv[1]), load(sys.argv[2])
    print(f"Seeds vorher {len(a['seeds'])}, nachher {len(b['seeds'])}\n")
    print("Titel je Liga (30 Split-Titel in 10 Jahren): Anteil des besten Teams, längste Serie in Folge, verschiedene Meister")
    for lg in LG:
        sa, ka, da = title_stats(a, lg)
        sb, kb, db = title_stats(b, lg)
        print(f"  {lg:6} Anteil {fmt(sa)} -> {fmt(sb)} | Serie Ø {fmt(ka,1)} (max {max(ka) if ka else 0}) -> {fmt(kb,1)} (max {max(kb) if kb else 0})"
              f" | Meister Ø {fmt(da,1)} -> {fmt(db,1)}")
    print("\nSpiele je Team und Jahr (alle drei Splits, mit Playoffs)")
    for lg in LG:
        print(f"  {lg:6} {fmt(games_per_team(a, lg),1)} -> {fmt(games_per_team(b, lg),1)}")
    print("\nLiga-Schnitt OVR der Starter (Jahr 2026 / 2035) und größte Abweichung vom Schnitt aller Ligen")
    for lg in LG:
        print(f"  {lg:6} {fmt(a['avg'].get((lg, 2026), []))} / {fmt(a['avg'].get((lg, 2035), []))}"
              f" -> {fmt(b['avg'].get((lg, 2026), []))} / {fmt(b['avg'].get((lg, 2035), []))}")
    for name, d in (("vorher", a), ("nachher", b)):
        devs = []
        for sd in d["seeds"]:
            pass
        means = {lg: st.mean(d["avg"].get((lg, 2035), [0])) for lg in LG}
        allm = st.mean(means.values())
        print(f"  {name}: größte Abweichung 2035 vom Schnitt {max(abs(v - allm) for v in means.values()):.2f}")
    print("\nInternationale Titel je Region (Sieger / Finalist, Summe über alle Seeds)")
    for t in TOUR:
        print(f"  {t}")
        for r in REG:
            print(f"    {r:28} Sieger {a['intl'][t][r]:3} -> {b['intl'][t][r]:3} | Finalist {a['final'][t][r]:3} -> {b['final'][t][r]:3}")
    print("\nWorlds-Plätze je Region im Schnitt pro Jahr (mit Mid-Year-Masters-Sieger und Zusatzplatz; '–' = nicht gemessen)")
    for r in REG:
        va, vb = a["wslot"].get(r, []), b["wslot"].get(r, [])
        na = len(a["seeds"]) * 10 if va else 0
        nb = len(b["seeds"]) * 10 if vb else 0
        print(f"    {r:28} {sum(va)/na if na else float('nan'):.2f} -> {sum(vb)/nb if nb else float('nan'):.2f}")


if __name__ == "__main__":
    main()
