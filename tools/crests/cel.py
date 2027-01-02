"""CEL-Symbole und Teams (Chinese Esport League). Wird von crest_gen.py geladen."""
import math as _m

S = {}

def _stroke(d, c, w, extra=""):
    return f'<path d="{d}" fill="none" stroke="{c}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round" {extra}/>'

# LTD Longteng Dragonforge: Drachenkopf im Profil ueber Amboss-Funken
S["drache"] = (
    '<g transform="translate(60 60) scale(0.9) translate(-62 -60)">'
    '<path d="M50 40 C40 30 30 26 16 26 C26 32 32 38 36 46 Z" fill="#F3EBDD" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M58 36 C52 24 44 16 32 12 C40 20 44 28 44 38 Z" fill="#F3EBDD" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M34 50 L22 46 L28 56 L16 58 L28 64 L18 72 L32 72 L26 82 L40 78" fill="#C9343A" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M36 82 C30 62 40 42 60 38 C72 36 82 40 90 46 L104 50 C108 52 108 58 104 60 L84 62 L100 70 C102 74 98 78 94 76 L78 72 C72 86 58 96 44 96 Z" fill="{c}" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M86 62 L90 68 L94 63 L97 69 L100 70" fill="#FFFFFF" stroke="{o}" stroke-width="2" stroke-linejoin="round"/>'
    '<path d="M84 62 L88 57 L92 61 L96 56 L100 59" fill="#FFFFFF" stroke="{o}" stroke-width="2" stroke-linejoin="round"/>'
    '<path d="M64 46 L80 50 L66 54 Z" fill="#FFF2A8" stroke="{o}" stroke-width="2.5" stroke-linejoin="round"/>'
    '<path d="M70 48 L72 52" stroke="{o}" stroke-width="3" stroke-linecap="round"/>'
    '<path d="M62 42 L82 46" stroke="{o}" stroke-width="4" stroke-linecap="round"/>'
    '<circle cx="100" cy="52" r="1.8" fill="{o}"/>'
    '<g fill="none" stroke="{o}" stroke-width="2.5" opacity="0.5" stroke-linecap="round">'
    '<path d="M46 64 C50 68 54 68 58 64"/><path d="M44 74 C48 78 52 78 56 74"/><path d="M54 82 C58 86 62 86 66 82"/></g>'
    '</g>'
)

# TQP Tianqiao Phoenix: aufsteigender Phoenix
S["phoenix"] = (
    '<path d="M58 58 C48 40 34 32 16 32 C26 38 28 44 24 50 C34 48 38 52 36 58 C44 56 50 60 52 66 Z" fill="{c}" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M62 58 C72 40 86 32 104 32 C94 38 92 44 96 50 C86 48 82 52 84 58 C76 56 70 60 68 66 Z" fill="{c}" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M54 72 C46 82 42 92 36 102 C46 96 52 90 56 84 Z" fill="#FF5A1F" stroke="{o}" stroke-width="2.5" stroke-linejoin="round"/>'
    '<path d="M66 72 C74 82 78 92 84 102 C74 96 68 90 64 84 Z" fill="#FF5A1F" stroke="{o}" stroke-width="2.5" stroke-linejoin="round"/>'
    '<path d="M60 74 C56 86 56 96 60 108 C64 96 64 86 60 74 Z" fill="#FFB020" stroke="{o}" stroke-width="2.5" stroke-linejoin="round"/>'
    '<path d="M60 40 C68 48 68 66 60 78 C52 66 52 48 60 40 Z" fill="#FFB020" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<circle cx="60" cy="34" r="7" fill="#FFB020" stroke="{o}" stroke-width="3"/>'
    '<path d="M60 27 C58 20 62 16 66 14 C64 20 66 22 62 27" fill="#FF5A1F" stroke="{o}" stroke-width="2"/>'
    '<path d="M66 34 L72 36 L66 38 Z" fill="#FFE27A" stroke="{o}" stroke-width="1.8" stroke-linejoin="round"/>'
    '<circle cx="62" cy="33" r="1.6" fill="{o}"/>'
)

# HPT Hongbao Pay Tigers: Tigerkopf mit Wang-Zeichen
S["tiger"] = (
    '<circle cx="36" cy="34" r="10" fill="{c}" stroke="{o}" stroke-width="3"/><circle cx="84" cy="34" r="10" fill="{c}" stroke="{o}" stroke-width="3"/>'
    '<circle cx="36" cy="35" r="4.5" fill="#F3EBDD"/><circle cx="84" cy="35" r="4.5" fill="#F3EBDD"/>'
    '<path d="M60 28 C80 28 92 40 92 56 C92 78 78 94 60 96 C42 94 28 78 28 56 C28 40 40 28 60 28 Z" fill="{c}" stroke="{o}" stroke-width="3"/>'
    '<g stroke="{o}" stroke-width="3.5" stroke-linecap="round"><path d="M50 36 H70 M52 43 H68 M50 50 H70 M60 36 V50"/></g>'
    '<path d="M30 58 L40 60 M30 66 L40 66 M90 58 L80 60 M90 66 L80 66" stroke="{o}" stroke-width="3" stroke-linecap="round"/>'
    '<path d="M42 72 C42 62 52 60 60 64 C68 60 78 62 78 72 C78 84 70 90 60 90 C50 90 42 84 42 72 Z" fill="#F3EBDD" stroke="{o}" stroke-width="2.5"/>'
    '<path d="M54 66 H66 L60 73 Z" fill="{o}"/>'
    '<path d="M60 73 V78 M60 78 C56 82 52 81 50 78 M60 78 C64 82 68 81 70 78" stroke="{o}" stroke-width="2.5" fill="none" stroke-linecap="round"/>'
    '<ellipse cx="47" cy="58" rx="5" ry="4" fill="#FFE27A" stroke="{o}" stroke-width="2"/><ellipse cx="73" cy="58" rx="5" ry="4" fill="#FFE27A" stroke="{o}" stroke-width="2"/>'
    '<circle cx="47" cy="58" r="1.8" fill="{o}"/><circle cx="73" cy="58" r="1.8" fill="{o}"/>'
)

# MHG Mala Hotpot: Yuanyang-Topf mit Chili und Dampf
S["hotpot"] = (
    _stroke("M44 40 C40 34 48 30 44 22", "#F3EBDD", 4)
    + _stroke("M60 38 C56 32 64 28 60 18", "#F3EBDD", 4)
    + _stroke("M76 40 C72 34 80 30 76 22", "#F3EBDD", 4)
    + '<path d="M20 56 H28 M92 56 H100" stroke="{o}" stroke-width="7" stroke-linecap="round"/>'
    '<path d="M26 54 H94 C94 78 80 94 60 94 C40 94 26 78 26 54 Z" fill="#B8BEC8" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<ellipse cx="60" cy="54" rx="34" ry="9" fill="#F3EBDD" stroke="{o}" stroke-width="3"/>'
    '<path d="M60 45 C50 50 70 58 60 63 C78 63 94 59 94 54 C94 49 78 45 60 45 Z" fill="{c}"/>'
    '<path d="M60 45 C50 50 70 58 60 63" stroke="{o}" stroke-width="2.5" fill="none"/>'
    '<path d="M74 70 C80 66 88 68 90 76 C86 74 80 74 74 76 Z" fill="#E11D2A" stroke="{o}" stroke-width="2" stroke-linejoin="round"/>'
    '<path d="M74 72 L70 70" stroke="#2E8B3E" stroke-width="3" stroke-linecap="round"/>'
    '<path d="M34 72 C46 76 58 76 66 74" stroke="{o}" stroke-width="2" fill="none" opacity="0.35"/>'
)

# PTE Pearl Tea: Bubble-Tea-Becher
S["bubbletea"] = (
    '<path d="M64 34 L80 12" stroke="{o}" stroke-width="10" stroke-linecap="round"/>'
    '<path d="M64 34 L80 12" stroke="#FF7FB0" stroke-width="6" stroke-linecap="round"/>'
    '<path d="M36 40 H84 L78 98 C78 100 76 102 74 102 H46 C44 102 42 100 42 98 Z" fill="{c}" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M38 58 H82" stroke="#FFFFFF" stroke-width="2" opacity="0.5"/>'
    '<path d="M32 40 C32 30 44 26 60 26 C76 26 88 30 88 40 Z" fill="#F3EBDD" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<rect x="30" y="38" width="60" height="6" rx="3" fill="#F3EBDD" stroke="{o}" stroke-width="3"/>'
    + "".join(f'<circle cx="{x}" cy="{y}" r="4.5" fill="#2A1A12"/>' for x, y in
              [(50, 92), (60, 94), (70, 92), (55, 85), (65, 85), (48, 84), (72, 84), (60, 78)])
)

# KER Kuaidi Express: Paket mit Fluegeln und Tempo
S["paket"] = (
    '<g stroke="{o}" stroke-width="5" stroke-linecap="round"><line x1="12" y1="58" x2="26" y2="58"/><line x1="8" y1="70" x2="26" y2="70"/><line x1="14" y1="82" x2="26" y2="82"/></g>'
    '<g stroke="#FFFFFF" stroke-width="2.5" stroke-linecap="round"><line x1="13" y1="58" x2="25" y2="58"/><line x1="9" y1="70" x2="25" y2="70"/><line x1="15" y1="82" x2="25" y2="82"/></g>'
    '<path d="M86 52 C92 44 100 42 104 45 C98 47 96 50 95 54 C99 54 102 56 102 59 C96 60 92 62 88 64 Z" fill="#FFFFFF" stroke="{o}" stroke-width="2.5" stroke-linejoin="round"/>'
    '<path d="M32 48 L60 36 L88 48 L60 60 Z" fill="#E7B36A" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M32 48 L60 60 V92 L32 80 Z" fill="{c}" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M88 48 L60 60 V92 L88 80 Z" fill="#B97E3A" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M46 42 L74 54 V66" stroke="#F3EBDD" stroke-width="5" fill="none"/>'
    '<path d="M36 64 L50 70 M36 70 L46 74" stroke="{o}" stroke-width="2.5" stroke-linecap="round" opacity="0.6"/>'
)

# PDL PandaLive: Panda mit Live-Punkt
S["panda"] = (
    '<circle cx="36" cy="36" r="11" fill="#1B1B1F" stroke="{o}" stroke-width="3"/><circle cx="84" cy="36" r="11" fill="#1B1B1F" stroke="{o}" stroke-width="3"/>'
    '<ellipse cx="60" cy="62" rx="32" ry="30" fill="#FFFFFF" stroke="{o}" stroke-width="3"/>'
    '<ellipse cx="46" cy="58" rx="8" ry="11" fill="#1B1B1F" transform="rotate(30 46 58)"/>'
    '<ellipse cx="74" cy="58" rx="8" ry="11" fill="#1B1B1F" transform="rotate(-30 74 58)"/>'
    '<circle cx="47" cy="57" r="3" fill="#FFFFFF"/><circle cx="73" cy="57" r="3" fill="#FFFFFF"/>'
    '<ellipse cx="60" cy="72" rx="5" ry="3.5" fill="#1B1B1F"/>'
    '<path d="M60 75 V79 M60 79 C56 83 52 82 50 79 M60 79 C64 83 68 82 70 79" stroke="#1B1B1F" stroke-width="2.5" fill="none" stroke-linecap="round"/>'
    '<circle cx="92" cy="86" r="9" fill="{c}" stroke="{o}" stroke-width="3"/><circle cx="92" cy="86" r="3.5" fill="#FFFFFF"/>'
)

# SRE Silk Road: Kamel vor Duenen und Sonne
S["kamel"] = (
    '<circle cx="82" cy="38" r="10" fill="{c}" stroke="{o}" stroke-width="2.5"/>'
    '<path d="M14 92 C34 82 50 86 64 92 C78 84 96 82 108 90 V104 H14 Z" fill="#D9A55A" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M30 84 L32 64 C30 56 34 48 42 48 C46 40 54 40 56 48 C60 42 68 42 70 50 C74 50 76 46 78 42 L82 40 C88 40 90 44 88 46 L84 48 C82 56 80 62 76 64 L78 84 H72 L70 68 H58 L56 84 H50 L48 68 C44 68 40 66 38 64 L36 84 Z" fill="#7A4A22" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<circle cx="84" cy="44" r="1.6" fill="{o}"/>'
    '<path d="M40 58 H70" stroke="#C9343A" stroke-width="4"/>'
)

# YZR Yangtze Rapids: gerollte Wellen
S["wellen"] = (
    '<path d="M14 86 C24 70 40 66 50 74 C56 79 54 88 46 88 C40 88 38 82 42 80 C34 78 26 82 22 92 Z" fill="{c}" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M38 66 C48 46 70 40 84 50 C92 56 90 68 80 68 C72 68 70 60 76 58 C66 54 54 58 48 70 Z" fill="{c}" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M60 92 C68 80 82 76 92 82 C100 86 98 96 90 96 C84 96 82 90 86 88 C80 86 72 88 68 96 Z" fill="{c}" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M12 100 C30 94 46 100 60 100 C76 100 92 94 108 100" stroke="{c}" stroke-width="5" fill="none" stroke-linecap="round"/>'
    '<g fill="#FFFFFF"><circle cx="86" cy="40" r="3"/><circle cx="94" cy="46" r="2.2"/><circle cx="54" cy="70" r="2.5"/><circle cx="24" cy="80" r="2.2"/></g>'
)

# TCW Terracotta Warriors: Kriegerkopf mit Haarknoten
S["krieger"] = (
    '<path d="M24 106 C24 90 38 84 60 84 C82 84 96 90 96 106 Z" fill="#8C5A3A" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<g fill="none" stroke="{o}" stroke-width="2" opacity="0.55"><path d="M32 94 H88 M28 100 H92"/>'
    '<path d="M44 86 V106 M52 85 V106 M60 84 V106 M68 85 V106 M76 86 V106"/></g>'
    '<rect x="50" y="74" width="20" height="12" fill="{c}" stroke="{o}" stroke-width="3"/>'
    '<path d="M62 20 C64 12 74 10 78 16 C80 20 78 26 72 28 Z" fill="#5A3018" stroke="{o}" stroke-width="2.5" stroke-linejoin="round"/>'
    '<path d="M64 24 L72 20" stroke="#C9343A" stroke-width="3" stroke-linecap="round"/>'
    '<path d="M40 50 C40 34 48 26 60 26 C72 26 80 34 80 50 V58 C80 72 72 82 60 82 C48 82 40 72 40 58 Z" fill="{c}" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M39 52 C38 36 46 24 60 24 C74 24 82 36 81 52 C78 44 74 40 70 38 C64 42 54 42 48 38 C44 40 41 46 39 52 Z" fill="#5A3018" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M60 26 V40" stroke="{o}" stroke-width="2" opacity="0.5"/>'
    '<path d="M46 52 L55 51 M65 51 L74 52" stroke="{o}" stroke-width="3" stroke-linecap="round"/>'
    '<path d="M47 57 C49 55 53 55 55 57 C53 58 49 58 47 57 Z M65 57 C67 55 71 55 73 57 C71 58 67 58 65 57 Z" fill="{o}"/>'
    '<path d="M60 58 C58 63 57 66 60 67" stroke="{o}" stroke-width="2.2" fill="none" stroke-linecap="round" opacity="0.7"/>'
    '<path d="M60 70 C54 68 48 70 46 74 C50 72 54 72 60 72 C66 72 70 72 74 74 C72 70 66 68 60 70 Z" fill="#5A3018" stroke="{o}" stroke-width="2" stroke-linejoin="round"/>'
    '<path d="M57 77 H63" stroke="{o}" stroke-width="2.5" stroke-linecap="round"/>'
)

# KLP Kunlun Peaks: Schneegipfel
S["gipfel"] = (
    '<g transform="translate(60 54) scale(0.82) translate(-60 -64)">'
    '<circle cx="82" cy="36" r="8" fill="#FFE27A" stroke="{o}" stroke-width="2.5"/>'
    '<path d="M16 96 L46 38 L66 70 L76 54 L104 96 Z" fill="{c}" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M46 38 L36 54 L42 52 L46 58 L52 52 L56 54 Z" fill="#FFFFFF" stroke="{o}" stroke-width="2.5" stroke-linejoin="round"/>'
    '<path d="M76 54 L70 64 L74 62 L78 66 L82 62 Z" fill="#FFFFFF" stroke="{o}" stroke-width="2.5" stroke-linejoin="round"/>'
    '<path d="M46 38 L56 96" stroke="{o}" stroke-width="2" opacity="0.35"/>'
    '</g>'
)

# DDY Dumpling Dynasty: Jiaozi mit Krone
S["dumpling"] = (
    '<path d="M44 40 L48 22 L56 34 L60 18 L64 34 L72 22 L76 40 Z" fill="#FFD23F" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<circle cx="48" cy="22" r="3" fill="#E11D2A" stroke="{o}" stroke-width="1.5"/><circle cx="60" cy="18" r="3" fill="#E11D2A" stroke="{o}" stroke-width="1.5"/><circle cx="72" cy="22" r="3" fill="#E11D2A" stroke="{o}" stroke-width="1.5"/>'
    '<path d="M20 78 C22 56 42 44 60 44 C78 44 98 56 100 78 C86 90 34 90 20 78 Z" fill="#F7F0E1" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M24 70 C40 56 80 56 96 70" stroke="{o}" stroke-width="2.5" fill="none"/>'
    '<path d="M38 62 L36 54 M50 58 L49 49 M60 57 V48 M70 58 L71 49 M82 62 L84 54" stroke="{o}" stroke-width="2.5" stroke-linecap="round"/>'
    '<ellipse cx="46" cy="76" rx="4" ry="2.5" fill="#FF9BB0" opacity="0.8"/><ellipse cx="74" cy="76" rx="4" ry="2.5" fill="#FF9BB0" opacity="0.8"/>'
    '<path d="M54 76 C57 79 63 79 66 76" stroke="{o}" stroke-width="2.5" fill="none" stroke-linecap="round"/>'
)

# NCQ Neon Chongqing: Neon-Skyline mit Bahn durchs Haus
_sky = "M14 96 V70 H26 V54 H38 V40 H50 V60 H58 V30 H74 V62 H84 V48 H96 V72 H106 V96"
S["neonstadt"] = (
    f'<path d="{_sky}" fill="none" stroke="{{c}}" stroke-width="10" opacity="0.25" stroke-linejoin="round"/>'
    f'<path d="{_sky}" fill="#141824" stroke="{{c}}" stroke-width="4" stroke-linejoin="round"/>'
    '<path d="M10 80 H110" stroke="#FF3D7F" stroke-width="9" opacity="0.25"/>'
    '<rect x="44" y="74" width="32" height="12" rx="3" fill="#141824" stroke="#FF3D7F" stroke-width="3.5"/>'
    '<path d="M10 90 H110" stroke="#FF3D7F" stroke-width="3.5"/>'
    '<g fill="{c}"><rect x="62" y="38" width="4" height="5"/><rect x="62" y="48" width="4" height="5"/><rect x="42" y="48" width="4" height="5"/><rect x="88" y="56" width="4" height="5"/><rect x="30" y="62" width="4" height="5"/></g>'
)

# SZC Shenzhen Circuit: Chip mit Leiterbahnen
S["chip"] = (
    '<g stroke="{c}" stroke-width="4" stroke-linecap="round" fill="none">'
    '<path d="M44 40 V22 H30"/><path d="M60 40 V16"/><path d="M76 40 V24 H92"/>'
    '<path d="M44 80 V96 H28"/><path d="M60 80 V104"/><path d="M76 80 V98 H90"/>'
    '<path d="M40 52 H22 V40"/><path d="M40 68 H16"/><path d="M80 52 H102"/><path d="M80 68 H96 V82"/></g>'
    '<g fill="{c}" stroke="{o}" stroke-width="2"><circle cx="30" cy="22" r="4"/><circle cx="60" cy="16" r="4"/><circle cx="92" cy="24" r="4"/>'
    '<circle cx="28" cy="96" r="4"/><circle cx="60" cy="104" r="4"/><circle cx="90" cy="98" r="4"/>'
    '<circle cx="22" cy="40" r="4"/><circle cx="16" cy="68" r="4"/><circle cx="102" cy="52" r="4"/><circle cx="96" cy="82" r="4"/></g>'
    '<rect x="38" y="38" width="44" height="44" rx="6" fill="#1B2230" stroke="{o}" stroke-width="3"/>'
    '<rect x="46" y="46" width="28" height="28" rx="3" fill="none" stroke="{c}" stroke-width="3"/>'
    '<path d="M54 54 H66 V66 H54 Z" fill="{c}"/>'
)

# GKG Golden Koi: Koi im Bogen
S["koi"] = (
    '<path d="M60 22 C74 22 80 36 74 50 C68 62 52 64 50 78 C49 86 54 92 60 94" fill="none" stroke="{o}" stroke-width="26" stroke-linecap="round"/>'
    '<path d="M60 22 C74 22 80 36 74 50 C68 62 52 64 50 78 C49 86 54 92 60 94" fill="none" stroke="{c}" stroke-width="20" stroke-linecap="round"/>'
    '<path d="M60 94 C54 100 46 104 38 102 C44 98 48 94 50 88 M60 94 C66 100 76 102 84 98 C78 96 72 92 70 88" fill="{c}" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M76 40 C84 36 90 38 94 44 C88 44 84 46 80 50 Z" fill="#FF7A1A" stroke="{o}" stroke-width="2.5" stroke-linejoin="round"/>'
    '<path d="M48 70 C40 68 34 70 30 76 C36 76 40 78 44 82 Z" fill="#FF7A1A" stroke="{o}" stroke-width="2.5" stroke-linejoin="round"/>'
    '<path d="M70 34 C74 40 72 46 66 48 C64 42 66 36 70 34 Z" fill="#E11D2A"/>'
    '<path d="M56 64 C62 66 62 74 56 76 C52 72 52 68 56 64 Z" fill="#E11D2A"/>'
    '<circle cx="60" cy="88" r="3" fill="#E11D2A"/>'
    '<path d="M46 28 C46 16 54 12 62 12 C72 12 78 18 76 30 C74 36 68 38 62 38 C54 38 46 36 46 28 Z" fill="{c}" stroke="{o}" stroke-width="3"/>'
    '<path d="M52 16 C56 22 66 22 70 16" fill="#E11D2A" opacity="0.85"/>'
    '<circle cx="53" cy="27" r="2.6" fill="{o}"/><circle cx="70" cy="27" r="2.6" fill="{o}"/>'
    '<path d="M48 32 C42 34 38 38 38 44 M74 32 C80 34 84 38 84 44" stroke="{o}" stroke-width="2.5" fill="none" stroke-linecap="round"/>'
    '<g fill="#FFFFFF" opacity="0.8"><circle cx="30" cy="40" r="3"/><circle cx="24" cy="50" r="2"/><circle cx="90" cy="76" r="2.5"/></g>'
)

# MGE Moon Gate: Mondtor in Mauer mit Dach
S["mondtor"] = (
    '<g transform="translate(60 52) scale(0.82) translate(-60 -64)">'
    '<path d="M18 40 C30 42 40 38 46 32 H74 C80 38 90 42 102 40 C98 48 92 50 86 50 H34 C28 50 22 48 18 40 Z" fill="#2E3440" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M28 50 H92 V100 H28 Z" fill="#E9E2CF" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
    '<circle cx="60" cy="76" r="20" fill="#141C33" stroke="{o}" stroke-width="3"/>'
    '<circle cx="57" cy="76" r="12" fill="{c}"/><circle cx="63" cy="71" r="11" fill="#141C33"/>'
    '<g fill="#FFFFFF"><circle cx="50" cy="68" r="1.5"/><circle cx="55" cy="86" r="1.2"/></g>'
    '<path d="M28 100 H92" stroke="{o}" stroke-width="5" stroke-linecap="round"/>'
    '</g>'
)

# short, name, form, muster, symbol, farbe, farbe2, symbolfarbe
TEAMS = [
    ("LTD", "Longteng Dragonforge", "schild",   "fuss",      "drache",     "#1C1F26", "#C9343A", "#E8B53D"),
    ("TQP", "Tianqiao Phoenix",     "rund",     "kreis",     "phoenix",    "#7A1020", "#3D0810", "#E8333A"),
    ("HPT", "Hongbao Pay Tigers",   "sechseck", "gespalten", "tiger",      "#D7261E", "#A3131A", "#F28C28"),
    ("MHG", "Mala Hotpot Gaming",   "rund",     "fuss",      "hotpot",     "#2A1414", "#8A1F1F", "#E11D2A"),
    ("PTE", "Pearl Tea Esports",    "plakette", "streifen",  "bubbletea",  "#F6D9E4", "#D98AA8", "#C79A6B"),
    ("KER", "Kuaidi Express Rush",  "plakette", "schraeg",   "paket",      "#1F4FA3", "#F2C230", "#D59A4E"),
    ("PDL", "PandaLive Gaming",     "rund",     "gespalten", "panda",      "#7FC8A9", "#4FA382", "#E11D2A"),
    ("SRE", "Silk Road Esports",    "schild",   "voll",      "kamel",      "#F2C27A", "#F2C27A", "#FFF1C2"),
    ("YZR", "Yangtze Rapids",       "sechseck", "voll",      "wellen",     "#0F3D5C", "#0F3D5C", "#4FC3F7"),
    ("TCW", "Terracotta Warriors",  "schild",   "sparren",   "krieger",    "#3A2418", "#7A3E22", "#C8794A"),
    ("KLP", "Kunlun Peaks",         "schild",    "fuss",      "gipfel",     "#9ED0F0", "#E9F5FC", "#3E5C76"),
    ("DDY", "Dumpling Dynasty",     "rund",     "kreis",     "dumpling",   "#B3121A", "#8C0E14", "#F7F0E1"),
    ("NCQ", "Neon Chongqing",       "plakette", "voll",      "neonstadt",  "#0B0E1A", "#0B0E1A", "#34E5FF"),
    ("SZC", "Shenzhen Circuit",     "sechseck", "voll",      "chip",       "#0E2A2A", "#0E2A2A", "#2EE6A6"),
    ("GKG", "Golden Koi Gaming",    "rund",     "voll",      "koi",        "#13355E", "#13355E", "#F5B700"),
    ("MGE", "Moon Gate Esports",    "schild",   "voll",      "mondtor",    "#3B2E6B", "#3B2E6B", "#FFE27A"),
]
