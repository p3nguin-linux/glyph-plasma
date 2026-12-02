#!/usr/bin/env bash
# Q
DATA="${XDG_DATA_HOME:-$HOME/.local/share}"
rm -rf "$DATA/plasma/desktoptheme/glyph" "$DATA/plasma/look-and-feel/org.glyph.desktop" "$DATA/plasma/wallpapers/org.glyph.wallpaper" \
       "$DATA"/plasma/plasmoids/org.glyph.* "$DATA/fonts/glyph" "$DATA/glyph" \
       "$DATA"/color-schemes/Glyph*.colors "$DATA"/konsole/Glyph* \
       "$DATA/aurorae/themes/Glyph" "$DATA/kwin/scripts/glyphdesktops" "$DATA/kwin/scripts/glyphdock" "$HOME/.local/bin/glyph-shortcuts" "$HOME/.local/bin/glyph-layout"
fc-cache -f >/dev/null 2>&1
command -v kwriteconfig6 >/dev/null && { kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key library org.kde.breeze; kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key theme Breeze; }
command -v kbuildsycoca6 >/dev/null && kbuildsycoca6 >/dev/null 2>&1
command -v plasma-apply-lookandfeel >/dev/null && plasma-apply-lookandfeel -a org.kde.breezedark.desktop >/dev/null 2>&1
echo "Glyph desinstalado. Respaldo de tu configuración anterior (si existe): $(ls -d "$HOME"/.glyph-backup-* 2>/dev/null | tail -1)"
