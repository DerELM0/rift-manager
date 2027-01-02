"""Rift Manager - Logos fuer Ligen und internationale Turniere.

Stil wie die Team-Wappen (flach, dicker dunkler Rand), aber als
Abzeichen mit Kuerzel. Schrift wird in Pfade umgewandelt (Inter,
SIL Open Font License), damit Godot keine Schrift braucht.
Rahmen 160 x 160. Aufruf: python league_gen.py  -> svg/<id>.svg
"""
import os
from fontTools.ttLib import TTFont
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen

OUTLINE = "#0D1117"
FONT_PATH = os.environ.get("RM_FONT", "/usr/share/fonts/opentype/inter/Inter-Black.otf")
_font = TTFont(FONT_PATH)
_gs = _font.getGlyphSet()
_cmap = _font.getBestCmap()
_upm = _font["head"].unitsPerEm


def text_path(text, size, cx, baseline, tracking=0.0):
    """Text als SVG-Pfad, horizontal zentriert auf cx."""
    scale = size / _upm
    names = [_cmap[ord(ch)] for ch in text]
    widths = [_gs[n].width for n in names]
    total = sum(widths) + tracking * _upm * (len(names) - 1)
    x = cx / scale - total / 2
    d = []
    for n, w in zip(names, widths):
        pen = SVGPathPen(_gs)
        tp = TransformPen(pen, (scale, 0, 0, -scale, x * scale, baseline))
        _gs[n].draw(tp)
        d.append(pen.getCommands())
        x += w + tracking * _upm
    return " ".join(d)


def star(cx, cy, r1, r2, n=5, rot=0):
    import math
    pts = []
    for i in range(n * 2):
        r = r1 if i % 2 == 0 else r2
        a = math.radians(rot + i * 180 / n)
        pts.append(f"{cx + r * math.sin(a):.1f},{cy - r * math.cos(a):.1f}")
    return " ".join(pts)


def logo(lid, c1, c2, accent, symbol, abbr, abbr_size=40, frame="rund"):
    frames = {
        "rund": '<circle cx="80" cy="80" r="72" fill="{c1}"/>',
        "schild": '<path d="M16 14 H144 V80 C144 118 116 140 80 152 C44 140 16 118 16 80 Z" fill="{c1}"/>',
        "sechseck": '<path d="M80 6 L146 43 L146 117 L80 154 L14 117 L14 43 Z" fill="{c1}"/>',
        "plakette": '<rect x="10" y="10" width="140" height="140" rx="30" fill="{c1}"/>',
    }
    outlines = {
        "rund": '<circle cx="80" cy="80" r="72" fill="none" stroke="{o}" stroke-width="6"/>',
        "schild": '<path d="M16 14 H144 V80 C144 118 116 140 80 152 C44 140 16 118 16 80 Z" fill="none" stroke="{o}" stroke-width="6" stroke-linejoin="round"/>',
        "sechseck": '<path d="M80 6 L146 43 L146 117 L80 154 L14 117 L14 43 Z" fill="none" stroke="{o}" stroke-width="6" stroke-linejoin="round"/>',
        "plakette": '<rect x="10" y="10" width="140" height="140" rx="30" fill="none" stroke="{o}" stroke-width="6"/>',
    }
    clip = frames[frame].replace(' fill="{c1}"', "")
    band_y = 100
    abbr_d = text_path(abbr, abbr_size, 80, band_y + abbr_size * 0.36 + 14)
    return f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 160 160" width="160" height="160">
  <defs><clipPath id="clip-{lid}">{clip}</clipPath></defs>
  {frames[frame].format(c1=c1)}
  <g clip-path="url(#clip-{lid})">
    <rect x="0" y="{band_y}" width="160" height="60" fill="{c2}"/>
    <rect x="0" y="{band_y}" width="160" height="4" fill="{accent}"/>
  </g>
  <g transform="translate(0 -4)">{symbol.format(c=accent, o=OUTLINE, c1=c1, c2=c2)}</g>
  <path d="{abbr_d}" fill="#FFFFFF" stroke="{OUTLINE}" stroke-width="1.5" paint-order="stroke"/>
  {outlines[frame].format(o=OUTLINE)}
</svg>
'''


# ------------------------------------------------------------ Symbole
# Symbolbereich etwa x 30-130, y 22-96
SYM = {}

# KEL: zwei verschlungene Halbkreise (rot/blau) mit Stern dazwischen
SYM["kel"] = (
    '<circle cx="80" cy="58" r="32" fill="#FFFFFF" stroke="{o}" stroke-width="4"/>'
    '<path d="M48 58 A32 32 0 0 1 112 58 A16 16 0 0 1 80 58 A16 16 0 0 0 48 58 Z" fill="#D7263D"/>'
    '<path d="M48 58 A32 32 0 0 0 112 58 A16 16 0 0 0 80 58 A16 16 0 0 1 48 58 Z" fill="#1F4FA3"/>'
    '<circle cx="80" cy="58" r="32" fill="none" stroke="{o}" stroke-width="4"/>'
    f'<polygon points="{star(80, 58, 12, 5)}" fill="{{c}}" stroke="{{o}}" stroke-width="2.5" stroke-linejoin="round"/>'
    '<g stroke="{o}" stroke-width="4" stroke-linecap="round">'
    '<path d="M30 34 L38 40 M130 34 L122 40 M30 82 L38 76 M130 82 L122 76"/></g>'
)

# CEL: goldene Glueckswolke (Xiangyun) ueber einer Perle
SYM["cel"] = (
    '<circle cx="80" cy="56" r="26" fill="{c}" stroke="{o}" stroke-width="4"/>'
    '<circle cx="72" cy="48" r="7" fill="#FFFFFF" opacity="0.6"/>'
    '<path d="M28 76 C24 64 34 56 44 60 C44 48 58 44 64 54 C70 48 80 52 80 60 C86 56 94 60 92 68 C100 64 110 68 108 76 Z" fill="#FFF1C2" stroke="{o}" stroke-width="3.5" stroke-linejoin="round"/>'
    '<path d="M96 60 C96 50 106 44 116 50 C124 46 134 54 130 64 C134 68 132 76 124 76 L100 76" fill="#FFF1C2" stroke="{o}" stroke-width="3.5" stroke-linejoin="round"/>'
    '<path d="M44 68 C48 64 54 64 56 68 M108 64 C112 60 118 62 118 66" stroke="{o}" stroke-width="2.5" fill="none" stroke-linecap="round"/>'
)

# EPL: Krone ueber Lorbeer
def _laurel(side):
    out = []
    for i in range(6):
        cx = 80 + side * (38 - i * 1.5)
        cy = 90 - i * 10
        rot = side * (-40 + i * 10)
        out.append(f'<ellipse cx="{cx:.1f}" cy="{cy}" rx="5" ry="10" transform="rotate({rot} {cx:.1f} {cy})" fill="#7BC47F" stroke="{{o}}" stroke-width="2"/>')
    return "".join(out)
SYM["epl"] = (
    _laurel(-1) + _laurel(1)
    + '<path d="M52 72 L48 38 L64 52 L80 30 L96 52 L112 38 L108 72 Z" fill="{c}" stroke="{o}" stroke-width="4" stroke-linejoin="round"/>'
    '<rect x="50" y="70" width="60" height="10" rx="2" fill="{c}" stroke="{o}" stroke-width="4"/>'
    '<g stroke="{o}" stroke-width="2"><circle cx="64" cy="62" r="4" fill="#D7263D"/><circle cx="80" cy="58" r="5" fill="#2E6BD9"/><circle cx="96" cy="62" r="4" fill="#D7263D"/></g>'
    '<g stroke="{o}" stroke-width="1.5"><circle cx="48" cy="38" r="3.5" fill="{c}"/><circle cx="80" cy="30" r="3.5" fill="{c}"/><circle cx="112" cy="38" r="3.5" fill="{c}"/></g>'
)

# NAPL: Kompassstern ueber Gebirgskette
SYM["napl"] = (
    '<path d="M28 90 L54 56 L68 72 L84 48 L112 90 Z" fill="#3B5B8C" stroke="{o}" stroke-width="3.5" stroke-linejoin="round"/>'
    '<path d="M84 48 L77 58 L84 56 L90 60 Z" fill="#FFFFFF"/><path d="M54 56 L49 63 L55 61 L59 64 Z" fill="#FFFFFF"/>'
    f'<polygon points="{star(80, 40, 22, 6, 4)}" fill="{{c}}" stroke="{{o}}" stroke-width="3" stroke-linejoin="round"/>'
    f'<polygon points="{star(80, 40, 12, 4, 4, 45)}" fill="#FFFFFF" stroke="{{o}}" stroke-width="2" stroke-linejoin="round"/>'
    '<circle cx="80" cy="40" r="3" fill="{o}"/>'
)

# LBR: Raute mit Sonnenbogen und Sternen
SYM["lbr"] = (
    '<path d="M80 22 L132 58 L80 94 L28 58 Z" fill="#FFD23F" stroke="{o}" stroke-width="4" stroke-linejoin="round"/>'
    '<circle cx="80" cy="58" r="20" fill="#1F4FA3" stroke="{o}" stroke-width="3.5"/>'
    '<path d="M61 54 C72 50 90 52 99 60" stroke="#FFFFFF" stroke-width="4" fill="none" stroke-linecap="round"/>'
    '<g fill="#FFFFFF"><circle cx="72" cy="64" r="2"/><circle cx="84" cy="68" r="2"/><circle cx="90" cy="62" r="1.6"/><circle cx="76" cy="71" r="1.6"/></g>'
)

# PPC: aufgehende Sonne ueber Pazifik-Welle
SYM["ppc"] = (
    '<g stroke="{c}" stroke-width="5" stroke-linecap="round">'
    + "".join(f'<line x1="80" y1="24" x2="80" y2="32" transform="rotate({a} 80 70)"/>' for a in (-70, -45, -22, 0, 22, 45, 70))
    + '</g><path d="M50 70 A30 30 0 0 1 110 70 Z" fill="{c}" stroke="{o}" stroke-width="4"/>'
    '<path d="M28 80 C40 64 58 64 66 76 C70 82 66 88 60 86 C56 84 58 78 62 78 C52 72 40 78 34 88 Z" fill="#E8F7FF" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M30 92 C44 84 56 96 70 90 C84 84 96 96 110 90 C118 86 126 88 132 92" stroke="#E8F7FF" stroke-width="6" fill="none" stroke-linecap="round"/>'
)

# Season Opener: Startflagge vor Sonnenaufgang
SYM["opener"] = (
    '<path d="M36 86 A44 44 0 0 1 124 86 Z" fill="#FFB347" stroke="{o}" stroke-width="4"/>'
    '<g stroke="#FFB347" stroke-width="5" stroke-linecap="round">'
    + "".join(f'<line x1="80" y1="28" x2="80" y2="36" transform="rotate({a} 80 86)"/>' for a in (-60, -30, 30, 60))
    + '</g><path d="M66 90 V28" stroke="{o}" stroke-width="6" stroke-linecap="round"/>'
    '<path d="M66 90 V28" stroke="#E9E2CF" stroke-width="3" stroke-linecap="round"/>'
    '<path d="M68 30 H108 L100 42 L108 54 H68 Z" fill="#FFFFFF" stroke="{o}" stroke-width="3.5" stroke-linejoin="round"/>'
    + "".join(f'<rect x="{68 + i * 8}" y="{30 + j * 8}" width="8" height="8" fill="{{o}}"/>'
              for i in range(5) for j in range(3) if (i + j) % 2 == 0 and 68 + i * 8 < 100)
)

# Mid-Year Masters: Pokal mit zwei Henkeln und Stern
SYM["masters"] = (
    '<path d="M50 34 C36 34 34 54 56 60 M110 34 C124 34 126 54 104 60" stroke="{o}" stroke-width="8" fill="none" stroke-linecap="round"/>'
    '<path d="M50 34 C36 34 34 54 56 60 M110 34 C124 34 126 54 104 60" stroke="{c}" stroke-width="4" fill="none" stroke-linecap="round"/>'
    '<path d="M52 26 H108 V40 C108 60 96 70 80 72 C64 70 52 60 52 40 Z" fill="{c}" stroke="{o}" stroke-width="4" stroke-linejoin="round"/>'
    '<path d="M74 72 H86 L88 84 H72 Z" fill="{c}" stroke="{o}" stroke-width="3.5" stroke-linejoin="round"/>'
    '<rect x="62" y="84" width="36" height="10" rx="2" fill="#5A3E2A" stroke="{o}" stroke-width="3.5"/>'
    f'<polygon points="{star(80, 46, 11, 4.5)}" fill="#FFFFFF" stroke="{{o}}" stroke-width="2" stroke-linejoin="round"/>'
    '<path d="M60 32 C60 44 62 52 66 58" stroke="#FFFFFF" stroke-width="3" fill="none" opacity="0.5" stroke-linecap="round"/>'
)

# World Championship: Globus mit Pokalkrone
SYM["world"] = (
    '<circle cx="80" cy="62" r="30" fill="#2E6BD9" stroke="{o}" stroke-width="4"/>'
    '<g fill="#7BC47F" stroke="{o}" stroke-width="2" stroke-linejoin="round">'
    '<path d="M62 48 C68 44 76 46 76 52 C76 58 68 58 66 64 C64 68 58 66 56 60 C54 54 58 50 62 48 Z"/>'
    '<path d="M86 58 C92 54 102 56 104 64 C104 72 96 78 90 76 C86 74 88 68 84 64 C82 62 84 60 86 58 Z"/>'
    '<path d="M74 78 C78 76 82 78 82 82 C80 86 74 86 72 82 Z"/></g>'
    '<g fill="none" stroke="#FFFFFF" stroke-width="1.6" opacity="0.5">'
    '<ellipse cx="80" cy="62" rx="14" ry="30"/><path d="M50 62 H110 M54 48 H106 M54 76 H106"/></g>'
    '<circle cx="80" cy="62" r="30" fill="none" stroke="{o}" stroke-width="4"/>'
    '<path d="M60 34 L63 22 L71 28 L80 18 L89 28 L97 22 L100 34 Z" fill="{c}" stroke="{o}" stroke-width="3.5" stroke-linejoin="round"/>'
    '<path d="M28 60 C28 44 38 34 50 32 M132 60 C132 44 122 34 110 32" stroke="{c}" stroke-width="5" fill="none" stroke-linecap="round"/>'
)

# id, anzeigename, c1 (Grund), c2 (Band), accent, symbol, kuerzel, rahmen, kuerzelgroesse
LOGOS = [
    ("KEL", "Korea Esport League",        "#14213D", "#0B1430", "#FFD23F", "kel",     "KEL",  "rund",     42),
    ("CEL", "Chinese Esport League",      "#B3121A", "#7A0A10", "#F5B700", "cel",     "CEL",  "rund",     42),
    ("EPL", "EMEA Pro League",            "#1B3A8A", "#10245A", "#F5B700", "epl",     "EPL",  "schild",   42),
    ("NAPL", "North American Pro League", "#1C2A44", "#C8102E", "#F2F2F2", "napl",    "NAPL", "schild",   30),
    ("LBR", "Liga Brasileira",            "#1E8A4C", "#12633A", "#FFD23F", "lbr",     "LBR",  "sechseck", 42),
    ("PPC", "Pacific Pro Circuit",        "#0E6E8C", "#0A4B60", "#FFB347", "ppc",     "PPC",  "sechseck", 42),
    ("OPENER", "Season Opener",           "#2B2F8F", "#1B1E5C", "#FFB347", "opener",  "OPENER", "plakette", 26),
    ("MYM", "Mid-Year Masters",           "#3B1E54", "#24123A", "#F5B700", "masters", "MYM",  "plakette", 40),
    ("WORLDS", "World Championship",      "#0D1B2A", "#C9A227", "#F5B700", "world",   "WORLD", "rund",    30),
]

if __name__ == "__main__":
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "svg")
    os.makedirs(out, exist_ok=True)
    for lid, name, c1, c2, acc, sym, abbr, frame, size in LOGOS:
        with open(os.path.join(out, f"{lid}.svg"), "w") as f:
            f.write(logo(lid, c1, c2, acc, SYM[sym], abbr, size, frame))
    print(f"{len(LOGOS)} Logos geschrieben nach {out}")
