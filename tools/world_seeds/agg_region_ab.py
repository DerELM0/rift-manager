"""Vergleich der Varianten Regionale Entwicklung (GDD 18.10, 01.01.2027).
Aufruf: python tools/world_seeds/agg_region_ab.py <Ordner> [<Ordner> …]
Dateien probe_<Variante × 1000 + Seed>.txt aus region_probe.gd (Variante 0 = regions.csv)."""
import collections, glob, math, re, statistics as st, sys

sys.stdout.reconfigure(encoding="utf-8")
REG = {"Korea": "KR", "China": "CN", "EMEA": "EMEA", "Nordamerika": "NA", "Brasilien und Lateinamerika": "BR", "APAC": "APAC"}
LIGA = {"Korea": "KEL", "China": "CEL", "EMEA": "EPL", "Nordamerika": "NAPL", "Brasilien und Lateinamerika": "LBR", "APAC": "PPC"}
mean = lambda v: st.mean(v) if v else float("nan")
V = collections.defaultdict(lambda: collections.defaultdict(list))
for folder in sys.argv[1:]:
    for path in glob.glob(f"{folder}/probe_*.txt"):
        k = int(re.search(r"probe_(\d+)", path).group(1))
        for line in open(path, encoding="utf-8", errors="replace"):
            p = line.rstrip("\n").split("|")
            if len(p) > 3:
                V[k // 1000][p[0]].append(p[1:])

def pct(c, n):
    return " ".join(f"{s} {100*c[r]/n:.1f}" for r, s in REG.items()) + f" | KR+CN {100*(c['Korea']+c['China'])/n:.1f} %"

for v in sorted(V):
    D = V[v]
    seeds = sorted({r[0] for r in D["TEAM"]})
    print(f"\n===== Variante {v} ({len(seeds)} Seeds) =====  Nachspiel geprüft {sum(int(r[2]) for r in D['CHECK'])}/{len(D['CHECK'])}")
    for t in ("worlds", "mym"):
        c = collections.Counter(r[3] for r in D["WIN"] if r[2] == t)
        print(f"Titel {t}: {pct(c, sum(c.values()))} (n={sum(c.values())})")
    per, tot, by = collections.defaultdict(collections.Counter), collections.Counter(), collections.defaultdict(collections.Counter)
    for s, y, sc, reg, n in D["REP"]:
        if sc == "heute":
            tot[reg] += int(n); by[s][reg] += int(n)
            per["2026" if y == "2026" else "2027–2030" if int(y) < 2031 else "2031–2035"][reg] += int(n)
    if not by:
        by["-"]["Korea"] = tot["Korea"] = 1  # Lauf ohne Nachspiel
    shares = [(c["Korea"] + c["China"]) / sum(c.values()) for c in by.values()]
    print(f"Nachgespielt: {pct(tot, sum(tot.values()))} (± {100*(st.stdev(shares) if len(shares) > 1 else 0)/math.sqrt(len(shares)):.1f} Standardfehler)")
    for k in sorted(per):
        print(f"  {k}: {pct(per[k], sum(per[k].values()))}")
    T = collections.defaultdict(list)
    for s, y, when, reg, sh, ovr, *_ in D["TEAM"]:
        T[(s, int(y), when, reg)].append(float(ovr))
    def top(y, reg, n, when="worlds"):
        return mean([mean(sorted(T[(s, y, when, reg)], reverse=True)[:n]) for s in seeds])
    print("Top-3-OVR zu Beginn der World Championship (Abstand zum Mittel KR/CN)")
    for y in (2026, 2028, 2030, 2032, 2035):
        x = {r: top(y, r, 3) for r in REG}; e = (x["Korea"] + x["China"]) / 2
        print(f"  {y} " + " ".join(f"{s} {x[r]:.1f} ({x[r]-e:+.1f})" for r, s in REG.items()))
    print("Liga-Schnitt OVR der Starter, Jahresbeginn: 2026 / 2030 / 2035, größte Abweichung des Seed-Mittels vom Start")
    for r in REG:
        a = {y: mean([mean(T[(s, y, "start", r)]) for s in seeds]) for y in range(2026, 2036)}
        print(f"  {LIGA[r]:5} {a[2026]:.1f} / {a[2030]:.1f} / {a[2035]:.1f}  {max((a[y]-a[2026] for y in a), key=abs):+.1f}")
    worst = [max(abs(mean(T[(s, y, 'start', r)]) - mean(T[(s, 2026, 'start', r)])) for r in REG for y in range(2027, 2036)) for s in seeds]
    print(f"  Ziel ±2 je Welt: größte Abweichung im Mittel {mean(worst):.2f}, Welten im Ziel {sum(w <= 2 for w in worst)}/{len(worst)}")
    share, run = collections.defaultdict(list), collections.defaultdict(list)
    W = collections.defaultdict(list)
    for s, y, lg, *ch in sorted(D["CHAMP"], key=lambda r: int(r[1])):
        W[(lg, s)] += [c for c in ch if c]
    for (lg, s), ch in W.items():
        share[lg].append(max(collections.Counter(ch).values()) / len(ch))
        best = cur = 1
        for a, b in zip(ch, ch[1:]):
            cur = cur + 1 if a == b else 1; best = max(best, cur)
        run[lg].append(best)
    print("Titelanteil des besten Teams / längste Serie: " + ", ".join(f"{l} {mean(share[l]):.2f}/{mean(run[l]):.1f}" for l in LIGA.values() if l in share))
    for w in ("start", "worlds"):
        f = [(int(r[1]), int(r[3]), int(r[4])) for r in D["FA"] if r[2] == w and int(r[1]) > 2026]
        print(f"Vereinslose ab 80 / ab 85 OVR je Welt ({'Jahresbeginn' if w == 'start' else 'Beginn der World Championship'}, 2027–2035): {mean([x[1] for x in f]):.2f} / {mean([x[2] for x in f]):.2f}")
    if D["UEB"]:
        for name, a, b in (("alle Starter", 3, 4), ("Top-3-Teams", 5, 6)):
            print(f"Starter über Potential, 2030–2035, {name}: " + " ".join(
                f"{s} {100*sum(int(x[b]) for x in D['UEB'] if x[2]==r and int(x[1])>=2030)/sum(int(x[a]) for x in D['UEB'] if x[2]==r and int(x[1])>=2030):.0f} %" for r, s in REG.items()))
    if D["VERT"]:
        print("OVR aller Spieler unter Vertrag, Jahresbeginn: Mittel / P10 / P50 / P90 / Max | ab 80 / ab 85 / ab 90")
        for y in ("2026", "2029", "2032", "2036"):
            x = [list(map(float, r[3:])) for r in D["VERT"] if r[1] == y]
            m = [mean([a[i] for a in x]) for i in range(8)]
            print(f"  {y} " + " / ".join(f"{q:.1f}" for q in m[:5]) + " | " + " / ".join(f"{q:.1f}" for q in m[5:]))
    print("Spieler ab 85 OVR je Region, 2026 / 2030 / 2035: " + " | ".join(f"{s} " + "/".join(
        f"{mean([int(x[4]) for x in D['STAR'] if x[2]==r and x[1]==y]):.1f}" for y in ("2026", "2030", "2035")) for r, s in REG.items()))
    I = collections.defaultdict(list)
    for s, y, reg, sh, pl, cnt, *_ in D["IMP"]:
        I[reg].append(int(cnt))
    print("Importe je Team (Starter): " + " ".join(f"{s} {mean(I[r]):.2f}" for r, s in REG.items()))
    g = lambda r: "Ost" if r in ("Korea", "China") else "West" if r in ("EMEA", "Nordamerika") else "Rest"
    M = collections.Counter((g(a), g(b)) for s, y, a, b, o in D["MOVE"] if float(o) >= 80)
    print("Wechsel ab 80 OVR je Jahr: " + ", ".join(f"{a}->{b} {n/len(seeds)/9:.2f}" for (a, b), n in M.most_common() if a != b))
