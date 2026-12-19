"""LCS-Symbole und Teams."""

S = {}

# C7 Cloud 7: Wolke mit Blitz in Form einer 7
S["wolke7"] = (
    '<path d="M26 66 C16 66 12 56 18 50 C16 40 26 34 34 38 C38 26 54 22 62 32 C70 24 86 28 86 40 C96 38 104 46 100 56 C104 62 100 68 92 66 Z" fill="#FFFFFF" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M30 56 C42 60 78 60 90 56" stroke="#C9D6E8" stroke-width="4" fill="none" stroke-linecap="round"/>'
    '<path d="M46 62 H78 L62 100 H52 L64 72 H46 Z" fill="{c}" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
)

# GGG Golden Gate: Art-deco-Brueckenturm mit Nebel und Sonne
S["goldengate"] = (
    '<circle cx="60" cy="40" r="24" fill="#FFB347" opacity="0.9"/>'
    '<path d="M20 64 C32 72 42 76 48 76 M100 64 C88 72 78 76 72 76" stroke="{c}" stroke-width="3" fill="none"/>'
    '<g fill="{c}" stroke="{o}" stroke-width="2.5" stroke-linejoin="round">'
    '<path d="M44 26 H52 V100 H44 Z"/><path d="M68 26 H76 V100 H68 Z"/>'
    '<path d="M46 20 H50 V26 H46 Z M70 20 H74 V26 H70 Z"/>'
    '<path d="M44 38 H76 V44 H44 Z"/><path d="M44 58 H76 V64 H44 Z"/><path d="M44 80 H76 V86 H44 Z"/></g>'
    '<path d="M18 84 H102" stroke="{o}" stroke-width="5"/><path d="M18 84 H102" stroke="{c}" stroke-width="3"/>'
    '<path d="M14 96 C30 90 44 100 60 96 C76 92 90 100 106 94" stroke="#FFFFFF" stroke-width="5" fill="none" stroke-linecap="round" opacity="0.85"/>'
)

# MPL Maple Syndicate: Ahornblatt mit Hut
S["ahorn"] = (
    '<path d="M60 22 L66 38 L76 32 L74 50 L90 42 L86 54 L98 58 L84 68 L88 76 L68 74 L64 90 H56 L52 74 L32 76 L36 68 L22 58 L34 54 L30 42 L46 50 L44 32 L54 38 Z" fill="{c}" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M60 90 V104" stroke="{o}" stroke-width="6" stroke-linecap="round"/><path d="M60 90 V104" stroke="{c}" stroke-width="3" stroke-linecap="round"/>'
    '<path d="M60 42 V86 M60 66 L44 56 M60 66 L76 56 M60 76 L46 72 M60 76 L74 72" stroke="{o}" stroke-width="2" fill="none" opacity="0.4" stroke-linecap="round"/>'
    '<path d="M42 40 C40 26 46 16 56 18 C58 20 62 20 64 18 C74 16 80 26 78 40 Z" fill="#1A1A1A" stroke="{o}" stroke-width="2.5"/><path d="M60 20 C58 26 58 30 60 34" stroke="#3A3F4A" stroke-width="2" fill="none"/>'
    '<path d="M28 40 H92" stroke="{o}" stroke-width="9" stroke-linecap="round"/><path d="M30 40 H90" stroke="#1A1A1A" stroke-width="5" stroke-linecap="round"/>'
    '<path d="M41.5 34 H78.5" stroke="#B3121A" stroke-width="5"/>'
)

# R66 Route 66: Highway-Schild
S["route66"] = (
    '<path d="M30 30 C38 32 44 28 46 24 H74 C76 28 82 32 90 30 C92 46 90 54 86 60 C92 70 90 84 76 92 C70 96 64 98 60 102 C56 98 50 96 44 92 C30 84 28 70 34 60 C30 54 28 46 30 30 Z" fill="#FFFFFF" stroke="{o}" stroke-width="3.5" stroke-linejoin="round"/>'
    '<path d="M34 34 C40 35 46 32 48 29 H72 C74 32 80 35 86 34 C87 44 86 50 83 56 H37 C34 50 33 44 34 34 Z" fill="none" stroke="{o}" stroke-width="2"/>'
    '<text x="60" y="48" text-anchor="middle" font-family="Arial, Helvetica, sans-serif" font-weight="700" font-size="10" fill="{o}">ROUTE</text>'
    '<text x="60" y="88" text-anchor="middle" font-family="Arial Black, Arial, Helvetica, sans-serif" font-weight="900" font-size="30" fill="{o}">66</text>'
    '<path d="M36 58 H84" stroke="{o}" stroke-width="2.5"/>'
)

# BAB Big Apple Brawlers: Apfel mit Boxhandschuh
S["apfelboxer"] = (
    '<path d="M60 34 C58 26 60 20 66 16" stroke="#5A3B1E" stroke-width="5" fill="none" stroke-linecap="round"/>'
    '<path d="M64 26 C70 18 80 18 84 22 C78 28 72 30 64 26 Z" fill="#4CAF50" stroke="{o}" stroke-width="2.5" stroke-linejoin="round"/>'
    '<path d="M60 34 C46 26 26 32 26 54 C26 76 42 96 54 96 C58 96 58 94 60 94 C62 94 62 96 66 96 C78 96 94 76 94 54 C94 32 74 26 60 34 Z" fill="{c}" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M38 46 C36 52 36 58 38 62" stroke="#FFFFFF" stroke-width="4" fill="none" stroke-linecap="round" opacity="0.6"/>'
    '<path d="M62 66 C62 54 74 50 84 52 C96 54 102 62 100 72 C98 82 88 86 78 84 L76 88 H64 L64 80 C62 76 62 70 62 66 Z" fill="#E8333A" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M64 80 H78" stroke="{o}" stroke-width="2.5"/>'
    '<path d="M76 66 C80 62 88 62 90 68" stroke="{o}" stroke-width="2.5" fill="none" stroke-linecap="round"/>'
    '<rect x="62" y="86" width="16" height="8" rx="2" fill="#F3EBDD" stroke="{o}" stroke-width="2.5"/>'
    '<path d="M100 60 L108 56 M102 70 L110 70 M100 80 L108 84" stroke="{o}" stroke-width="3" stroke-linecap="round"/>'
)

# BYK Bayou Kings: Alligator mit Krone
S["alligator"] = (
    '<path d="M44 26 L48 12 L55 22 L60 8 L65 22 L72 12 L76 26 Z" fill="#FFD23F" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<g fill="#FFFFFF" stroke="{o}" stroke-width="1.8" stroke-linejoin="round">'
    + "".join(f'<path d="M{48 - (y-60)*0.05:.1f} {y} L{43 - (y-60)*0.05:.1f} {y+3} L{48 - (y-60)*0.05:.1f} {y+6} Z"/>' for y in (62, 72, 82, 92))
    + "".join(f'<path d="M{72 + (y-60)*0.05:.1f} {y} L{77 + (y-60)*0.05:.1f} {y+3} L{72 + (y-60)*0.05:.1f} {y+6} Z"/>' for y in (62, 72, 82, 92))
    + '</g>'
    '<path d="M36 42 C36 32 46 28 60 28 C74 28 84 32 84 42 C84 50 78 54 74 58 L72 98 C72 104 66 108 60 108 C54 108 48 104 48 98 L46 58 C42 54 36 50 36 42 Z" fill="{c}" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<circle cx="46" cy="38" r="8" fill="{c}" stroke="{o}" stroke-width="2.5"/><circle cx="74" cy="38" r="8" fill="{c}" stroke="{o}" stroke-width="2.5"/>'
    '<ellipse cx="46" cy="38" rx="4.5" ry="4" fill="#FFD23F"/><ellipse cx="74" cy="38" rx="4.5" ry="4" fill="#FFD23F"/>'
    '<rect x="45" y="34.5" width="2" height="7" fill="{o}"/><rect x="73" y="34.5" width="2" height="7" fill="{o}"/>'
    '<g fill="#2C6E30"><ellipse cx="56" cy="56" rx="4" ry="3"/><ellipse cx="64" cy="56" rx="4" ry="3"/><ellipse cx="60" cy="66" rx="4" ry="3"/><ellipse cx="56" cy="76" rx="3.5" ry="3"/><ellipse cx="64" cy="76" rx="3.5" ry="3"/></g>'
    '<ellipse cx="56" cy="100" rx="2" ry="2.6" fill="{o}"/><ellipse cx="64" cy="100" rx="2" ry="2.6" fill="{o}"/>'
)

# PPN Pacific Pine: Tanne an der Kueste
S["kuestentanne"] = (
    '<circle cx="84" cy="34" r="9" fill="#FFE27A" stroke="{o}" stroke-width="2.5"/>'
    '<path d="M60 16 L80 44 H70 L86 64 H74 L92 86 H28 L46 64 H34 L50 44 H40 Z" fill="{c}" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<rect x="55" y="86" width="10" height="12" fill="#6B3A1F" stroke="{o}" stroke-width="2.5"/>'
    '<path d="M10 100 C22 94 32 106 44 100 C56 94 66 106 78 100 C90 94 100 106 110 100" stroke="#7FD6F0" stroke-width="5" fill="none" stroke-linecap="round"/>'
    '<path d="M54 52 L60 44 L66 52 M50 72 L60 62 L70 72" stroke="#FFFFFF" stroke-width="2" fill="none" opacity="0.35"/>'
)

# COLA Cosmo Cola: Cola-Flasche mit Planetenring
S["kosmocola"] = (
    '<g fill="#FFFFFF"><circle cx="24" cy="30" r="2"/><circle cx="96" cy="24" r="2.4"/><circle cx="92" cy="90" r="1.8"/><circle cx="26" cy="86" r="1.6"/></g>'
    '<path d="M18 70 C10 60 40 46 60 44 C80 42 108 44 102 56" stroke="{c}" stroke-width="6" fill="none" stroke-linecap="round"/>'
    '<path d="M54 14 H66 V24 C66 32 72 36 72 46 C72 54 68 58 68 64 C68 70 74 74 74 84 V96 C74 102 68 104 60 104 C52 104 46 102 46 96 V84 C46 74 52 70 52 64 C52 58 48 54 48 46 C48 36 54 32 54 24 Z" fill="#5A2A1A" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<rect x="52" y="10" width="16" height="7" rx="2" fill="{c}" stroke="{o}" stroke-width="2.5"/>'
    '<rect x="46" y="70" width="28" height="14" fill="#E8333A" stroke="{o}" stroke-width="2.5"/>'
    '<path d="M50 77 C56 72 64 82 70 77" stroke="#FFFFFF" stroke-width="2.5" fill="none"/>'
    '<path d="M102 56 C110 68 80 78 60 80 C40 82 14 80 18 70" stroke="{c}" stroke-width="6" fill="none" stroke-linecap="round"/>'
    '<path d="M54 30 C52 36 52 42 54 48" stroke="#FFFFFF" stroke-width="2.5" fill="none" opacity="0.5" stroke-linecap="round"/>'
)

TEAMS = [
    ("C7",   "Cloud 7",            "rund",     "voll",      "wolke7",       "#3A7BD5", "#3A7BD5", "#FFD23F"),
    ("GGG",  "Golden Gate Gaming", "schild",   "fuss",      "goldengate",   "#2B3A55", "#C04A2B", "#D2492A", 0.86),
    ("MPL",  "Maple Syndicate",    "plakette", "streifen",  "ahorn",        "#F3EBDD", "#1A1A1A", "#D7263D"),
    ("R66",  "Route 66 Esports",   "rund",     "kreis",     "route66",      "#2F5D8A", "#1C3A58", "#111111", 0.9),
    ("BAB",  "Big Apple Brawlers", "sechseck", "gespalten", "apfelboxer",   "#F28C28", "#E0761A", "#C8102E", 0.88),
    ("BYK",  "Bayou Kings",        "schild",   "voll",      "alligator",    "#3B1E54", "#3B1E54", "#3E8E41", 0.86),
    ("PPN",  "Pacific Pine",       "raute",    "fuss",      "kuestentanne", "#BFE6F5", "#1E5A7A", "#1F6B3A", 0.84),
    ("COLA", "Cosmo Cola Group",   "rund",     "voll",      "kosmocola",    "#14123A", "#14123A", "#FF3D7F", 0.9),
]
