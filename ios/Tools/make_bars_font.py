# Builds Shared/Fonts/SpotuBars.ttf: digits 0-9 are bars of different heights,
# and every digit that isn't the last character is hidden. A widget timer
# (Text(date, style: .timer)) set in this font shows one bar that changes
# height every second, which is the only way to animate inside a widget.
# Run: python3 make_bars_font.py  (needs fonttools)

from pathlib import Path

from fontTools.feaLib.builder import addOpenTypeFeaturesFromString
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.cu2quPen import Cu2QuPen
from fontTools.pens.ttGlyphPen import TTGlyphPen

UPM = 1000
WIDTH = 240
HEIGHTS = [0.55, 0.95, 0.4, 0.8, 0.3, 1.0, 0.6, 0.35, 0.85, 0.5]


def capsule(height):
    pen = TTGlyphPen(None)
    p = Cu2QuPen(pen, max_err=1)
    r = WIDTH / 2
    k = 0.5523 * r
    top = height * UPM
    p.moveTo((0, r))
    p.lineTo((0, top - r))
    p.curveTo((0, top - r + k), (r - k, top), (r, top))
    p.curveTo((r + k, top), (WIDTH, top - r + k), (WIDTH, top - r))
    p.lineTo((WIDTH, r))
    p.curveTo((WIDTH, r - k), (r + k, 0), (r, 0))
    p.curveTo((r - k, 0), (0, r - k), (0, r))
    p.closePath()
    return pen.glyph()


def empty():
    return TTGlyphPen(None).glyph()


digits = [f"d{i}" for i in range(10)]
order = [".notdef", "empty"] + digits

fb = FontBuilder(UPM, isTTF=True)
fb.setupGlyphOrder(order)
cmap = {ord(str(i)): f"d{i}" for i in range(10)}
for code in list(range(0x20, 0x7F)) + [0xA0, 0x2009, 0x202F, 0x2212]:
    cmap.setdefault(code, "empty")
fb.setupCharacterMap(cmap)
glyphs = {".notdef": empty(), "empty": empty()}
glyphs.update({f"d{i}": capsule(h) for i, h in enumerate(HEIGHTS)})
fb.setupGlyf(glyphs)
metrics = {name: (0, 0) for name in (".notdef", "empty")}
metrics.update({name: (WIDTH, 0) for name in digits})
fb.setupHorizontalMetrics(metrics)
fb.setupHorizontalHeader(ascent=UPM, descent=0)
fb.setupNameTable({"familyName": "SpotuBars", "styleName": "Regular", "psName": "SpotuBars-Regular",
                   "fullName": "SpotuBars Regular"})
fb.setupOS2(sTypoAscender=UPM, sTypoDescender=0, sTypoLineGap=0, usWinAscent=UPM, usWinDescent=0, fsType=0)
fb.setupPost()

features = """
languagesystem DFLT dflt;
languagesystem latn dflt;
@DIGITS = [d0 d1 d2 d3 d4 d5 d6 d7 d8 d9];
@ANY = [d0 d1 d2 d3 d4 d5 d6 d7 d8 d9 empty];
lookup HIDE { sub @DIGITS by empty; } HIDE;
feature calt { sub @DIGITS' lookup HIDE @ANY; } calt;
feature liga { sub @DIGITS' lookup HIDE @ANY; } liga;
"""
addOpenTypeFeaturesFromString(fb.font, features)

out = Path(__file__).resolve().parent.parent / "Shared" / "Fonts" / "SpotuBars.ttf"
out.parent.mkdir(parents=True, exist_ok=True)
fb.save(str(out))
print("wrote", out)
