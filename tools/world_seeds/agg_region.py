"""Auswerter Regionsstärke (GDD 18.10). Aufruf: python tools/world_seeds/agg_region.py <Ordner>"""
import collections, glob, math, statistics as st, sys

sys.stdout.reconfigure(encoding="utf-8")
REG = ["Korea", "China", "EMEA", "Nordamerika", "Brasilien und Lateinamerika", "APAC"]
KURZ = dict(zip(REG, ["KR", "CN", "EMEA", "NA", "BR", "APAC"]))
EAST, WEST = {"Korea", "China"}, {"EMEA", "Nordamerika"}
D = collections.defaultdict(list)
for path in glob.glob(f"{sys.argv[1]}/probe_*.txt"):
    for line in open(path, encoding="utf-8", errors="replace"):
        p = line.rstrip("\n").split("|")
        if len(p) > 3:
            D[p[0]].append(p[1:])
mean = lambda v: st.mean(v) if v else float("nan")
seeds = {r[0] for r in D["TEAM"]}
print(f"Seeds {len(seeds)}, Nachspiel = echter Sieger: {sum(int(r[2]) for r in D['CHECK'])}/{len(D['CHECK'])}")

# 1. OVR der Top-3 je Region
T = collections.defaultdict(list)
for s, y, when, reg, sh, ovr, form, mor, chem, imp in D["TEAM"]:
    T[(s, int(y), when, reg)].append((float(ovr), float(form), float(mor), float(chem), int(imp)))
def top(y, when, reg, n=3, col=0):
    return mean([mean([t[col] for t in sorted(T[(s, y, when, reg)], reverse=True)[:n]]) for s in seeds if T.get((s, y, when, reg))])
years = sorted({k[1] for k in T})
for when in ("start", "worlds"):
    print(f"\nØ OVR der Top-3-Teams, Zeitpunkt {when} (und Abstand zum Mittel KR/CN)")
    for y in years:
        v = {r: top(y, when, r) for r in REG}
        e = (v["Korea"] + v["China"]) / 2
        print(f"  {y} " + " ".join(f"{KURZ[r]} {v[r]:.1f}" + (f" ({v[r]-e:+.1f})" if r not in EAST else "") for r in REG))
print("\nBestes Team je Region zu Beginn der World Championship, Ø und Abstand zum Mittel KR/CN")
for y in years:
    v = {r: top(y, "worlds", r, 1) for r in REG}
    e = (v["Korea"] + v["China"]) / 2
    print(f"  {y} " + " ".join(f"{KURZ[r]} {v[r]:.1f}" + (f" ({v[r]-e:+.1f})" if r not in EAST else "") for r in REG))
n = tot = 0
for s in seeds:
    for y in years:
        b = {r: max(t[0] for t in T[(s, y, "worlds", r)]) for r in REG}
        tot += 1
        n += max(b, key=b.get) in WEST
print(f"Jahre, in denen das OVR-stärkste Team der Welt (Beginn der World Championship) aus dem Westen kommt: {n}/{tot}")

# 2. Siegquoten
S = []
for r in D["SER"]:
    s, y, tour, stage, bo, ko, ra, rb, oa, ob, fa, fb, wa, wb, a, b = r
    S.append(dict(s=s, y=int(y), t=tour, st=stage, bo=int(bo), ko=int(ko), ra=ra, rb=rb, oa=float(oa), ob=float(ob),
                  fa=float(fa), fb=float(fb), wa=int(wa), wb=int(wb), a=a, b=b, win=int(wa) > int(wb)))
def grp(r):
    return "Ost" if r in EAST else "EMEA" if r == "EMEA" else "NA" if r == "Nordamerika" else "BR/APAC"
print("\nSiegquote Ost (KR+CN) gegen … je Format, Mid-Year Masters und World Championship: Quote (Serien), Ø OVR-Vorsprung, Ø Formvorsprung")
for g in ("EMEA", "NA", "BR/APAC"):
    for bo in (1, 3, 5):
        w, go, gf = [], [], []
        for m in S:
            if m["t"] == "opener" or m["bo"] != bo:
                continue
            x, yy = grp(m["ra"]), grp(m["rb"])
            if {x, yy} != {"Ost", g}:
                continue
            sg = 1 if x == "Ost" else -1
            w.append(m["win"] == (sg == 1)); go.append(sg * (m["oa"] - m["ob"])); gf.append(sg * (m["fa"] - m["fb"]))
        print(f"  {g:8} Bo{bo}: {100*mean(w):.0f} % ({len(w)})  OVR {mean(go):+.1f}  Form {mean(gf):+.2f}")
print("\nMatrix Siegquote Zeile gegen Spalte, Mid-Year Masters+World Championship, alle Formate (Serien)")
for r in REG:
    row = []
    for q in REG:
        w = [m["win"] == (m["ra"] == r) for m in S if m["t"] != "opener" and {m["ra"], m["rb"]} == {r, q} and r != q]
        row.append(f"{KURZ[q]} {100*mean(w):.0f} % ({len(w)})" if w else f"{KURZ[q]} –")
    print(f"  {KURZ[r]:4} " + " | ".join(row))
print("\nSiegquote des nach OVR stärkeren Teams nach Abstand (alle Turniere)")
for bo in (1, 3, 5):
    out = []
    for lo, hi in ((0, 2), (2, 4), (4, 6), (6, 9), (9, 99)):
        w = [m["win"] == (m["oa"] > m["ob"]) for m in S if m["bo"] == bo and lo <= abs(m["oa"] - m["ob"]) < hi]
        out.append(f"{lo}–{hi if hi < 99 else '…'}: " + (f"{100*mean(w):.0f} % ({len(w)})" if w else "–"))
    print(f"  Bo{bo}: " + " | ".join(out))
def logit(rows, feats):
    w = [0.0] * len(feats)
    for _ in range(25):
        k = len(w); g = [0.0] * k; h = [[1e-9 * (i == j) for j in range(k)] for i in range(k)]
        for m in rows:
            x = [f(m) for f in feats]
            p = 1 / (1 + math.exp(-sum(a * b for a, b in zip(w, x))))
            for i in range(k):
                g[i] += (m["win"] - p) * x[i]
                for j in range(k):
                    h[i][j] += p * (1 - p) * x[i] * x[j]
        a = [h[i] + [g[i]] for i in range(k)]
        for i in range(k):
            pv = a[i][i]; a[i] = [v / pv for v in a[i]]
            for j in range(k):
                if j != i:
                    f = a[j][i]; a[j] = [v - f * u for v, u in zip(a[j], a[i])]
        w = [wi + a[i][k] for i, wi in enumerate(w)]
    se = [math.sqrt(1 / h[i][i]) for i in range(k)]
    return w, se
print("\nLogit Bo5: Wirkung je Punkt (Siegchance ~ OVR + Form; Zusatz Westteam = Vorteil, den OVR und Form nicht erklären)")
b5 = [m for m in S if m["bo"] == 5]
w, se = logit(b5, [lambda m: m["oa"] - m["ob"], lambda m: m["fa"] - m["fb"],
                   lambda m: (m["ra"] in WEST) - (m["rb"] in WEST)])
print(f"  OVR {w[0]:.3f} | Form {w[1]:.3f} | Westteam {w[2]:+.3f} (± {se[2]:.2f})")

# 3. Westliche Titel
print("\nTitel je Region und Turnier, mit OVR und OVR-Rang des Siegers im Feld")
for t in ("mym", "worlds"):
    rows = [r for r in D["WIN"] if r[2] == t]
    for reg in REG:
        v = [(float(r[4]), int(r[5])) for r in rows if r[3] == reg]
        if v:
            rk = collections.Counter(min(x[1], 6) for x in v)
            print(f"  {t:7}{KURZ[reg]:5} {len(v):3} ({100*len(v)/len(rows):.1f} %)  Ø OVR {mean([x[0] for x in v]):.1f}  Rang 1: {rk[1]}, 2–3: {rk[2]+rk[3]}, 4–5: {rk[4]+rk[5]}, 6+: {rk[6]}")
champ = {(r[0], int(r[1])): r[3] for r in D["WIN"] if r[2] == "worlds"}
for reg in ("EMEA", "Nordamerika", "Korea", "China"):
    gaps, close, tot, form, under = [], 0, 0, [], 0
    for (s, y), cr in champ.items():
        if cr != reg:
            continue
        ms = [m for m in S if m["s"] == s and m["y"] == y and m["t"] == "worlds" and m["st"].startswith("K.")]
        last = ms[-1]; me = last["a"] if last["win"] else last["b"]
        for m in ms:
            if me not in (m["a"], m["b"]):
                continue
            sg = 1 if m["a"] == me else -1
            gaps.append(sg * (m["oa"] - m["ob"])); form.append(sg * (m["fa"] - m["fb"])); tot += 1
            close += abs(m["wa"] - m["wb"]) == 1; under += gaps[-1] < 0
    print(f"  K.-o.-Siege der World-Championship-Sieger aus {KURZ[reg]}: {tot} Serien, 3:2 in {100*close/max(1,tot):.0f} %, als Außenseiter nach OVR {100*under/max(1,tot):.0f} %, Ø OVR-Vorsprung {mean(gaps):+.1f}, Ø Form {mean(form):+.2f}")
per = collections.defaultdict(collections.Counter)
for (s, y), r in champ.items():
    per["2026–2028" if y < 2029 else "2029–2031" if y < 2032 else "2032–2035"][r] += 1
for k in sorted(per):
    c = per[k]; n = sum(c.values())
    print(f"  World-Championship-Titel {k}: " + " ".join(f"{KURZ[r]} {100*c[r]/n:.0f} %" for r in REG))

# 4. Form und Importe
print("\nForm (Spanne 3,0, OVR-Punkte), Moral und Chemistry der Top-3-Teams zu Beginn der World Championship, alle Jahre")
for r in REG:
    print(f"  {KURZ[r]:5} Form {mean([top(y,'worlds',r,3,1) for y in years]):+.2f}  Moral {mean([top(y,'worlds',r,3,2) for y in years]):+.2f}  Chem {mean([top(y,'worlds',r,3,3) for y in years]):.1f}")
I = collections.defaultdict(list)
for s, y, reg, sh, pl, cnt, oi, oo in D["IMP"]:
    I[(reg, int(y))].append((int(pl), int(cnt), float(oi), float(oo)))
print("\nImporte unter den Startern je Team: Top 3 / Liga; OVR Importe gegen Eigene (Top 3)")
for r in ("Korea", "China", "EMEA", "Nordamerika"):
    for y in (years[0], years[len(years) // 2], years[-1]):
        v = I[(r, y)]; t3 = [x for x in v if x[0] <= 3]
        print(f"  {KURZ[r]:5}{y}: {mean([x[1] for x in t3]):.2f} / {mean([x[1] for x in v]):.2f}; Importe {mean([x[2] for x in t3 if x[1]]):.1f} gegen Eigene {mean([x[3] for x in t3 if x[1] < 5]):.1f}")
print("\nSpieler unter Vertrag ab 80 / ab 85 OVR je Region (davon Importe), Ø je Welt")
for y in years:
    print(f"  {y} " + " | ".join(f"{KURZ[r]} " + "/".join(f"{mean([int(x[k]) for x in D['STAR'] if x[2]==r and int(x[1])==y]):.1f}" for k in (3, 4))
          + f" ({mean([int(x[5]) for x in D['STAR'] if x[2]==r and int(x[1])==y]):.1f}/{mean([int(x[6]) for x in D['STAR'] if x[2]==r and int(x[1])==y]):.1f})" for r in REG))
M = collections.Counter()
for s, y, a, b, o in D["MOVE"]:
    if float(o) >= 80: M[(a, b)] += 1
k = len(seeds) * (len(years) - 1)
print("\nRegionswechsel von Spielern ab 80 OVR je Jahr und Welt (ab 0,05)")
for (a, b), n in M.most_common():
    if n / k >= 0.05: print(f"  {KURZ[a]} -> {KURZ[b]}: {n/k:.2f}")
g = lambda r: "Ost" if r in EAST else "West" if r in WEST else "Rest"
N = collections.Counter()
for (a, b), n in M.items(): N[(g(a), g(b))] += n
print("  Summe: " + ", ".join(f"{a}->{b} {n/k:.2f}" for (a, b), n in N.most_common()))

# 5. Nachgespielte World Championship
print("\nWorlds nachgespielt mit denselben Teams (Titelanteil je Szenario)")
R = collections.defaultdict(collections.Counter)
for s, y, sc, reg, n in D["REP"]: R[sc][reg] += int(n)
for sc, c in R.items():
    n = sum(c.values())
    print(f"  {sc:13} n={n} " + " ".join(f"{KURZ[r]} {100*c[r]/n:.1f} %" for r in REG) + f"  | KR+CN {100*(c['Korea']+c['China'])/n:.1f} %")
