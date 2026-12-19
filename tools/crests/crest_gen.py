"""Rift Manager - Wappen-Generator (Musterreihe).

Baukasten aus drei Teilen, alle im Rahmen 120 x 120:
  FORM    : Umriss des Wappens
  MUSTER  : Zweitfarbe im Wappen (wird auf die Form geschnitten)
  SYMBOL  : Motiv in der Mitte

Gleiche Eingabe = gleiches Wappen. Teams stehen unten in TEAMS;
spaeter kommen die Spalten aus teams.csv (form, muster, symbol,
farbe, farbe2, symbolfarbe).
"""
import os

OUTLINE = "#0D1117"

# ---------------------------------------------------------------- Formen
SHAPES = {
    "schild":  "M18 12 H102 V56 C102 86 84 103 60 113 C36 103 18 86 18 56 Z",
    "rund":    "M60 10 A50 50 0 1 1 59.99 10 Z",
    "sechseck": "M60 8 L105 34 L105 86 L60 112 L15 86 L15 34 Z",
    "raute":   "M60 6 L112 60 L60 114 L8 60 Z",
    "plakette": "M34 12 H86 Q108 12 108 34 V86 Q108 108 86 108 H34 Q12 108 12 86 V34 Q12 12 34 12 Z",
}

# ---------------------------------------------------------------- Muster
# Flaechen in Zweitfarbe, werden mit clipPath auf die Form geschnitten.
PATTERNS = {
    "voll":      "",
    "gespalten": '<rect x="60" y="0" width="60" height="120"/>',
    "sparren":   '<path d="M0 120 L0 92 L60 52 L120 92 L120 120 Z"/>',
    "schraeg":   '<path d="M-10 36 L36 -10 L58 -10 L-10 58 Z M62 130 L130 62 L130 84 L84 130 Z"/>',
    "fuss":      '<rect x="0" y="80" width="120" height="40"/>',
    "streifen":  '<rect x="0" y="22" width="120" height="10"/><rect x="0" y="88" width="120" height="10"/>',
    "kreis":     '<circle cx="60" cy="60" r="31"/>',
}

# ---------------------------------------------------------------- Symbole
# Mittelpunkt 60/60, etwa 52 px gross. {c} = Symbolfarbe, {o} = Umriss.
def _sym(body):
    return body

SYMBOLS = {
    # Byeol = Stern: Funkelstern mit Umlaufbahn
    "stern": _sym(
        '<ellipse cx="60" cy="60" rx="34" ry="13" fill="none" stroke="{c}" stroke-width="4" transform="rotate(-24 60 60)"/>'
        '<path d="M60 30 C63 51 69 57 90 60 C69 63 63 69 60 90 C57 69 51 63 30 60 C51 57 57 51 60 30 Z" fill="{c}" stroke="{o}" stroke-width="2.5" stroke-linejoin="round"/>'
        '<circle cx="87" cy="44" r="4" fill="{c}"/>'),
    "doktorhut": _sym(
        '<path d="M60 34 L96 50 L60 66 L24 50 Z" fill="{c}" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
        '<path d="M40 58 V74 C46 81 74 81 80 74 V58 L60 67 Z" fill="{c}" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
        '<path d="M92 52 V74" stroke="{c}" stroke-width="4" stroke-linecap="round"/><circle cx="92" cy="78" r="5" fill="{c}"/>'),
    # Firebowl: Flamme
    "flamme": _sym(
        '<path d="M60 26 C64 40 80 46 82 64 C84 82 72 94 60 94 C46 94 36 84 37 68 C38 56 46 50 48 40 C54 46 54 54 56 58 C60 48 58 36 60 26 Z" fill="{c}" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
        '<path d="M60 62 C64 70 70 72 69 80 C68 87 64 90 60 90 C55 90 51 86 52 80 C53 74 58 72 60 62 Z" fill="{o}" opacity="0.55"/>'),
    # Chimaek: Haehnchenkeule
    "keule": _sym(
        '<g transform="rotate(-35 60 60)">'
        '<ellipse cx="60" cy="48" rx="20" ry="24" fill="{c}" stroke="{o}" stroke-width="3"/>'
        '<rect x="55" y="68" width="10" height="20" fill="#F3EBDD" stroke="{o}" stroke-width="3"/>'
        '<circle cx="53" cy="92" r="6" fill="#F3EBDD" stroke="{o}" stroke-width="3"/>'
        '<circle cx="67" cy="92" r="6" fill="#F3EBDD" stroke="{o}" stroke-width="3"/>'
        '<rect x="56.5" y="84" width="7" height="8" fill="#F3EBDD"/>'
        '<path d="M48 40 Q52 34 58 36 M62 50 Q66 46 70 48" stroke="{o}" stroke-width="2.5" fill="none" stroke-linecap="round"/>'
        '</g>'),
}


# ---- Ueberarbeitete Symbole (Runde 2)
import math as _m
def _burst(cx, cy, r1, r2, n, rot=0):
    pts=[]
    for i in range(n*2):
        r = r1 if i%2==0 else r2
        a = _m.radians(rot + i*180/n)
        pts.append(f"{cx+r*_m.sin(a):.1f},{cy-r*_m.cos(a):.1f}")
    return " ".join(pts)

# Funkturm: Gittermast mit Antenne und Wellen
SYMBOLS["funkturm"] = (
    '<g fill="none" stroke="{c}" stroke-linecap="round" stroke-width="6">'
    '<path d="M42 32 A20 20 0 0 0 42 60"/><path d="M78 32 A20 20 0 0 1 78 60"/>'
    '<path d="M33 28 A27 27 0 0 0 33 64"/><path d="M87 28 A27 27 0 0 1 87 64"/></g>'
    '<path d="M60 42 L42 98 H78 Z M60 62 L52 88 H68 Z" fill="{c}" fill-rule="evenodd" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M60 20 V42" stroke="{o}" stroke-width="8" stroke-linecap="round"/>'
    '<path d="M60 20 V42" stroke="{c}" stroke-width="4.5" stroke-linecap="round"/>'
    '<circle cx="60" cy="44" r="7" fill="{c}" stroke="{o}" stroke-width="3"/>'
    '<circle cx="60" cy="18" r="5" fill="#FF4D4D" stroke="{o}" stroke-width="2.5"/>'
)

# Schildkroete (Langlebigkeit) mit Schild-Panzer
def _hexagon(cx, cy, r):
    return " ".join(f"{cx+r*_m.cos(_m.radians(60*i+30)):.1f},{cy+r*_m.sin(_m.radians(60*i+30)):.1f}" for i in range(6))
SYMBOLS["schildkroete"] = (
    '<g fill="#7FD6A5" stroke="{o}" stroke-width="3" stroke-linejoin="round">'
    '<ellipse cx="60" cy="27" rx="9" ry="10"/>'
    '<ellipse cx="34" cy="44" rx="9" ry="6" transform="rotate(-35 34 44)"/>'
    '<ellipse cx="86" cy="44" rx="9" ry="6" transform="rotate(35 86 44)"/>'
    '<ellipse cx="36" cy="82" rx="9" ry="6" transform="rotate(35 36 82)"/>'
    '<ellipse cx="84" cy="82" rx="9" ry="6" transform="rotate(-35 84 82)"/>'
    '<path d="M60 92 L56 100 L64 100 Z"/></g>'
    '<circle cx="56" cy="24" r="1.8" fill="{o}"/><circle cx="64" cy="24" r="1.8" fill="{o}"/>'
    '<path d="M38 38 H82 V62 C82 78 72 87 60 92 C48 87 38 78 38 62 Z" fill="{c}" stroke="{o}" stroke-width="3.5" stroke-linejoin="round"/>'
    f'<polygon points="{_hexagon(60,58,10)}" fill="none" stroke="{{o}}" stroke-width="2.5"/>'
    '<g stroke="{o}" stroke-width="2.5" stroke-linecap="round">'
    '<line x1="60" y1="48" x2="60" y2="39"/><line x1="51.3" y1="53" x2="39" y2="46"/><line x1="68.7" y1="53" x2="81" y2="46"/>'
    '<line x1="51.3" y1="63" x2="40" y2="72"/><line x1="68.7" y1="63" x2="80" y2="72"/><line x1="60" y1="68" x2="60" y2="90"/></g>'
)

# Bananenmilch: Onggi-Flasche, Strohhalm, Banane, Tempo-Striche
SYMBOLS["bananenmilch"] = (
    '<g stroke="{o}" stroke-width="5" stroke-linecap="round"><line x1="16" y1="60" x2="30" y2="60"/><line x1="12" y1="72" x2="30" y2="72"/><line x1="18" y1="84" x2="30" y2="84"/></g>'
    '<g stroke="#FFFFFF" stroke-width="2.5" stroke-linecap="round"><line x1="17" y1="60" x2="29" y2="60"/><line x1="13" y1="72" x2="29" y2="72"/><line x1="19" y1="84" x2="29" y2="84"/></g>'
    '<path d="M66 40 L80 14" stroke="{o}" stroke-width="7" stroke-linecap="round"/>'
    '<path d="M66 40 L80 14" stroke="#FF5A7A" stroke-width="4" stroke-linecap="round"/>'
    '<path d="M52 40 H70 V46 C70 49 74 51 78 54 C86 59 89 66 89 74 C89 88 78 96 61 96 C44 96 34 88 34 74 C34 66 37 59 45 54 C49 51 52 49 52 46 Z" fill="{c}" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<rect x="49" y="34" width="24" height="8" rx="2.5" fill="#E9E2CF" stroke="{o}" stroke-width="2.5"/>'
    '<path d="M44 62 Q61 56 78 62" stroke="{o}" stroke-width="2" fill="none" opacity="0.35"/>'
    '<path d="M58 98 C74 104 94 94 98 74 C99 70 96 68 94 71 C88 86 74 92 60 89 C55 88 53 96 58 98 Z" fill="#FFD23F" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M64 93 C76 94 88 86 93 76" stroke="#E0A800" stroke-width="2.5" fill="none" stroke-linecap="round"/>'
    '<path d="M96 70 L98 64" stroke="{o}" stroke-width="4" stroke-linecap="round"/>'
    '<path d="M58 94 L54 95" stroke="#5A3B1E" stroke-width="4" stroke-linecap="round"/>'
)

# Kimchi-Topf (Onggi) mit Frost: Eiszapfen, Reif-Funkeln, Kohlblatt
SYMBOLS["frosttopf"] = (
    '<path d="M50 34 C46 26 52 20 58 24 C60 16 70 16 70 26 C76 24 80 32 72 36 Z" fill="#B8E986" stroke="{o}" stroke-width="2.5" stroke-linejoin="round"/>'
    '<path d="M60 34 L62 22" stroke="{o}" stroke-width="2" opacity="0.5"/>'
    '<path d="M34 44 C34 38 40 36 60 36 C80 36 86 38 86 44 C92 52 94 64 90 76 C86 88 76 94 60 94 C44 94 34 88 30 76 C26 64 28 52 34 44 Z" fill="#8A4B2A" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M32 50 C46 54 74 54 88 50" stroke="#5E2F18" stroke-width="3" fill="none"/>'
    '<path d="M30 78 C46 82 74 82 90 78" stroke="#5E2F18" stroke-width="3" fill="none"/>'
    '<path d="M32 40 C46 46 74 46 88 40 L88 46 C84 47 83 55 81 47 C78 49 77 60 74 49 C70 50 69 57 66 50 C62 50 61 62 57 50 C53 50 52 57 49 49 C46 49 45 58 42 48 C39 47 38 54 36 46 L32 46 Z" fill="{c}" stroke="{o}" stroke-width="2.5" stroke-linejoin="round"/>'
    '<path d="M60 64 L62.5 70.5 L69 73 L62.5 75.5 L60 82 L57.5 75.5 L51 73 L57.5 70.5 Z" fill="{c}"/>'
    '<path d="M44 60 L45.3 63.7 L49 65 L45.3 66.3 L44 70 L42.7 66.3 L39 65 L42.7 63.7 Z" fill="{c}" opacity="0.85"/>'
    '<path d="M77 82 L78 84.5 L80.5 85.5 L78 86.5 L77 89 L76 86.5 L73.5 85.5 L76 84.5 Z" fill="{c}" opacity="0.85"/>'
)

# PC-Bang: Roehrenmonitor mit Fadenkreuz vor "Bang"-Explosion
SYMBOLS["pcbang"] = (
    f'<polygon points="{_burst(60,58,40,28,12,8)}" fill="#FF3D7F" stroke="{{o}}" stroke-width="3" stroke-linejoin="round"/>'
    '<rect x="32" y="34" width="56" height="44" rx="7" fill="#2A2F38" stroke="{o}" stroke-width="3.5"/>'
    '<rect x="38" y="40" width="44" height="32" rx="4" fill="#0A1F14"/>'
    '<g stroke="{c}" stroke-width="3" stroke-linecap="round"><circle cx="60" cy="56" r="9" fill="none"/>'
    '<line x1="60" y1="43" x2="60" y2="50"/><line x1="60" y1="62" x2="60" y2="69"/><line x1="44" y1="56" x2="51" y2="56"/><line x1="69" y1="56" x2="76" y2="56"/></g>'
    '<circle cx="60" cy="56" r="2.5" fill="{c}"/>'
    '<path d="M52 78 L48 90 H72 L68 78 Z" fill="#2A2F38" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<rect x="40" y="88" width="40" height="7" rx="3" fill="#2A2F38" stroke="{o}" stroke-width="3"/>'
    '<circle cx="82" cy="73" r="2" fill="{c}"/>'
)


SYMBOLS["hanok"] = (
    '<g transform="translate(60 62) scale(0.84) translate(-60 -60)">'
    '<g stroke="{c}" stroke-width="5" stroke-linecap="round">'
    + "".join(f'<line x1="60" y1="18" x2="60" y2="26" transform="rotate({a} 60 58)"/>' for a in (-80,-55,-28,0,28,55,80))
    + '</g>'
    '<path d="M32 66 A28 28 0 0 1 88 66 Z" fill="{c}" stroke="{o}" stroke-width="3"/>'
    '<path d="M18 62 C30 66 40 60 48 54 H72 C80 60 90 66 102 62 C98 70 90 72 84 72 H36 C30 72 22 70 18 62 Z" fill="#2E3440" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M24 64 C32 67 40 64 46 59" stroke="#C9343A" stroke-width="2.5" fill="none" stroke-linecap="round"/>'
    '<path d="M96 64 C88 67 80 64 74 59" stroke="#C9343A" stroke-width="2.5" fill="none" stroke-linecap="round"/>'
    '<rect x="38" y="72" width="44" height="6" fill="#C9343A" stroke="{o}" stroke-width="2.5"/>'
    '<g fill="#C9343A" stroke="{o}" stroke-width="2.5"><rect x="41" y="78" width="7" height="20"/><rect x="72" y="78" width="7" height="20"/></g>'
    '<rect x="52" y="80" width="16" height="18" rx="1" fill="{o}"/>'
    '<path d="M30 98 H90" stroke="{o}" stroke-width="5" stroke-linecap="round"/>'
    '</g>'
)

def crest_svg(short, shape, pattern, symbol, color, color2, symcolor, scale=1.0, size=120):
    d = SHAPES[shape]
    pat = PATTERNS[pattern]
    sym = SYMBOLS[symbol].format(c=symcolor, o=OUTLINE)
    if scale != 1.0:
        sym = f'<g transform="translate(60 60) scale({scale}) translate(-60 -60)">{sym}</g>'
    cid = f"clip-{short}"
    return f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 120 120" width="{size}" height="{size}">
  <defs><clipPath id="{cid}"><path d="{d}"/></clipPath></defs>
  <path d="{d}" fill="{color}"/>
  <g clip-path="url(#{cid})" fill="{color2}">{pat}</g>
  <path d="{d}" fill="none" stroke="#FFFFFF" stroke-opacity="0.35" stroke-width="2" transform="translate(60 60) scale(0.88) translate(-60 -60)"/>
  {sym}
  <path d="{d}" fill="none" stroke="{OUTLINE}" stroke-width="5" stroke-linejoin="round"/>
</svg>
'''


import lck as _lck
import lpl as _lpl
import lec as _lec
import lcs as _lcs
import cblol as _cblol
import lcp as _lcp
for _m in (_lpl, _lec, _lcs, _cblol, _lcp):
    SYMBOLS.update(_m.S)
LEAGUES = {"LCK": _lck.TEAMS, "LPL": _lpl.TEAMS, "LEC": _lec.TEAMS, "LCS": _lcs.TEAMS, "CBLOL": _cblol.TEAMS, "LCP": _lcp.TEAMS}

if __name__ == "__main__":
    out = os.path.join(os.path.dirname(__file__), "svg")
    os.makedirs(out, exist_ok=True)
    for t in [t for ts in LEAGUES.values() for t in ts]:
        short, name, *rest = t
        with open(os.path.join(out, f"{short}.svg"), "w") as f:
            f.write(crest_svg(short, *rest))
    print(f"{sum(len(v) for v in LEAGUES.values())} Wappen geschrieben nach {out}")
