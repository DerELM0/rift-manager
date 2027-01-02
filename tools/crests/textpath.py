"""Schrift als SVG-Pfad (Godot zeichnet kein <text>). Inter, SIL OFL."""
import os
from fontTools.ttLib import TTFont
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen

_FONTS = {}

def _load(weight):
    if weight not in _FONTS:
        path = os.environ.get(f"RM_FONT_{weight.upper()}",
                              f"/usr/share/fonts/opentype/inter/Inter-{weight}.otf")
        f = TTFont(path)
        _FONTS[weight] = (f.getGlyphSet(), f.getBestCmap(), f["head"].unitsPerEm)
    return _FONTS[weight]

def text_path(text, size, x, baseline, anchor="middle", weight="Black"):
    gs, cmap, upm = _load(weight)
    scale = size / upm
    names = [cmap[ord(c)] for c in text]
    total = sum(gs[n].width for n in names) * scale
    start = x - total / 2 if anchor == "middle" else x
    cur = start / scale
    parts = []
    for n in names:
        pen = SVGPathPen(gs)
        gs[n].draw(TransformPen(pen, (scale, 0, 0, -scale, cur * scale, baseline)))
        parts.append(pen.getCommands())
        cur += gs[n].width
    return " ".join(parts)
