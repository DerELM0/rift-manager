"""PPC-Symbole und Teams (Pacific Pro Circuit)."""

S = {}

# PSS Pixel Shogun: Kabuto-Helm, pixelig
def _px(cells, size, x0, y0, color):
    return "".join(f'<rect x="{x0 + cx * size}" y="{y0 + cy * size}" width="{size}" height="{size}" fill="{color}"/>' for cx, cy in cells)

S["kabuto"] = (
    '<path d="M26 18 C32 40 46 48 60 48 C74 48 88 40 94 18 C84 32 72 38 60 38 C48 38 36 32 26 18 Z" fill="#FFD23F" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M36 62 C36 46 46 38 60 38 C74 38 84 46 84 62 Z" fill="#2E3440" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M24 62 H96 L88 74 H32 Z" fill="{c}" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M32 74 L26 90 H44 L46 74 M88 74 L94 90 H76 L74 74" fill="{c}" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<rect x="46" y="74" width="28" height="22" fill="#1A1A1A" stroke="{o}" stroke-width="3"/>'
    + _px(((0, 0), (1, 0), (3, 0), (4, 0)), 4, 50, 80, "#FF3D3D")
    + '<path d="M50 90 H70" stroke="#C9CED6" stroke-width="3"/>'
    + _px(((0, 0), (1, 1), (2, 0)), 4, 54, 44, "#FFD23F")
    + _px(((0, 0), (0, 1), (1, 1)), 3, 40, 66, "#FFFFFF") + _px(((0, 0), (0, 1), (1, 1)), 3, 76, 66, "#FFFFFF")
)

# NKG Nekomata: Katze mit zwei Schwaenzen
S["nekomata"] = (
    '<path d="M70 88 C88 86 96 70 92 54 C90 46 96 40 102 42" stroke="{o}" stroke-width="10" fill="none" stroke-linecap="round"/>'
    '<path d="M70 88 C88 86 96 70 92 54 C90 46 96 40 102 42" stroke="{c}" stroke-width="5.5" fill="none" stroke-linecap="round"/>'
    '<path d="M68 94 C90 98 104 86 108 70 C110 62 114 60 116 62" stroke="{o}" stroke-width="10" fill="none" stroke-linecap="round"/>'
    '<path d="M68 94 C90 98 104 86 108 70 C110 62 114 60 116 62" stroke="{c}" stroke-width="5.5" fill="none" stroke-linecap="round"/>'
    '<path d="M36 100 C30 84 34 66 46 62 C58 58 70 64 74 78 C78 90 76 100 70 102 Z" fill="{c}" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M30 30 L40 46 L28 48 Z M70 30 L60 46 L72 48 Z" fill="{c}" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<ellipse cx="50" cy="52" rx="23" ry="19" fill="{c}" stroke="{o}" stroke-width="3"/>'
    '<path d="M38 50 C40 46 44 46 46 50 C44 54 40 54 38 50 Z M54 50 C56 46 60 46 62 50 C60 54 56 54 54 50 Z" fill="#B8E986" stroke="{o}" stroke-width="1.8"/>'
    '<path d="M41 47 V53 M58 47 V53" stroke="{o}" stroke-width="2"/>'
    '<path d="M48 58 L50 60 L52 58" stroke="{o}" stroke-width="2.2" fill="none" stroke-linecap="round"/>'
    '<path d="M28 56 L40 57 M28 61 L40 60 M72 56 L60 57 M72 61 L60 60" stroke="{o}" stroke-width="1.6" opacity="0.6"/>'
    '<g fill="#8A6CFF" opacity="0.85"><circle cx="104" cy="40" r="4"/><circle cx="116" cy="58" r="3.5"/></g>'
)

# ONI Oni Arcade: Oni-Maske mit Arcade-Knoepfen
S["oni"] = (
    '<path d="M36 40 C34 28 28 20 20 18 C26 28 28 36 30 44 Z M84 40 C86 28 92 20 100 18 C94 28 92 36 90 44 Z" fill="#F3EBDD" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M30 52 C30 36 44 28 60 28 C76 28 90 36 90 52 V68 C90 86 76 98 60 98 C44 98 30 86 30 68 Z" fill="{c}" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M38 48 L54 54 L40 58 Z M82 48 L66 54 L80 58 Z" fill="#FFD23F" stroke="{o}" stroke-width="2.5" stroke-linejoin="round"/>'
    '<path d="M36 44 L54 50 M84 44 L66 50" stroke="{o}" stroke-width="4" stroke-linecap="round"/>'
    '<path d="M54 62 C56 66 64 66 66 62" stroke="{o}" stroke-width="2.5" fill="none" stroke-linecap="round"/>'
    '<path d="M38 74 C46 70 74 70 82 74 C80 88 70 92 60 92 C50 92 40 88 38 74 Z" fill="#1A1A1A" stroke="{o}" stroke-width="2.5" stroke-linejoin="round"/>'
    '<path d="M44 74 L48 82 L52 74 M68 74 L72 82 L76 74" fill="#FFFFFF" stroke="{o}" stroke-width="1.5" stroke-linejoin="round"/>'
    '<g stroke="{o}" stroke-width="2"><circle cx="50" cy="104" r="5" fill="#FFD23F"/><circle cx="62" cy="104" r="5" fill="#2EC4B6"/><circle cx="74" cy="104" r="5" fill="#FF3D7F"/></g>'
)

# NMK Night Market: Laternen-Kette ueber Essensstand
S["nachtmarkt"] = (
    '<path d="M10 26 C40 40 80 40 110 26" stroke="#E9E2CF" stroke-width="2" fill="none"/>'
    + "".join(f'<path d="M{x} {y} V{y + 4}" stroke="#E9E2CF" stroke-width="2"/>'
              f'<ellipse cx="{x}" cy="{y + 12}" rx="8" ry="9" fill="{col}" stroke="{{o}}" stroke-width="2.5"/>'
              f'<path d="M{x - 8} {y + 12} H{x + 8}" stroke="{{o}}" stroke-width="1.5" opacity="0.5"/>'
              f'<rect x="{x - 4}" y="{y + 3}" width="8" height="3" fill="{{o}}"/><rect x="{x - 4}" y="{y + 20}" width="8" height="3" fill="{{o}}"/>'
              for x, y, col in ((30, 31, "#FF3D3D"), (60, 35, "#FFB020"), (90, 31, "#FF3D3D")))
    + '<path d="M24 64 H96 L88 74 H32 Z" fill="{c}" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M24 64 L32 74 L40 64 L48 74 L56 64 L64 74 L72 64 L80 74 L88 64 L96 74" fill="none" stroke="#FFFFFF" stroke-width="2" opacity="0.7"/>'
    '<rect x="30" y="74" width="60" height="26" fill="#3B2A1E" stroke="{o}" stroke-width="3"/>'
    '<path d="M42 84 C40 80 46 78 44 74 M60 84 C58 80 64 78 62 74 M78 84 C76 80 82 78 80 74" stroke="#F3EBDD" stroke-width="2.5" fill="none" stroke-linecap="round" opacity="0.8"/>'
    '<rect x="36" y="86" width="48" height="8" rx="2" fill="#5A3E2A" stroke="{o}" stroke-width="2"/>'
)

# YSE Yushan: Formosa-Schwarzbaer mit Mond-V
S["baer"] = (
    '<circle cx="36" cy="34" r="11" fill="#1B1B1F" stroke="{o}" stroke-width="3"/><circle cx="84" cy="34" r="11" fill="#1B1B1F" stroke="{o}" stroke-width="3"/>'
    '<circle cx="36" cy="35" r="5" fill="#3A3A42"/><circle cx="84" cy="35" r="5" fill="#3A3A42"/>'
    '<path d="M60 28 C80 28 92 42 92 58 C92 76 78 88 60 88 C42 88 28 76 28 58 C28 42 40 28 60 28 Z" fill="#1B1B1F" stroke="{o}" stroke-width="3"/>'
    '<ellipse cx="60" cy="66" rx="15" ry="12" fill="#B98552" stroke="{o}" stroke-width="2.5"/>'
    '<ellipse cx="60" cy="60" rx="6" ry="4" fill="{o}"/>'
    '<path d="M60 64 V68 M60 68 C57 72 53 71 52 68 M60 68 C63 72 67 71 68 68" stroke="{o}" stroke-width="2.2" fill="none" stroke-linecap="round"/>'
    '<circle cx="48" cy="50" r="3" fill="#FFFFFF"/><circle cx="72" cy="50" r="3" fill="#FFFFFF"/>'
    '<path d="M30 90 C40 98 50 100 60 106 C70 100 80 98 90 90 C82 92 72 92 60 98 C48 92 38 92 30 90 Z" fill="{c}" stroke="{o}" stroke-width="2.5" stroke-linejoin="round"/>'
)

# PHO Pho Real: Pho-Schale mit Staebchen
S["pho"] = (
    '<path d="M48 54 L86 14 M58 56 L96 20" stroke="{o}" stroke-width="7" stroke-linecap="round"/>'
    '<path d="M48 54 L86 14 M58 56 L96 20" stroke="#D9A55A" stroke-width="4" stroke-linecap="round"/>'
    '<path d="M18 58 H102 C102 82 84 98 60 98 C36 98 18 82 18 58 Z" fill="{c}" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M26 70 H94" stroke="#FFFFFF" stroke-width="3" opacity="0.6"/>'
    '<path d="M30 76 C40 72 44 80 52 76 C60 72 64 80 72 76 C80 72 84 80 92 76" stroke="#FFFFFF" stroke-width="2.5" fill="none" opacity="0.6"/>'
    '<ellipse cx="60" cy="58" rx="42" ry="9" fill="#E9B872" stroke="{o}" stroke-width="3"/>'
    '<path d="M34 58 C40 52 48 62 54 56 C60 50 66 62 72 56 C78 50 84 60 88 56" stroke="#F7F0E1" stroke-width="3" fill="none" stroke-linecap="round"/>'
    '<g fill="#3E8E41" stroke="{o}" stroke-width="1.5"><ellipse cx="40" cy="56" rx="5" ry="3" transform="rotate(-20 40 56)"/><ellipse cx="78" cy="58" rx="5" ry="3" transform="rotate(20 78 58)"/></g>'
    '<g fill="#F3EBDD" stroke="#E11D2A" stroke-width="1.5"><circle cx="58" cy="60" r="3"/><circle cx="66" cy="57" r="3"/></g>'
    '<path d="M44 44 C40 38 48 34 44 28 M62 40 C58 34 66 30 62 24" stroke="#F3EBDD" stroke-width="3" fill="none" stroke-linecap="round"/>'
    '<rect x="46" y="98" width="28" height="5" rx="2" fill="{c}" stroke="{o}" stroke-width="2.5"/>'
)

# HLB Ha Long: Karstinseln mit Dschunke
S["halong"] = (
    '<circle cx="78" cy="30" r="9" fill="#FFB347" stroke="{o}" stroke-width="2.5"/>'
    '<path d="M14 84 C14 60 20 38 30 34 C40 32 44 54 42 84 Z" fill="#3E6B48" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M80 84 C80 66 86 50 94 48 C102 48 106 66 104 84 Z" fill="#2F5A3A" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M60 24 V70" stroke="#6B3A1F" stroke-width="3"/>'
    '<path d="M60 26 C70 32 74 42 74 52 C74 60 70 66 62 68 L60 68 Z" fill="{c}" stroke="{o}" stroke-width="2.5" stroke-linejoin="round"/>'
    '<path d="M61 36 H72 M61 46 H74 M61 56 H73" stroke="{o}" stroke-width="1.8" opacity="0.5"/>'
    '<path d="M58 34 C52 40 48 50 48 60 H58 Z" fill="{c}" stroke="{o}" stroke-width="2.5" stroke-linejoin="round"/>'
    '<path d="M40 70 H80 L76 80 H46 Z" fill="#6B3A1F" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M10 90 C22 84 32 96 44 90 C56 84 66 96 78 90 C90 84 100 96 110 90" stroke="#7FD6F0" stroke-width="5" fill="none" stroke-linecap="round"/>'
    '<path d="M16 100 C28 94 38 106 50 100 C62 94 72 106 84 100 C94 95 100 102 106 100" stroke="#7FD6F0" stroke-width="4" fill="none" stroke-linecap="round" opacity="0.6"/>'
)

# TUK Tuk Tuk Turbo: Tuk-Tuk frontal mit Tempo
S["tuktuk"] = (
    '<g stroke="{o}" stroke-width="5" stroke-linecap="round"><line x1="10" y1="62" x2="22" y2="62"/><line x1="6" y1="74" x2="22" y2="74"/><line x1="98" y1="62" x2="110" y2="62"/><line x1="98" y1="74" x2="114" y2="74"/></g>'
    '<g stroke="#FFFFFF" stroke-width="2.5" stroke-linecap="round"><line x1="11" y1="62" x2="21" y2="62"/><line x1="7" y1="74" x2="21" y2="74"/><line x1="99" y1="62" x2="109" y2="62"/><line x1="99" y1="74" x2="113" y2="74"/></g>'
    '<path d="M28 40 C28 30 40 24 60 24 C80 24 92 30 92 40 Z" fill="#1E3A5F" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M30 40 H90 V86 H30 Z" fill="{c}" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M36 44 H84 L80 62 H40 Z" fill="#BFE6F5" stroke="{o}" stroke-width="2.5" stroke-linejoin="round"/>'
    '<path d="M42 48 L50 48 L44 58" stroke="#FFFFFF" stroke-width="2.5" fill="none" opacity="0.7"/>'
    '<circle cx="42" cy="74" r="6" fill="#FFF2A8" stroke="{o}" stroke-width="2.5"/><circle cx="78" cy="74" r="6" fill="#FFF2A8" stroke="{o}" stroke-width="2.5"/>'
    '<rect x="50" y="70" width="20" height="8" rx="2" fill="#FFFFFF" stroke="{o}" stroke-width="2"/>'
    '<path d="M54 74 H66" stroke="{o}" stroke-width="2"/>'
    '<rect x="34" y="86" width="14" height="14" rx="4" fill="#1A1A1A" stroke="{o}" stroke-width="2.5"/><rect x="72" y="86" width="14" height="14" rx="4" fill="#1A1A1A" stroke="{o}" stroke-width="2.5"/>'
    '<path d="M54 24 V16 H66 V24" fill="#FFB020" stroke="{o}" stroke-width="2.5"/>'
)

TEAMS = [
    ("PSS", "Pixel Shogun Studios", "schild",   "fuss",      "kabuto",      "#1A1A2E", "#B3121A", "#C8102E", 0.92),
    ("NKG", "Nekomata Games",       "rund",     "voll",      "nekomata",    "#2B1E4A", "#2B1E4A", "#F3EBDD", 0.78),
    ("ONI", "Oni Arcade",           "sechseck", "gespalten", "oni",         "#141824", "#26203A", "#D7263D", 0.86),
    ("NMK", "Night Market Gaming",  "plakette", "voll",      "nachtmarkt",  "#0F1A3A", "#0F1A3A", "#2EC4B6", 0.88),
    ("YSE", "Yushan Esports",       "schild",   "voll",      "baer",        "#2E7D5B", "#2E7D5B", "#F3EBDD", 0.92),
    ("PHO", "Pho Real Gaming",      "rund",     "streifen",  "pho",         "#C8102E", "#A30D25", "#F3EBDD", 0.9),
    ("HLB", "Ha Long Esports",      "rund",     "voll",      "halong",      "#8FD0E8", "#8FD0E8", "#C8102E", 0.86),
    ("TUK", "Tuk Tuk Turbo",        "plakette", "schraeg",   "tuktuk",      "#7A3FB0", "#FFB020", "#2EC4B6", 0.92),
]
