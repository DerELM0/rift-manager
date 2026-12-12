"""Auswerter für die Mehr-Seed-Messung V8c (Geldflüsse und Gegendruck nach Titeln).

Liest seed_1.txt bis seed_5.txt aus dem angegebenen Ordner. Das sind die Ausgaben von
scenes/screens/debug_world_seeds.tscn, je Seed ein Godot-Prozess, zum Beispiel
(Git Bash, aus dem Repo-Root):

    godot --path rift-manager --headless res://scenes/screens/debug_world_seeds.tscn -- seeds=1 > out/seed_1.txt

Ausgewertet werden die Zeilen "Geldfluss-Info" und "Titel-Gegendruck-Info", getrennt
nach Jahr 1-3 und Jahr 4-10.

Aufruf:  python tools/world_seeds/agg_v8c.py <Ordner mit seed_1.txt ... seed_5.txt>
"""
import re,sys,statistics as st
S=sys.argv[1]
LG=["LCK","LPL","LEC","LCS","CBLOL","LCP"]
num=r'([-+]?[\d.]+)'
F=dict(spon=r'Sponsoren '+num, prize=r'Preisgeld '+num, sal=r'Gehälter '+num, staff=r'Staff '+num, op=r'Ergebnis '+num,
       sub=r'Zuschuss '+num, wd=r'Entnahme '+num, fee=r'Ablöse-Saldo '+num, bv=r'Budget '+num, bn=r'-> '+num, cap=r'Obergrenze '+num,
       lim=r'Rahmen '+num, pay=r'Jahresende '+num, over=r'über Rahmen (\d+)', gf=r'Gehalt/Forderung '+num, star=r'= (\d+) %', topp=r'höchsten Gehaltssumme (\d+)', starford=r'Forderung (\d+) =')
data={lg:{'E':{k:[] for k in F},'L':{k:[] for k in F}} for lg in LG}
G={'E':{},'L':{}}
first={}
for sd in range(1,6):
    for l in open(f"{S}/seed_{sd}.txt",encoding='utf-8',errors='replace'):
        m=re.match(r'Geldfluss-Info (\d{4}): (.*)',l)
        if m:
            y=int(m.group(1)); ph='E' if y<=2028 else 'L'
            for part in m.group(2).split(' | '):
                lg=part.split()[0]
                for k,rx in F.items():
                    v=float(re.search(rx,part).group(1)); data[lg][ph][k].append(v)
                if y==2026: first.setdefault(lg,[]).append(float(re.search(F['bv'],part).group(1)))
                if y==2035: first.setdefault(lg+'_end',[]).append(float(re.search(F['bn'],part).group(1)))
        m=re.match(r'Titel-Gegendruck-Info (\d{4}): (.*)',l)
        if m:
            y=int(m.group(1)); ph='E' if y<=2028 else 'L'
            for grp in m.group(2).split(' || '):
                name='M' if grp.startswith('Meister') else 'A'
                d=G[ph].setdefault(name,{})
                nums=dict(
                  n=int(re.search(r'Starter (\d+):',grp).group(1)),
                  repv=float(re.search(r'REP Ø ([\d.]+) ->',grp).group(1)), repn=float(re.search(r'-> ([\d.]+), Forderung',grp).group(1)),
                  fv=int(re.search(r'Forderung Ø (\d+) ->',grp).group(1)), fn=int(re.search(r'-> (\d+) Tsd. € \|',grp).group(1)),
                  aus=int(re.search(r'läuft aus (\d+)',grp).group(1)), verl=int(re.search(r'verlängert (\d+)',grp).group(1)),
                  va=int(re.search(r'Gehalt Ø (\d+) ->',grp).group(1)), vn=int(re.search(r'Gehalt Ø \d+ -> (\d+)',grp).group(1)), vf=int(re.search(r'Forderung vorher Ø (\d+)',grp).group(1)),
                  agew=int(re.search(r'\), gewechselt (\d+), vereinslos',grp).group(1)), afrei=int(re.search(r'vereinslos (\d+), Rücktritt',grp).group(1)), art=int(re.search(r'Rücktritt (\d+)',grp).group(1)),
                  lauf=int(re.search(r'unter Vertrag (\d+)',grp).group(1)), kk=int(re.search(r'kader_min\) (\d+)',grp).group(1)), kand=int(re.search(r'Kandidat (\d+), mit',grp).group(1)),
                  mang=int(re.search(r'mit Angebot (\d+)',grp).group(1)), ang=int(re.search(r'\(Angebote (\d+)',grp).group(1)), vab=int(re.search(r'Verkauf abgelehnt (\d+)',grp).group(1)),
                  gew=int(re.search(r'Angebote \d+, Verkauf abgelehnt \d+\), gewechselt (\d+)',grp).group(1)), tr=int(re.search(r'Treue/Hürde (\d+)',grp).group(1)), gs=int(re.search(r'geblieben sonst (\d+)',grp).group(1)))
                for k,v in nums.items(): d.setdefault(k,[]).append(v)
                for rn,rv in re.findall(r'(Starter stark genug|Kader voll|Importplatz|Gehaltsrahmen|Bewertung|anderer Bedarf) (\d+)',grp.split('Gründe ohne Angebot')[1]):
                    d.setdefault('R:'+rn,[]).append(int(rv))
mean=lambda x: st.mean(x) if x else 0
print("== Geldflüsse je Team (Tsd. €), Mittel Jahr 1–3 | Jahr 4–10 ==")
hdr=['spon','prize','sal','staff','op','sub','wd','fee','bv','bn','cap','lim','pay','over','gf','star','starford','topp']
print("Liga  "+" ".join(f"{h:>13s}" for h in hdr))
for lg in LG:
    print(f"{lg:6s}"+" ".join(f"{mean(data[lg]['E'][h]):6.1f}|{mean(data[lg]['L'][h]):6.1f}" for h in hdr))
print("\n== Budget Start -> Ende Jahr 10 und Zerlegung der Budgetänderung (Summe über 10 Jahre je Team, Mittel der Seeds) ==")
for lg in LG:
    tot={k: (sum(data[lg]['E'][k])+sum(data[lg]['L'][k]))/5 for k in ['op','sub','wd','fee']}
    b0=mean(first[lg]); b1=mean(first[lg+'_end'])
    print(f"{lg}: Budget Jahr 1 vor Buchung {b0:.0f} -> Ende {b1:.0f} (x{b1/b0:.2f}); Summe Ergebnis {tot['op']:+.0f}, Zuschuss +{tot['sub']:.0f}, Entnahme -{tot['wd']:.0f}, Ablöse {tot['fee']:+.0f}")
print("\n== Gegendruck nach Titeln (Summe über 5 Seeds; Mittelwerte Ø) ==")
for ph in 'EL':
    for name in 'MA':
        d=G[ph][name]; S_=lambda k: sum(d[k])
        print(f"{'J1-3' if ph=='E' else 'J4-10'} {'Meister' if name=='M' else 'andere'}: n {S_('n')}, REP {mean(d['repv']):.1f}->{mean(d['repn']):.1f}, Forderung {mean(d['fv']):.0f}->{mean(d['fn']):.0f} | läuft aus {S_('aus')}: verlängert {S_('verl')} (Gehalt {mean(d['va']):.0f}->{mean(d['vn']):.0f}, Forderung {mean(d['vf']):.0f}), gewechselt {S_('agew')}, vereinslos {S_('afrei')}, Rücktritt {S_('art')} | unter Vertrag {S_('lauf')}: Kader≤min {S_('kk')}, Kandidat {S_('kand')}, mit Angebot {S_('mang')} (Angebote {S_('ang')}, Verkauf abgelehnt {S_('vab')}), gewechselt {S_('gew')}, Treue/Hürde {S_('tr')}, sonst {S_('gs')} | Gründe: "+", ".join(f"{k[2:]} {sum(v)}" for k,v in d.items() if k.startswith('R:')))
