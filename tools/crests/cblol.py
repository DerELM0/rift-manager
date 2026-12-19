"""CBLOL-Symbole und Teams."""
import math

S = {}

# TAI Team All In: Chip-Stapel und Spielkarten
S["allin"] = (
    '<g transform="rotate(-14 46 52)"><rect x="30" y="26" width="32" height="44" rx="4" fill="#FFFFFF" stroke="{o}" stroke-width="3"/>'
    '<text x="35" y="40" font-family="Arial, Helvetica, sans-serif" font-weight="900" font-size="12" fill="#C8102E">A</text>'
    '<path d="M46 52 C42 46 50 42 46 38 C42 42 50 46 46 52 Z" fill="#C8102E"/></g>'
    '<g transform="rotate(12 72 52)"><rect x="56" y="26" width="32" height="44" rx="4" fill="#FFFFFF" stroke="{o}" stroke-width="3"/>'
    '<text x="61" y="40" font-family="Arial, Helvetica, sans-serif" font-weight="900" font-size="12" fill="{o}">A</text>'
    '<path d="M72 44 C66 50 70 56 72 54 C74 56 78 50 72 44 Z M72 54 L70 58 H74 Z" fill="{o}"/></g>'
    + "".join(
        f'<ellipse cx="60" cy="{y}" rx="24" ry="7" fill="{{c}}" stroke="{{o}}" stroke-width="2.5"/>'
        f'<path d="M44 {y - 2} L48 {y + 3} M76 {y - 2} L72 {y + 3} M60 {y + 2} V{y + 7}" stroke="#FFFFFF" stroke-width="3"/>'
        for y in (98, 90, 82, 74))
    + '<ellipse cx="60" cy="74" rx="10" ry="3" fill="none" stroke="#FFFFFF" stroke-width="2"/>'
)

# CPV Capivara: Capybara-Kopf (gemuetlich, mit Orange)
S["capybara"] = (
    '<circle cx="40" cy="34" r="7" fill="#8A5A34" stroke="{o}" stroke-width="2.5"/><circle cx="80" cy="34" r="7" fill="#8A5A34" stroke="{o}" stroke-width="2.5"/>'
    '<path d="M32 56 C32 38 44 30 60 30 C76 30 88 38 88 56 V72 C88 88 76 98 60 98 C44 98 32 88 32 72 Z" fill="{c}" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M38 70 C38 62 48 58 60 58 C72 58 82 62 82 70 V76 C82 88 72 94 60 94 C48 94 38 88 38 76 Z" fill="#A87448" stroke="{o}" stroke-width="2.5"/>'
    '<rect x="50" y="64" width="6" height="3.5" rx="1.5" fill="{o}"/><rect x="64" y="64" width="6" height="3.5" rx="1.5" fill="{o}"/>'
    '<path d="M48 48 C50 46 54 46 56 48 M64 48 C66 46 70 46 72 48" stroke="{o}" stroke-width="3" fill="none" stroke-linecap="round"/>'
    '<path d="M54 80 C58 83 62 83 66 80" stroke="{o}" stroke-width="2.5" fill="none" stroke-linecap="round"/>'
    '<circle cx="60" cy="22" r="10" fill="#FF8A1F" stroke="{o}" stroke-width="2.5"/>'
    '<path d="M60 12 C62 8 66 7 70 9 C66 10 64 12 62 13 Z" fill="#3E8E41" stroke="{o}" stroke-width="1.8"/>'
)

# ONC Onca: Jaguarkopf
S["jaguar"] = (
    '<path d="M28 40 C26 28 34 22 42 28 Z M92 40 C94 28 86 22 78 28 Z" fill="{c}" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M60 28 C80 28 94 40 94 58 C94 80 78 96 60 98 C42 96 26 80 26 58 C26 40 40 28 60 28 Z" fill="{c}" stroke="{o}" stroke-width="3"/>'
    + "".join(f'<path d="M{x - 4} {y} a4 4 0 1 0 8 0 a4 4 0 1 0 -8 0" fill="none" stroke="{{o}}" stroke-width="2.5"/>'
              for x, y in ((44, 38), (60, 34), (76, 38), (36, 56), (84, 56), (40, 74), (80, 74)))
    + '<path d="M42 72 C42 64 50 62 60 64 C70 62 78 64 78 72 C78 84 70 92 60 92 C50 92 42 84 42 72 Z" fill="#F3EBDD" stroke="{o}" stroke-width="2.5"/>'
    '<path d="M54 66 H66 L60 72 Z" fill="{o}"/>'
    '<path d="M60 72 V77 M60 77 C56 81 52 80 50 77 M60 77 C64 81 68 80 70 77" stroke="{o}" stroke-width="2.5" fill="none" stroke-linecap="round"/>'
    '<path d="M44 54 L54 56 L46 60 Z M76 54 L66 56 L74 60 Z" fill="#B8E986" stroke="{o}" stroke-width="2" stroke-linejoin="round"/>'
)

# FEI Feijoada: Tontopf mit Bohnen und Loeffel
S["feijoada"] = (
    '<path d="M74 52 L96 18" stroke="{o}" stroke-width="8" stroke-linecap="round"/><path d="M74 52 L96 18" stroke="#D9A55A" stroke-width="4.5" stroke-linecap="round"/>'
    '<path d="M20 56 H30 M90 56 H100" stroke="{o}" stroke-width="8" stroke-linecap="round"/>'
    '<path d="M26 54 H94 C94 80 80 96 60 96 C40 96 26 80 26 54 Z" fill="#9C4A26" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<ellipse cx="60" cy="54" rx="34" ry="10" fill="#2A1410" stroke="{o}" stroke-width="3"/>'
    + "".join(f'<ellipse cx="{x}" cy="{y}" rx="4" ry="2.6" fill="#3B1D14" stroke="#5A2E1E" stroke-width="1"/>' for x, y in ((44, 54), (54, 51), (66, 55), (76, 52), (50, 57), (70, 49)))
    + '<path d="M34 70 C46 76 74 76 86 70" stroke="#C26A3A" stroke-width="4" fill="none"/>'
    '<path d="M40 42 C36 36 44 32 40 26 M60 40 C56 34 64 30 60 22" stroke="#F3EBDD" stroke-width="3.5" fill="none" stroke-linecap="round"/>'
)

# CRC Carcara: Falkenkopf
S["carcara"] = (
    '<path d="M30 70 C28 46 42 30 62 30 C80 30 92 42 92 56 L100 64 C96 70 90 70 86 68 C84 80 74 90 60 94 C44 96 32 86 30 70 Z" fill="#F3EBDD" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M32 56 C36 36 52 26 70 30 C82 32 90 40 92 50 C80 44 64 44 50 48 C44 50 38 54 32 56 Z" fill="#1A1A1A" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M72 50 C78 46 86 48 90 52 L104 60 C106 64 102 70 96 70 C94 66 90 66 86 68 C80 66 74 58 72 50 Z" fill="{c}" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M96 70 C100 72 102 76 98 80 C96 76 94 74 92 72 Z" fill="#E8B53D" stroke="{o}" stroke-width="2.5" stroke-linejoin="round"/>'
    '<circle cx="68" cy="54" r="6" fill="#FFD23F" stroke="{o}" stroke-width="2.5"/><circle cx="69" cy="54" r="2.6" fill="{o}"/>'
    '<path d="M60 48 L78 46" stroke="{o}" stroke-width="3.5" stroke-linecap="round"/>'
    '<path d="M40 74 C46 80 54 82 60 80 M38 84 C44 90 52 92 58 90" stroke="#B8A58A" stroke-width="2.5" fill="none" stroke-linecap="round"/>'
)

# COPA Copacabana: Zuckerhut mit Wellen-Promenade
S["copacabana"] = (
    '<circle cx="34" cy="34" r="10" fill="#FFD23F" stroke="{o}" stroke-width="2.5"/>'
    '<path d="M14 74 C24 60 34 58 40 66 C46 46 56 24 70 26 C82 28 88 50 92 74 Z" fill="#3E6B48" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M70 26 C64 32 60 44 60 56" stroke="#2C5236" stroke-width="3" fill="none"/>'
    '<path d="M40 56 L70 30" stroke="{o}" stroke-width="1.8"/><rect x="52" y="40" width="6" height="4" fill="#E9E2CF" stroke="{o}" stroke-width="1.2" transform="rotate(-42 55 42)"/>'
    '<rect x="8" y="74" width="104" height="30" fill="#FFFFFF"/>'
    '<path d="M8 80 C16 76 20 86 28 82 C36 78 40 88 48 84 C56 80 60 90 68 86 C76 82 80 92 88 88 C96 84 100 94 112 90 V100 C100 104 96 94 88 98 C80 102 76 92 68 96 C60 100 56 90 48 94 C40 98 36 88 28 92 C20 96 16 86 8 90 Z" fill="{c}"/>'
    '<path d="M8 74 H112" stroke="{o}" stroke-width="3"/>'
)

# MTA Mate Amargo: Mate-Kuerbis mit Bombilla
S["mate"] = (
    '<path d="M66 50 L84 14" stroke="{o}" stroke-width="7" stroke-linecap="round"/><path d="M66 50 L84 14" stroke="#C9CED6" stroke-width="4" stroke-linecap="round"/>'
    '<rect x="80" y="10" width="9" height="5" rx="2" fill="#C9CED6" stroke="{o}" stroke-width="2" transform="rotate(25 84 12)"/>'
    '<path d="M38 46 C30 54 28 66 30 76 C34 92 46 100 60 100 C74 100 86 92 90 76 C92 66 90 54 82 46 Z" fill="{c}" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<rect x="34" y="40" width="52" height="10" rx="3" fill="#C9CED6" stroke="{o}" stroke-width="3"/>'
    '<ellipse cx="60" cy="42" rx="22" ry="3" fill="#5C8A2E"/>'
    '<path d="M36 68 H84 M38 78 H82" stroke="#E9E2CF" stroke-width="3" opacity="0.75"/>'
    '<path d="M46 86 C52 90 68 90 74 86" stroke="#E9E2CF" stroke-width="3" fill="none" opacity="0.75"/>'
    '<path d="M42 56 C40 62 40 66 42 72" stroke="#FFFFFF" stroke-width="3" fill="none" opacity="0.4" stroke-linecap="round"/>'
)

# SBD Sambodromo: Karnevals-Federkopfschmuck mit Maske
S["samba"] = (
    "".join(f'<ellipse cx="{60 + 32 * math.sin(math.radians(ang)):.1f}" cy="{66 - 32 * math.cos(math.radians(ang)):.1f}" rx="8" ry="24" transform="rotate({ang} {60 + 32 * math.sin(math.radians(ang)):.1f} {66 - 32 * math.cos(math.radians(ang)):.1f})" fill="{col}" stroke="{{o}}" stroke-width="2.5"/>'
            f'<line x1="60" y1="66" x2="{60 + 50 * math.sin(math.radians(ang)):.1f}" y2="{66 - 50 * math.cos(math.radians(ang)):.1f}" stroke="{{o}}" stroke-width="1.5" opacity="0.5"/>'
            for ang, col in ((-64, "#E11D74"), (-32, "#FFD23F"), (0, "#2EC4B6"), (32, "#FFD23F"), (64, "#E11D74")))
    + '<path d="M26 78 C32 66 46 62 60 68 C74 62 88 66 94 78 C88 90 74 92 60 86 C46 92 32 90 26 78 Z" fill="{c}" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M38 76 C42 72 48 72 52 76 C48 80 42 80 38 76 Z M68 76 C72 72 78 72 82 76 C78 80 72 80 68 76 Z" fill="{o}"/>'
    + "".join(f'<circle cx="{x}" cy="{y}" r="2.2" fill="#FFFFFF"/>' for x, y in ((32, 76), (60, 78), (88, 76), (46, 86), (74, 86)))
)

TEAMS = [
    ("TAI",  "Team All In",       "rund",     "kreis",     "allin",      "#0E5E3A", "#0A4429", "#C8102E", 0.9),
    ("CPV",  "Capivara Esports",  "schild",   "voll",      "capybara",   "#6FBF73", "#6FBF73", "#B98552", 0.9),
    ("ONC",  "Onça Esports",      "sechseck", "gespalten", "jaguar",     "#1F3B2A", "#2A5039", "#E8A33D"),
    ("FEI",  "Feijoada Gaming",   "rund",     "fuss",      "feijoada",   "#2A1C1C", "#4A2A1C", "#9C4A26", 0.92),
    ("CRC",  "Carcará Esports",   "schild",   "gespalten", "carcara",    "#B3121A", "#8C0E14", "#F2A23A", 0.82),
    ("COPA", "Copacabana Club",   "plakette", "voll",      "copacabana", "#7FCBEA", "#7FCBEA", "#1A1A1A", 0.84),
    ("MTA",  "Mate Amargo Gaming","schild",   "streifen",  "mate",       "#74ACDF", "#FFFFFF", "#8A5A34", 0.88),
    ("SBD",  "Sambódromo Gaming", "rund",     "voll",      "samba",      "#3B1E6B", "#3B1E6B", "#FFD23F", 0.92),
]
