"""EPL-Symbole und Teams (EMEA Pro League)."""

S = {}

# NRD Nordlicht: Polarlicht ueber Tannen und Bergen
S["nordlicht"] = (
    '<path d="M18 46 C34 30 52 44 66 34 C80 24 92 32 104 26" stroke="#34E5A0" stroke-width="10" fill="none" stroke-linecap="round" opacity="0.9"/>'
    '<path d="M16 62 C32 48 50 60 64 50 C78 40 92 48 106 42" stroke="#7C4DFF" stroke-width="8" fill="none" stroke-linecap="round" opacity="0.85"/>'
    '<path d="M22 32 C34 22 46 30 56 24" stroke="{c}" stroke-width="5" fill="none" stroke-linecap="round" opacity="0.8"/>'
    '<g fill="#FFFFFF"><circle cx="86" cy="20" r="2"/><circle cx="30" cy="22" r="1.6"/><circle cx="74" cy="44" r="1.4"/></g>'
    '<path d="M14 98 L44 64 L60 80 L74 66 L106 98 Z" fill="#1E2A44" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M44 64 L38 71 L44 70 L50 74 Z" fill="#FFFFFF"/>'
    '<g fill="#0F3B2E" stroke="{o}" stroke-width="2.5" stroke-linejoin="round">'
    '<path d="M30 100 L38 76 L46 100 Z"/><path d="M34 88 L38 72 L42 88 Z"/>'
    '<path d="M78 100 L88 70 L98 100 Z"/><path d="M83 86 L88 66 L93 86 Z"/></g>'
)

# LUM Lumiere Collective: Filmprojektor mit Lichtkegel
S["projektor"] = (
    '<path d="M70 58 L104 42 V84 Z" fill="{c}" opacity="0.35"/>'
    '<path d="M70 58 L104 52 V74 Z" fill="{c}" opacity="0.5"/>'
    '<circle cx="34" cy="38" r="14" fill="#2E3440" stroke="{o}" stroke-width="3"/>'
    '<circle cx="62" cy="38" r="14" fill="#2E3440" stroke="{o}" stroke-width="3"/>'
    + "".join(f'<circle cx="{cx+5*dx}" cy="{38+5*dy}" r="2.6" fill="#E9E2CF"/>'
              for cx in (34, 62) for dx, dy in ((0, -1), (1, 0), (0, 1), (-1, 0)))
    + '<circle cx="34" cy="38" r="2.5" fill="{o}"/><circle cx="62" cy="38" r="2.5" fill="{o}"/>'
    '<rect x="22" y="52" width="48" height="28" rx="5" fill="#3B4252" stroke="{o}" stroke-width="3"/>'
    '<rect x="68" y="58" width="10" height="16" rx="2" fill="{c}" stroke="{o}" stroke-width="3"/>'
    '<path d="M34 80 L28 98 M58 80 L64 98 M46 80 V98" stroke="{o}" stroke-width="4" stroke-linecap="round"/>'
    '<circle cx="34" cy="66" r="4" fill="{c}"/>'
)

# TOR Toro Rojo: Stierkopf frontal
S["stier"] = (
    '<path d="M38 44 C26 42 16 34 14 20 C24 30 34 32 44 34 Z" fill="#F3EBDD" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M82 44 C94 42 104 34 106 20 C96 30 86 32 76 34 Z" fill="#F3EBDD" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M36 40 L24 46 L34 52 Z M84 40 L96 46 L86 52 Z" fill="{c}" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M36 38 C40 30 50 28 60 28 C70 28 80 30 84 38 C86 54 80 66 76 78 C72 90 66 96 60 96 C54 96 48 90 44 78 C40 66 34 54 36 38 Z" fill="{c}" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M52 30 L60 40 L68 30" fill="none" stroke="{o}" stroke-width="2.5" opacity="0.5"/>'
    '<path d="M44 54 L54 58 M76 54 L66 58" stroke="{o}" stroke-width="4" stroke-linecap="round"/>'
    '<path d="M46 76 C46 70 52 68 60 68 C68 68 74 70 74 76 C74 86 68 92 60 92 C52 92 46 86 46 76 Z" fill="#E8A0A0" stroke="{o}" stroke-width="2.5"/>'
    '<ellipse cx="53" cy="80" rx="2.6" ry="3.5" fill="{o}"/><ellipse cx="67" cy="80" rx="2.6" ry="3.5" fill="{o}"/>'
    '<path d="M60 90 A7 7 0 1 1 60.1 90" fill="none" stroke="#FFD23F" stroke-width="3"/>'
)

# HUS Husaria: Husarenfluegel mit Helm
def _feathers(x0, side):
    out = []
    for i in range(7):
        y = 24 + i * 9
        x = x0 + side * (i * 1.2)
        out.append(f'<path d="M{x} {y} C{x + side * 10} {y - 4} {x + side * 16} {y + 2} {x + side * 14} {y + 8} C{x + side * 8} {y + 9} {x + side * 4} {y + 8} {x} {y + 9} Z" fill="#F3EBDD" stroke="{{o}}" stroke-width="2"/>')
    return "".join(out)
S["husar"] = (
    '<path d="M26 20 C22 50 24 80 34 100" stroke="#6B3A1F" stroke-width="5" fill="none" stroke-linecap="round"/>'
    '<path d="M94 20 C98 50 96 80 86 100" stroke="#6B3A1F" stroke-width="5" fill="none" stroke-linecap="round"/>'
    + _feathers(26, -1) + _feathers(94, 1)
    + '<path d="M40 64 C40 46 48 36 60 36 C72 36 80 46 80 64 Z" fill="#B8BEC8" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M60 26 V36" stroke="{o}" stroke-width="5" stroke-linecap="round"/>'
    '<circle cx="60" cy="24" r="4" fill="{c}" stroke="{o}" stroke-width="2"/>'
    '<path d="M36 64 H84 L80 72 H40 Z" fill="#8F96A3" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M57 64 V86 H63 V64" fill="#B8BEC8" stroke="{o}" stroke-width="2.5"/>'
    '<path d="M40 72 C40 84 46 90 52 92 V72 Z M80 72 C80 84 74 90 68 92 V72 Z" fill="#8F96A3" stroke="{o}" stroke-width="2.5" stroke-linejoin="round"/>'
    '<path d="M46 46 H74" stroke="{c}" stroke-width="4"/>'
)

# BOS Bosphorus Bulls: stuermender Stier im Profil ueber Wasser
S["stierlauf"] = (
    '<g stroke="#E9E2CF" stroke-width="2.5" fill="none" stroke-linecap="round">'
    '<path d="M28 78 V104 M92 78 V104"/>'
    '<path d="M28 80 C44 98 76 98 92 80"/><path d="M10 92 C16 88 22 84 28 80 M92 80 C98 84 104 88 110 92"/>'
    '<path d="M38 89 V98 M48 93 V98 M60 94 V98 M72 93 V98 M82 89 V98"/></g>'
    '<path d="M8 98 H112" stroke="#E9E2CF" stroke-width="4" stroke-linecap="round"/>'
    '<path d="M40 40 C30 38 22 30 20 16 C28 24 36 26 46 30 Z" fill="#F3EBDD" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M80 40 C90 38 98 30 100 16 C92 24 84 26 74 30 Z" fill="#F3EBDD" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M38 44 L28 42 L36 52 Z M82 44 L92 42 L84 52 Z" fill="{c}" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M40 30 H80 L86 46 L74 78 L60 86 L46 78 L34 46 Z" fill="{c}" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M60 30 V58 M40 30 L60 58 L80 30 M34 46 L60 58 L86 46" stroke="#FFFFFF" stroke-width="1.5" opacity="0.18" fill="none"/>'
    '<path d="M44 50 L54 54 M76 50 L66 54" stroke="#4FE0E0" stroke-width="4" stroke-linecap="round"/>'
    '<path d="M50 72 L60 66 L70 72 L60 80 Z" fill="#1A1F27" stroke="{o}" stroke-width="2"/>'
    '<circle cx="55" cy="73" r="2" fill="#4FE0E0"/><circle cx="65" cy="73" r="2" fill="#4FE0E0"/>'
)

# OWL Olympus Owls: Eule mit Lorbeer
S["eule"] = (
    '<g fill="#5BA35B" stroke="{o}" stroke-width="2" stroke-linejoin="round">'
    + "".join(f'<ellipse cx="{30 - i * 1.5}" cy="{92 - i * 11}" rx="4" ry="8" transform="rotate({-30 + i * 8} {30 - i * 1.5} {92 - i * 11})"/>' for i in range(5))
    + "".join(f'<ellipse cx="{90 + i * 1.5}" cy="{92 - i * 11}" rx="4" ry="8" transform="rotate({30 - i * 8} {90 + i * 1.5} {92 - i * 11})"/>' for i in range(5))
    + '</g>'
    '<path d="M40 34 L46 46 M80 34 L74 46" stroke="{o}" stroke-width="3"/>'
    '<path d="M38 32 L50 40 C54 36 66 36 70 40 L82 32 C84 48 86 62 82 76 C78 90 70 98 60 98 C50 98 42 90 38 76 C34 62 36 48 38 32 Z" fill="{c}" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<circle cx="50" cy="56" r="10" fill="#F3EBDD" stroke="{o}" stroke-width="2.5"/><circle cx="70" cy="56" r="10" fill="#F3EBDD" stroke="{o}" stroke-width="2.5"/>'
    '<circle cx="50" cy="56" r="5" fill="#FFB020"/><circle cx="70" cy="56" r="5" fill="#FFB020"/>'
    '<circle cx="50" cy="56" r="2.4" fill="{o}"/><circle cx="70" cy="56" r="2.4" fill="{o}"/>'
    '<path d="M56 64 L60 72 L64 64 Z" fill="#FFB020" stroke="{o}" stroke-width="2" stroke-linejoin="round"/>'
    '<path d="M48 80 L52 84 L56 80 M58 84 L62 88 L66 84 M64 78 L68 82 L72 78" stroke="{o}" stroke-width="2.2" fill="none" opacity="0.6"/>'
)

# ALB Albion Foxes: Fuchskopf
S["fuchs"] = (
    '<path d="M30 22 L50 44 L34 52 Z M90 22 L70 44 L86 52 Z" fill="{c}" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M34 30 L44 44 L37 47 Z M86 30 L76 44 L83 47 Z" fill="#2A1A12"/>'
    '<path d="M60 40 C76 40 90 46 96 54 C90 66 78 80 60 96 C42 80 30 66 24 54 C30 46 44 40 60 40 Z" fill="{c}" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M24 54 C36 56 48 64 60 96 C72 64 84 56 96 54 C88 70 76 84 60 96 C44 84 32 70 24 54 Z" fill="#FFFFFF" stroke="{o}" stroke-width="2.5" stroke-linejoin="round"/>'
    '<path d="M44 58 C48 54 52 54 54 58 C50 60 48 60 44 58 Z M76 58 C72 54 68 54 66 58 C70 60 72 60 76 58 Z" fill="{o}"/>'
    '<path d="M55 88 C57 86 63 86 65 88 L60 93 Z" fill="{o}"/>'
)

# VSV Vesuvio: Vulkan mit Ausbruch
S["vulkan"] = (
    '<path d="M48 40 C40 30 42 18 52 16 C52 24 56 26 58 22 C60 14 70 12 72 20 C76 16 84 20 80 30 C78 36 72 40 68 40 Z" fill="#6B6F7A" stroke="{o}" stroke-width="2.5" stroke-linejoin="round" opacity="0.9"/>'
    '<path d="M50 46 L44 30 M60 44 V24 M70 46 L78 30" stroke="#FF7A1A" stroke-width="5" stroke-linecap="round"/>'
    '<circle cx="42" cy="26" r="4" fill="#FFB020" stroke="{o}" stroke-width="2"/><circle cx="80" cy="26" r="4" fill="#FFB020" stroke="{o}" stroke-width="2"/><circle cx="60" cy="20" r="4" fill="#FFB020" stroke="{o}" stroke-width="2"/>'
    '<path d="M12 100 L46 48 H74 L108 100 Z" fill="#4A3A36" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M46 48 C50 54 56 52 60 56 C64 52 70 54 74 48 Z" fill="{c}" stroke="{o}" stroke-width="2.5" stroke-linejoin="round"/>'
    '<path d="M54 54 C52 66 44 74 40 88 C46 82 52 76 58 72 C60 80 58 90 62 98 C64 86 66 76 66 64 C68 70 72 74 76 78 C72 68 68 60 66 54 Z" fill="{c}" stroke="{o}" stroke-width="2.5" stroke-linejoin="round"/>'
)

# FJH Fjordheim: Wikingerschiff
S["langschiff"] = (
    '<path d="M60 22 V70" stroke="#6B3A1F" stroke-width="5" stroke-linecap="round"/>'
    '<path d="M38 28 H82 C84 42 84 56 82 66 H38 C36 56 36 42 38 28 Z" fill="#F3EBDD" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M38 36 H82 M38 46 H82 M38 56 H82" stroke="{c}" stroke-width="5"/>'
    '<path d="M14 70 C16 64 22 58 26 60 C24 64 26 70 32 74 H92 C98 70 100 64 98 60 C102 58 106 64 106 70 C104 84 92 90 76 90 H44 C28 90 16 84 14 70 Z" fill="#8A5530" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M98 60 C98 52 102 46 108 46 C106 50 108 54 110 54 C108 58 104 58 100 60" fill="#8A5530" stroke="{o}" stroke-width="2.5" stroke-linejoin="round"/>'
    + "".join(f'<circle cx="{x}" cy="80" r="5" fill="{{c}}" stroke="{{o}}" stroke-width="2"/>' for x in (40, 52, 64, 76))
    + '<path d="M10 98 C22 92 32 104 44 98 C56 92 66 104 78 98 C90 92 100 104 110 98" stroke="#7FD6F0" stroke-width="5" fill="none" stroke-linecap="round"/>'
)

# BPS Brezel Premium Stars: Brezel mit Sternen
S["brezel"] = (
    '<path d="M44 90 C28 86 18 72 20 56 C22 38 40 28 60 28 C80 28 98 38 100 56 C102 72 92 86 76 90" fill="none" stroke="{o}" stroke-width="20" stroke-linecap="round"/>'
    '<path d="M38 44 C46 62 66 74 76 90 M82 44 C74 62 54 74 44 90" fill="none" stroke="{o}" stroke-width="18" stroke-linecap="round"/>'
    '<path d="M44 90 C28 86 18 72 20 56 C22 38 40 28 60 28 C80 28 98 38 100 56 C102 72 92 86 76 90" fill="none" stroke="#B8682A" stroke-width="13" stroke-linecap="round"/>'
    '<path d="M38 44 C46 62 66 74 76 90" fill="none" stroke="#B8682A" stroke-width="11" stroke-linecap="round"/>'
    '<path d="M82 44 C74 62 54 74 44 90" fill="none" stroke="{o}" stroke-width="18" stroke-linecap="round"/>'
    '<path d="M82 44 C74 62 54 74 44 90" fill="none" stroke="#B8682A" stroke-width="11" stroke-linecap="round"/>'
    '<g fill="#FFFFFF"><circle cx="30" cy="58" r="1.8"/><circle cx="44" cy="36" r="1.8"/><circle cx="76" cy="36" r="1.8"/><circle cx="90" cy="60" r="1.8"/><circle cx="50" cy="60" r="1.6"/><circle cx="70" cy="60" r="1.6"/><circle cx="60" cy="31" r="1.6"/></g>'
    + "".join(f'<path d="M{x} {y - 7} L{x + 2} {y - 2} L{x + 7} {y - 2} L{x + 3} {y + 1.5} L{x + 4.5} {y + 7} L{x} {y + 4} L{x - 4.5} {y + 7} L{x - 3} {y + 1.5} L{x - 7} {y - 2} L{x - 2} {y - 2} Z" fill="{{c}}" stroke="{{o}}" stroke-width="2" stroke-linejoin="round"/>'
              for x, y in ((40, 104), (60, 108), (80, 104)))
)

TEAMS = [
    ("NRD", "Nordlicht Esports",     "schild",   "voll",      "nordlicht",  "#0E1630", "#0E1630", "#8EF0FF", 0.8),
    ("LUM", "Lumière Collective",    "rund",     "kreis",     "projektor",  "#1A1A2E", "#2B2B45", "#FFE27A", 0.86),
    ("TOR", "Toro Rojo Gaming",      "schild",   "gespalten", "stier",      "#F2C230", "#E3B21E", "#C8102E", 0.86),
    ("HUS", "Husaria Esports",       "schild",   "fuss",      "husar",      "#C8102E", "#FFFFFF", "#C8102E", 0.82),
    ("BOS", "Bosphorus Bulls",       "sechseck", "fuss",      "stierlauf",  "#0E6E8C", "#0A3F52", "#2B2F38", 0.86),
    ("OWL", "Olympus Owls",          "rund",     "voll",      "eule",       "#1D4E89", "#1D4E89", "#8A6A4A"),
    ("ALB", "Albion Foxes",          "raute",    "gespalten", "fuchs",      "#1F3D2B", "#2E5A3F", "#E8742A"),
    ("VSV", "Vesuvio Esports",       "schild",   "voll",      "vulkan",     "#2A1C1C", "#2A1C1C", "#FF5A1F", 0.88),
    ("FJH", "Fjordheim",             "rund",     "fuss",      "langschiff", "#2E4A62", "#1C3245", "#C8102E", 0.84),
    ("BPS", "Brezel Premium Stars",  "plakette", "streifen",  "brezel",     "#1B3A8A", "#F2F2F2", "#FFD23F", 0.86),
]
