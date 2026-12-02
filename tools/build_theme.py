#!/usr/bin/env python3
"""Genera color schemes, Plasma Style (SVG) y esquema de Konsole de Glyph.
Solo usa la biblioteca estándar. Ejecutar desde la raíz del proyecto: python3 tools/build_theme.py"""
import os, json

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SHARE = os.path.join(ROOT, "share")

def rgb(h): h = h.lstrip("#"); return ",".join(str(int(h[i:i+2], 16)) for i in (0, 2, 4))

# P
DARK  = dict(bg="#000000", s1="#0E0E0E", s2="#1A1A1A", s3="#2A2A2A", mute="#4A4A4A", grey="#8C8C8C", fg="#F2F2F2", ink="#000000")
LIGHT = dict(bg="#E9E9E9", s1="#FFFFFF", s2="#F1F1F1", s3="#D9D9D9", mute="#B8B8B8", grey="#6E6E6E", fg="#0B0B0B", ink="#FFFFFF")
RED, GREEN, YELLOW, BLUE, PURPLE = "#D71921", "#9BB59A", "#D9C38A", "#8EA3C2", "#B79BC2"
ANSI = ["#0E0E0E", "#D71921", "#9BB59A", "#D9C38A", "#8EA3C2", "#B79BC2", "#8FB8B8", "#C9C9C9",
        "#4A4A4A", "#F0434B", "#B5CCB4", "#E8D6A8", "#AABBD4", "#CDB6D6", "#ABCDCD", "#F2F2F2"]

def colors_file(name, p, light):
    def sec(title, bg, alt, fg, inactive, active=None):
        active = active or fg
        return f"""[Colors:{title}]
BackgroundAlternate={rgb(alt)}
BackgroundNormal={rgb(bg)}
DecorationFocus={rgb(p['fg'])}
DecorationHover={rgb(p['grey'])}
ForegroundActive={rgb(active)}
ForegroundInactive={rgb(inactive)}
ForegroundLink={rgb(p['fg'])}
ForegroundNegative={rgb(RED)}
ForegroundNeutral={rgb(YELLOW)}
ForegroundNormal={rgb(fg)}
ForegroundPositive={rgb(GREEN)}
ForegroundVisited={rgb(p['grey'])}
"""
    out = ""
    out += """[ColorEffects:Disabled]
Color=56,56,56
ColorAmount=0
ColorEffect=0
ContrastAmount=0.65
ContrastEffect=1
IntensityAmount=0.1
IntensityEffect=2

[ColorEffects:Inactive]
ChangeSelectionColor=true
Color=112,111,110
ColorAmount=0.025
ColorEffect=2
ContrastAmount=0.1
ContrastEffect=2
Enable=false
IntensityAmount=0
IntensityEffect=0

"""
    out += sec("Button", p["s2"], p["s3"], p["fg"], p["grey"]) + "\n"
    out += sec("Complementary", p["s1"], p["s2"], p["fg"], p["grey"]) + "\n"
    out += sec("Header", p["s1"], p["s2"], p["fg"], p["grey"]) + "\n"
    out += f"""[Colors:Header][Inactive]
BackgroundAlternate={rgb(p['s2'])}
BackgroundNormal={rgb(p['s1'])}
DecorationFocus={rgb(p['fg'])}
DecorationHover={rgb(p['grey'])}
ForegroundActive={rgb(p['fg'])}
ForegroundInactive={rgb(p['mute'])}
ForegroundLink={rgb(p['fg'])}
ForegroundNegative={rgb(RED)}
ForegroundNeutral={rgb(YELLOW)}
ForegroundNormal={rgb(p['grey'])}
ForegroundPositive={rgb(GREEN)}
ForegroundVisited={rgb(p['grey'])}

"""
    out += f"""[Colors:Selection]
BackgroundAlternate={rgb(p['grey'])}
BackgroundNormal={rgb(p['fg'])}
DecorationFocus={rgb(p['fg'])}
DecorationHover={rgb(p['grey'])}
ForegroundActive={rgb(p['ink'])}
ForegroundInactive={rgb(p['s3'] if not light else p['grey'])}
ForegroundLink={rgb(p['ink'])}
ForegroundNegative={rgb(RED)}
ForegroundNeutral={rgb(p['s3'])}
ForegroundNormal={rgb(p['ink'])}
ForegroundPositive={rgb(p['s3'])}
ForegroundVisited={rgb(p['ink'])}

"""
    out += sec("Tooltip", p["s2"], p["s3"], p["fg"], p["grey"]) + "\n"
    out += sec("View", p["bg"], p["s2"], p["fg"], p["grey"]) + "\n"
    out += sec("Window", p["s1"], p["s2"], p["fg"], p["grey"]) + "\n"
    out += f"""[General]
ColorScheme={name}
Name={name}
shadeSortColumn=true

[KDE]
contrast=4

[WM]
activeBackground={rgb(p['s1'])}
activeBlend={rgb(p['fg'])}
activeForeground={rgb(p['fg'])}
inactiveBackground={rgb(p['bg'])}
inactiveBlend={rgb(p['mute'])}
inactiveForeground={rgb(p['grey'])}
"""
    return out

os.makedirs(f"{SHARE}/color-schemes", exist_ok=True)
open(f"{SHARE}/color-schemes/Glyph.colors", "w").write(colors_file("Glyph", DARK, False))
open(f"{SHARE}/color-schemes/GlyphLight.colors", "w").write(colors_file("GlyphLight", LIGHT, True))

# P
def ninepatch(R, prefix="", oy=0, margin=None, border_op=0.12):
    m = margin if margin is not None else R
    S = 3 * R
    def y(v): return v + oy
    r = R - 0.5
    P = prefix
    s = f'''
  <g id="{P}group">
  <rect id="{P}center" x="{R}" y="{y(R)}" width="{R}" height="{R}" class="ColorScheme-Background" style="fill:currentColor"/>
  <rect id="{P}top" x="{R}" y="{y(0)}" width="{R}" height="{R}" class="ColorScheme-Background" style="fill:currentColor"/>
  <rect x="{R}" y="{y(0)}" width="{R}" height="1" class="ColorScheme-Text" style="fill:currentColor;fill-opacity:{border_op}"/>
  <rect id="{P}bottom" x="{R}" y="{y(2*R)}" width="{R}" height="{R}" class="ColorScheme-Background" style="fill:currentColor"/>
  <rect x="{R}" y="{y(S-1)}" width="{R}" height="1" class="ColorScheme-Text" style="fill:currentColor;fill-opacity:{border_op}"/>
  <rect id="{P}left" x="0" y="{y(R)}" width="{R}" height="{R}" class="ColorScheme-Background" style="fill:currentColor"/>
  <rect x="0" y="{y(R)}" width="1" height="{R}" class="ColorScheme-Text" style="fill:currentColor;fill-opacity:{border_op}"/>
  <rect id="{P}right" x="{2*R}" y="{y(R)}" width="{R}" height="{R}" class="ColorScheme-Background" style="fill:currentColor"/>
  <rect x="{S-1}" y="{y(R)}" width="1" height="{R}" class="ColorScheme-Text" style="fill:currentColor;fill-opacity:{border_op}"/>
  <g id="{P}topleft">
    <path d="M {R},{y(0)} A {R},{R} 0 0 0 0,{y(R)} L {R},{y(R)} Z" class="ColorScheme-Background" style="fill:currentColor"/>
    <path d="M {R},{y(0.5)} A {r},{r} 0 0 0 0.5,{y(R)}" class="ColorScheme-Text" style="fill:none;stroke:currentColor;stroke-width:1;stroke-opacity:{border_op}"/>
  </g>
  <g id="{P}topright">
    <path d="M {2*R},{y(0)} A {R},{R} 0 0 1 {S},{y(R)} L {2*R},{y(R)} Z" class="ColorScheme-Background" style="fill:currentColor"/>
    <path d="M {2*R},{y(0.5)} A {r},{r} 0 0 1 {S-0.5},{y(R)}" class="ColorScheme-Text" style="fill:none;stroke:currentColor;stroke-width:1;stroke-opacity:{border_op}"/>
  </g>
  <g id="{P}bottomleft">
    <path d="M 0,{y(2*R)} A {R},{R} 0 0 0 {R},{y(S)} L {R},{y(2*R)} Z" class="ColorScheme-Background" style="fill:currentColor"/>
    <path d="M 0.5,{y(2*R)} A {r},{r} 0 0 0 {R},{y(S-0.5)}" class="ColorScheme-Text" style="fill:none;stroke:currentColor;stroke-width:1;stroke-opacity:{border_op}"/>
  </g>
  <g id="{P}bottomright">
    <path d="M {S},{y(2*R)} A {R},{R} 0 0 1 {2*R},{y(S)} L {2*R},{y(2*R)} Z" class="ColorScheme-Background" style="fill:currentColor"/>
    <path d="M {S-0.5},{y(2*R)} A {r},{r} 0 0 1 {2*R},{y(S-0.5)}" class="ColorScheme-Text" style="fill:none;stroke:currentColor;stroke-width:1;stroke-opacity:{border_op}"/>
  </g>
  <rect id="{P}hint-top-margin" x="0" y="{y(0)}" width="1" height="{m}" style="fill:none"/>
  <rect id="{P}hint-bottom-margin" x="0" y="{y(0)}" width="1" height="{m}" style="fill:none"/>
  <rect id="{P}hint-left-margin" x="0" y="{y(0)}" width="{m}" height="1" style="fill:none"/>
  <rect id="{P}hint-right-margin" x="0" y="{y(0)}" width="{m}" height="1" style="fill:none"/>
  </g>'''
    return s

def svg(R, margin=None, floating_twin=False, op=0.12):
    S = 3 * R
    H = S * (2 if floating_twin else 1)
    body = ninepatch(R, "", 0, margin, op)
    if floating_twin:
        body += ninepatch(R, "floating-", S, margin, op)
    return f'''<?xml version="1.0" encoding="UTF-8"?>
<svg xmlns="http://www.w3.org/2000/svg" width="{S}" height="{H}" viewBox="0 0 {S} {H}">
  <defs>
    <style id="current-color-scheme" type="text/css">
      .ColorScheme-Background {{ color:#0e0e0e; }}
      .ColorScheme-Text {{ color:#f2f2f2; }}
    </style>
  </defs>{body}
</svg>
'''

T = f"{SHARE}/plasma/desktoptheme/glyph"
os.makedirs(f"{T}/widgets", exist_ok=True); os.makedirs(f"{T}/dialogs", exist_ok=True)
open(f"{T}/dialogs/background.svg", "w").write(svg(32, margin=14))
open(f"{T}/widgets/panel-background.svg", "w").write(svg(16, margin=4, floating_twin=True))
open(f"{T}/widgets/background.svg", "w").write(svg(40, margin=16))
open(f"{T}/widgets/tooltip.svg", "w").write(svg(12, margin=8))
json.dump({
    "KPlugin": {
        "Id": "glyph", "Name": "Glyph",
        "Description": "Negro, puntos blancos, un solo rojo. Estilo de Plasma para Glyph.",
        "Authors": [{"Name": "Glyph for Plasma (port del rice de Nebelung-cloud)"}],
        "License": "GPL-3.0-or-later", "Version": "1.0", "Website": ""
    }
}, open(f"{T}/metadata.json", "w"), indent=2, ensure_ascii=False)

# K
def konsole_scheme(name, p, light):
    ansi = ANSI[:]
    if light:
        order = [15, 1, 2, 3, 4, 5, 6, 8, 7, 9, 10, 11, 12, 13, 14, 0]
        ansi = [ANSI[i] for i in order]
    out = f"[Background]\nColor={rgb(p['s1'])}\n\n[BackgroundFaint]\nColor={rgb(p['s1'])}\n\n[BackgroundIntense]\nColor={rgb(p['s1'])}\n\n"
    out += f"[Foreground]\nColor={rgb(p['fg'])}\n\n[ForegroundFaint]\nColor={rgb(p['grey'])}\n\n[ForegroundIntense]\nColor={rgb(p['fg'])}\n\n"
    for i in range(8):
        out += f"[Color{i}]\nColor={rgb(ansi[i])}\n\n[Color{i}Faint]\nColor={rgb(ansi[i])}\n\n[Color{i}Intense]\nColor={rgb(ansi[i+8])}\n\n"
    out += f"[General]\nBlur=false\nColorRandomization=false\nDescription={name}\nOpacity=1\nWallpaper=\n"
    return out

os.makedirs(f"{SHARE}/konsole", exist_ok=True)
open(f"{SHARE}/konsole/Glyph.colorscheme", "w").write(konsole_scheme("Glyph", DARK, False))
open(f"{SHARE}/konsole/GlyphLight.colorscheme", "w").write(konsole_scheme("GlyphLight", LIGHT, True))
open(f"{SHARE}/konsole/Glyph.profile", "w").write("""[Appearance]
ColorScheme=Glyph
Font=Space Mono,11,-1,5,50,0,0,0,0,0
LineSpacing=2

[General]
Name=Glyph
Parent=FALLBACK/
TerminalMargin=26
TerminalCenter=false

[Scrolling]
ScrollBarPosition=2

[Cursor Options]
CursorShape=0
""")
print("ok")
