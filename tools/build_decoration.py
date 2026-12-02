#!/usr/bin/env python3
"""Genera la decoración de ventanas Glyph (tema Aurorae de KWin, solo SVG + texto; nada que compilar).
Estilo del rice: negro, línea fina y botones hechos de PUNTOS (la X, el cuadrado y el guion se dibujan con puntitos, como Doto).
Ejecutar desde la raíz del proyecto: python3 tools/build_decoration.py
Tamaño mediano: barra de 34 px (28 útiles), botones de 22 px, bordes de 3 px."""
import os, json

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "share", "aurorae", "themes", "Glyph")
os.makedirs(OUT, exist_ok=True)

BG, S1, S2, S3, MUTE, GREY, FG, RED = "#000000", "#0E0E0E", "#1A1A1A", "#2A2A2A", "#4A4A4A", "#8C8C8C", "#F2F2F2", "#D71921"

# M
BL = BR = BB = 3
TE_TOP, TITLE_H, TE_BOT = 3, 28, 3
TOP = TE_TOP + TITLE_H + TE_BOT
CW, CH = 10, 10
BTN = 22
PITCH, DOT = 3.0, 1.2

def decoration():
    W, H = BL + CW + BR, TOP + CH + BB
    def group(prefix, fill, line):
        xs, ys = [0, BL, BL + CW], [0, TOP, TOP + CH]
        ws, hs = [BL, CW, BR], [TOP, CH, BB]
        names = [["topleft", "top", "topright"], ["left", "center", "right"], ["bottomleft", "bottom", "bottomright"]]
        out = []
        for row in range(3):
            for col in range(3):
                x, y, w, h = xs[col], ys[row], ws[col], hs[row]
                extra = ""
                if row == 0: extra += f'<rect x="{x}" y="{y}" width="{w}" height="1" fill="{line}"/>'
                if row == 2: extra += f'<rect x="{x}" y="{y + h - 1}" width="{w}" height="1" fill="{line}"/>'
                if col == 0: extra += f'<rect x="{x}" y="{y}" width="1" height="{h}" fill="{line}"/>'
                if col == 2: extra += f'<rect x="{x + w - 1}" y="{y}" width="1" height="{h}" fill="{line}"/>'
                out.append(f'<rect id="{prefix}-{names[row][col]}" x="{x}" y="{y}" width="{w}" height="{h}" fill="{fill}"/>{extra}')
        return "\n  ".join(out)
    return f'''<?xml version="1.0" encoding="UTF-8"?>
<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H * 2}" viewBox="0 0 {W} {H * 2}">
  <g id="active-group">
  {group("decoration", S1, MUTE)}
  </g>
  <g id="inactive-group" transform="translate(0,{H})">
  {group("decoration-inactive", S1, S2)}
  </g>
</svg>
'''

# G
def ring(r0, c0, r1, c1):
    return {(r, c) for r in range(r0, r1 + 1) for c in range(c0, c1 + 1) if r in (r0, r1) or c in (c0, c1)}
GLYPHS = {
    "close":       {(0, 0), (1, 1), (2, 2), (3, 3), (4, 4), (0, 4), (1, 3), (3, 1), (4, 0)},
    "minimize":    {(2, c) for c in range(5)},
    "maximize":    ring(0, 0, 4, 4),
    "restore":     {(0, 1), (0, 2), (0, 3), (0, 4), (1, 4), (2, 4)} | ring(1, 0, 4, 3),
    "alldesktops": ring(1, 1, 3, 3) | {(2, 2)},
    "keepabove":   {(3, 0), (2, 1), (1, 2), (2, 3), (3, 4)},
    "keepbelow":   {(1, 0), (2, 1), (3, 2), (2, 3), (1, 4)},
    "help":        {(0, 1), (0, 2), (0, 3), (1, 4), (2, 3), (3, 2), (4, 2)},
}

def button(kind):
    states = ["active", "hover", "pressed", "inactive", "deactivated"]
    hover = RED if kind == "close" else FG
    spec = {
        "active":      (GREY, DOT, None),
        "hover":       (hover, DOT + 0.2, S2),
        "pressed":     (hover, DOT + 0.4, S3),
        "inactive":    (MUTE, DOT, None),
        "deactivated": (S3, DOT, None),
    }
    o = (BTN - PITCH * 4) / 2
    parts = []
    for i, st in enumerate(states):
        col, r, bg = spec[st]
        dots = "".join(f'<circle cx="{o + PITCH * c:.2f}" cy="{o + PITCH * rr:.2f}" r="{r}" fill="{col}"/>' for rr, c in sorted(GLYPHS[kind]))
        back = f'<rect x="1" y="1" width="{BTN - 2}" height="{BTN - 2}" rx="6" fill="{bg}"/>' if bg else ""
        parts.append(f'<g id="{st}-center" transform="translate({i * BTN},0)"><rect width="{BTN}" height="{BTN}" fill="#000" fill-opacity="0"/>{back}{dots}</g>')
    return f'''<?xml version="1.0" encoding="UTF-8"?>
<svg xmlns="http://www.w3.org/2000/svg" width="{BTN * len(states)}" height="{BTN}" viewBox="0 0 {BTN * len(states)} {BTN}">
  {chr(10).join("  " + p for p in parts)}
</svg>
'''

open(f"{OUT}/decoration.svg", "w").write(decoration())
for k in GLYPHS:
    open(f"{OUT}/{k}.svg", "w").write(button(k))

open(f"{OUT}/decorationrc", "w").write(f"""[General]
ActiveTextColor=242,242,242
InactiveTextColor=140,140,140
TitleAlignment=Left
TitleVerticalAlignment=Center
Animation=0

[Layout]
BorderLeft={BL}
BorderRight={BR}
BorderBottom={BB}
TitleEdgeTop={TE_TOP}
TitleEdgeBottom={TE_BOT}
TitleEdgeLeft=6
TitleEdgeRight=6
TitleBorderLeft=10
TitleBorderRight=10
TitleHeight={TITLE_H}
ButtonWidth={BTN}
ButtonHeight={BTN}
ButtonMarginTop={(TITLE_H - BTN) // 2}
ButtonSpacing=2
ExplicitButtonSpacer=6
PaddingLeft=0
PaddingRight=0
PaddingTop=0
PaddingBottom=0
""")
open(f"{OUT}/metadata.desktop", "w").write("""[Desktop Entry]
Name=Glyph
Comment=Barra de título mediana, botones hechos de puntos, negro y línea fina. Decoración de ventanas de Glyph.
X-KDE-PluginInfo-Author=Glyph for Plasma
X-KDE-PluginInfo-Name=Glyph
X-KDE-PluginInfo-Version=1.0
X-KDE-PluginInfo-License=GPL-3.0-or-later
X-KDE-PluginInfo-Category=Aurorae Window Decoration
""")
json.dump({"KPlugin": {"Id": "Glyph", "Name": "Glyph", "Description": "Decoración de ventanas de Glyph: barra mediana, botones de puntos, negro y línea fina.",
           "Authors": [{"Name": "Glyph for Plasma"}], "License": "GPL-3.0-or-later", "Version": "1.0"},
           "KPackageStructure": "Aurorae/Theme"}, open(f"{OUT}/metadata.json", "w"), indent=2, ensure_ascii=False)
print("ok", sorted(os.listdir(OUT)))
