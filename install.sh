#!/usr/bin/env bash
set -u

DIR="$(cd "$(dirname "$0")" && pwd)"
SHARE="$DIR/share"
DATA="${XDG_DATA_HOME:-$HOME/.local/share}"
CONF="${XDG_CONFIG_HOME:-$HOME/.config}"
BACKUP="$HOME/.glyph-backup-$(date +%F_%H-%M-%S)"

APPLY=1 LAYOUT=1 SHORTCUTS=1 UPDATE=0 ICONS=0 SDDM=1 REMSDDM=0 DEPS=1
for a in "$@"; do
    case "$a" in
        --files-only) APPLY=0 LAYOUT=0 SHORTCUTS=0 SDDM=0 ;;
        --no-layout) LAYOUT=0 ;;
        --no-shortcuts) SHORTCUTS=0 ;;
        --update) UPDATE=1 APPLY=0 LAYOUT=0 ;;
        --icons) ICONS=1 ;;
        --no-sddm) SDDM=0 ;;
        --no-deps) DEPS=0 ;;
        --remove-sddm) REMSDDM=1 ;;
        --restore-lock) RESTORELOCK=1 ;;
        --restore-osd) RESTOREOSD=1 ;;
        -h|--help) sed -n '2,12p' "$0"; exit 0 ;;
        *) echo "opción desconocida: $a"; exit 1 ;;
    esac
done

say() { printf '\e[38;2;215;25;33m●\e[0m %s\n' "$*"; }
warn() { printf '\e[33m!\e[0m %s\n' "$*"; }
[ "$EUID" -eq 0 ] && { echo "no ejecutar como root"; exit 1; }

if command -v plasmashell >/dev/null; then
    ver=$(plasmashell --version 2>/dev/null | grep -oE '[0-9]+' | head -1)
    [ "${ver:-0}" -ge 6 ] || { echo "Glyph necesita Plasma 6"; exit 1; }
else
    warn "no encuentro plasmashell"
fi
KW=$(command -v kwriteconfig6 || true)
QD=$(command -v qdbus6 || command -v qdbus-qt6 || command -v qdbus || true)

backup() {
    [ -e "$1" ] || return 0
    mkdir -p "$BACKUP"
    cp -a "$1" "$BACKUP/" 2>/dev/null
}

icons_setup() {
    local found=""
    if [ -d "$SHARE/icons/Papirus-Dark" ]; then
        say "copiando Papirus"
        mkdir -p "$DATA/icons"
        for t in Papirus-Dark Papirus; do [ -d "$SHARE/icons/$t" ] && cp -a "$SHARE/icons/$t" "$DATA/icons/"; done
        gtk-update-icon-cache -q -f "$DATA/icons/Papirus-Dark" 2>/dev/null
    fi
    for t in Papirus-Dark Papirus; do
        for base in "$DATA/icons" "$HOME/.icons" /usr/share/icons /usr/local/share/icons; do
            [ -d "$base/$t" ] && { found=$t; break 2; }
        done
    done
    if [ -z "$found" ] && [ "$ICONS" -eq 1 ]; then
        say "descargando Papirus..."
        tmp=$(mktemp -d)
        if curl -fsSL https://github.com/PapirusDevelopmentTeam/papirus-icon-theme/archive/refs/heads/master.tar.gz | tar -xz -C "$tmp"; then
            mkdir -p "$DATA/icons"
            cp -a "$tmp"/papirus-icon-theme-master/Papirus "$tmp"/papirus-icon-theme-master/Papirus-Dark "$DATA/icons/" 2>/dev/null && found=Papirus-Dark
        else
            warn "no pude descargar Papirus"
        fi
        rm -rf "$tmp"
    fi
    if [ -n "$found" ]; then
        say "iconos: $found"
        [ -n "$KW" ] && "$KW" --file kdeglobals --group Icons --key Theme "$found"
    else
        warn "faltan los iconos Papirus"
    fi
}

decoration_apply() {
    [ -n "$KW" ] || return 0
    say "decoración de ventanas Glyph"
    "$KW" --file kwinrc --group org.kde.kdecoration2 --key library org.kde.kwin.aurorae
    "$KW" --file kwinrc --group org.kde.kdecoration2 --key theme __aurorae__svg__Glyph
    "$KW" --file kdeglobals --group WM --key activeFont "Space Mono,9,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
    "$KW" --file kdeglobals --group WM --key inactiveFont "Space Mono,9,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
    [ -n "$QD" ] && "$QD" org.kde.KWin /KWin reconfigure >/dev/null 2>&1
}

restart_shell() {
    if systemctl --user list-unit-files plasma-plasmashell.service >/dev/null 2>&1 \
       && systemctl --user is-enabled plasma-plasmashell.service >/dev/null 2>&1; then
        systemctl --user restart plasma-plasmashell.service
    else
        kquitapp6 plasmashell >/dev/null 2>&1
        sleep 2
        (setsid nohup plasmashell >/dev/null 2>&1 &)
    fi
}

deps_install() {
    [ "$DEPS" -eq 1 ] || return 0
    local need=0
    command -v kdialog >/dev/null || need=1
    command -v pkexec  >/dev/null || need=1
    [ "$need" -eq 0 ] && return 0
    command -v sudo >/dev/null || { warn "faltan kdialog y pkexec"; return 0; }
    say "instalando dependencias"
    if   command -v pacman  >/dev/null; then sudo pacman -S --needed --noconfirm kdialog polkit
    elif command -v apt-get >/dev/null; then sudo apt-get update -qq; sudo apt-get install -y kdialog pkexec || sudo apt-get install -y kdialog policykit-1
    elif command -v dnf     >/dev/null; then sudo dnf install -y kdialog polkit
    elif command -v zypper  >/dev/null; then sudo zypper --non-interactive install kdialog polkit
    elif command -v xbps-install >/dev/null; then sudo xbps-install -y kdialog polkit
    else warn "gestor de paquetes no reconocido"; return 0
    fi
    command -v kdialog >/dev/null && say "dependencias listas" || warn "no pude instalar kdialog"
}

sddm_install() {
    [ "$SDDM" -eq 1 ] || return 0
    [ -d "$SHARE/sddm/themes/glyph" ] || return 0
    command -v sudo >/dev/null || { warn "sin sudo"; return 0; }
    say "tema de inicio de sesion"
    skeep=$(mktemp -d)
    for f in login-bg theme.conf.user; do [ -f "/usr/share/sddm/themes/glyph/$f" ] && cp -f "/usr/share/sddm/themes/glyph/$f" "$skeep/" 2>/dev/null; done
    if sudo rm -rf /usr/share/sddm/themes/glyph /etc/sddm.conf.d/10-glyph.conf \
       && sudo mkdir -p /usr/share/sddm/themes/glyph /etc/sddm.conf.d \
       && sudo cp -a "$SHARE/sddm/themes/glyph/." /usr/share/sddm/themes/glyph/ \
       && sudo chmod -R a+rX /usr/share/sddm/themes/glyph \
       && printf '[Theme]\nCurrent=glyph\n' | sudo tee /etc/sddm.conf.d/zz-glyph.conf >/dev/null; then
        for f in login-bg theme.conf.user; do [ -f "$skeep/$f" ] && sudo cp -f "$skeep/$f" "/usr/share/sddm/themes/glyph/$f"; done
        sudo chmod -R a+rX /usr/share/sddm/themes/glyph
        rm -rf "$skeep"
        command -v sddm-greeter-qt6 >/dev/null && echo "QTVersion=6" | sudo tee -a /usr/share/sddm/themes/glyph/metadata.desktop >/dev/null
        for f in /etc/sddm.conf /etc/sddm.conf.d/*.conf; do
            [ -f "$f" ] && [ "$f" != /etc/sddm.conf.d/zz-glyph.conf ] && grep -q '^Current=' "$f" 2>/dev/null \
                && sudo sed -i 's/^Current=.*/Current=glyph/' "$f"
        done
        say "SDDM listo"
    else
        warn "error en SDDM"
    fi
}
sddm_remove() {
    sudo rm -rf /usr/share/sddm/themes/glyph /etc/sddm.conf.d/10-glyph.conf /etc/sddm.conf.d/zz-glyph.conf && say "tema de SDDM quitado"
}

colors_apply() {
    command -v plasma-apply-colorscheme >/dev/null || return 0
    plasma-apply-colorscheme BreezeDark >/dev/null 2>&1
    plasma-apply-colorscheme Glyph >/dev/null 2>&1 && say "colores Glyph recargados"
}

lock_apply() {
    [ -n "$KW" ] || return 0
    say "bloqueo y avisos"
    "$KW" --file kdeglobals --group KDE --key LookAndFeelPackage org.glyph.desktop
    "$KW" --file kscreenlockerrc --group Daemon --key LockOnResume true
    "$KW" --file kscreenlockerrc --group Greeter --key Theme org.glyph.desktop
}
gtk_dark() {
    [ -n "$KW" ] || return 0
    for v in 3.0 4.0; do
        mkdir -p "$CONF/gtk-$v"
        "$KW" --file "$CONF/gtk-$v/settings.ini" --group Settings --key gtk-application-prefer-dark-theme true
    done
}

SHL=/usr/share/plasma/shells/org.kde.plasma.desktop/contents/lockscreen
lock_greeter() {
    local g
    for g in /usr/libexec/kscreenlocker_greet /usr/lib/kscreenlocker_greet /usr/lib64/kscreenlocker_greet /usr/lib/x86_64-linux-gnu/libexec/kscreenlocker_greet; do
        [ -x "$g" ] && { echo "$g"; return; }
    done
    find /usr -name kscreenlocker_greet -type f 2>/dev/null | head -1
}
lock_shell() {
    [ -d "$SHL" ] || { warn "no encuentro $SHL"; return 0; }
    command -v sudo >/dev/null || { warn "sin sudo"; return 0; }
    local SL="$DATA/plasma/look-and-feel/org.glyph.desktop/contents/lockscreen" GL="$DATA/glyph/lock" FB="$HOME/.glyph-backup-lock" f
    mkdir -p "$GL" "$FB"
    cp -f "$SHARE"/glyph/lock/*.qml "$GL/"
    say "pantalla de bloqueo"
    if ! grep -q glyph-lock-loader "$SHL/LockScreenUi.qml" 2>/dev/null; then
        cp -f "$SHL/LockScreenUi.qml" "$FB/LockScreenUi.qml"
        sudo cp -f "$SHL/LockScreenUi.qml" "$SHL/LockScreenUiOriginal.qml" || { warn "no pude guardar el original"; return 0; }
    fi
    [ -f "$SHL/LockScreenUiOriginal.qml" ] || { warn "falta el original de respaldo"; return 0; }
    for f in LockScreenUi.qml GlyphLockUi.qml GlyphLockUi2.qml DotNum.qml DotWall.qml; do sudo cp -f "$GL/$f" "$SHL/$f"; done
    [ -f "$SL/LoginConfig.qml" ] || cp -f "$SHARE/plasma/look-and-feel/org.glyph.desktop/contents/lockscreen/LoginConfig.qml" "$SL/LoginConfig.qml"
    for f in LoginConfig.qml login-bg; do
        sudo rm -f "$SHL/$f"
        [ -e "$SL/$f" ] && sudo ln -s "$SL/$f" "$SHL/$f"
    done
    sudo chmod -R a+rX "$SHL"
    if command -v pacman >/dev/null; then
        sudo mkdir -p /etc/pacman.d/hooks
        sudo tee /usr/local/bin/glyph-lock-apply >/dev/null <<APPLY
#!/bin/sh
grep -q glyph-lock-loader "$SHL/LockScreenUi.qml" && exit 0
cp -f "$SHL/LockScreenUi.qml" "$SHL/LockScreenUiOriginal.qml"
for f in LockScreenUi GlyphLockUi GlyphLockUi2 DotNum DotWall; do cp -f "$GL/\$f.qml" "$SHL/\$f.qml"; done
APPLY
        sudo chmod +x /usr/local/bin/glyph-lock-apply
        sudo tee /etc/pacman.d/hooks/glyph-lock.hook >/dev/null <<HOOK
[Trigger]
Operation = Install
Operation = Upgrade
Type = Path
Target = usr/share/plasma/shells/org.kde.plasma.desktop/contents/lockscreen/*

[Action]
Description = Glyph: reponiendo la pantalla de bloqueo
When = PostTransaction
Exec = /usr/local/bin/glyph-lock-apply
HOOK
    fi
}
lock_verify() {
    local G LOG="$HOME/glyph-lock-log.txt"
    G=$(lock_greeter); [ -n "$G" ] || { warn "no encuentro kscreenlocker_greet"; return 0; }
    say "comprobando bloqueo"
    timeout 8 "$G" --testing > "$LOG" 2>&1
    if grep -q "glyph-lock: cargado" "$LOG"; then
        say "bloqueo activo"
    elif grep -q "glyph-lock: GlyphLockUi.qml falló" "$LOG"; then
        warn "error en el bloqueo, ver ~/glyph-lock-log.txt"
        grep -i -E "GlyphLockUi|DotNum|DotWall|LoginConfig|error" "$LOG" | head -10
    else
        warn "bloqueo sin confirmar, ver ~/glyph-lock-log.txt"
    fi
}
lock_restore() {
    local FB="$HOME/.glyph-backup-lock" f
    [ -f "$SHL/LockScreenUiOriginal.qml" ] || { echo "no hay original que restaurar"; return 0; }
    sudo cp -f "$SHL/LockScreenUiOriginal.qml" "$SHL/LockScreenUi.qml"
    for f in LockScreenUiOriginal.qml GlyphLockUi.qml GlyphLockUi2.qml DotNum.qml DotWall.qml LoginConfig.qml login-bg; do sudo rm -f "$SHL/$f"; done
    sudo rm -f /etc/pacman.d/hooks/glyph-lock.hook /usr/local/bin/glyph-lock-apply
    say "bloqueo restaurado"
}

osd_stop() {
    local R="${XDG_RUNTIME_DIR:-/tmp}"
    [ -f "$R/glyph-osd.pid" ] && kill "$(cat "$R/glyph-osd.pid")" 2>/dev/null
    pkill -f "glyph/osd/glyph-osd.qml" 2>/dev/null
    pkill -f "glyph/osd/glyph-osd-host" 2>/dev/null
    pkill -f "dbus-monitor.*org.kde.osdService" 2>/dev/null
    sleep 0.5
}
osd_build() {
    local SRC="$SHARE/glyph/osd/host" GD="$DATA/glyph/osd" B LOG
    [ -f "$SRC/main.cpp" ] || return 0
    mkdir -p "$GD" "$HOME/.cache"
    LOG="$HOME/.cache/glyph-osd-build.log"
    B=$(mktemp -d)
    _osd_try() { : > "$LOG"; cmake -S "$SRC" -B "$B" -DCMAKE_BUILD_TYPE=Release >>"$LOG" 2>&1 && cmake --build "$B" -j"$(nproc 2>/dev/null || echo 2)" >>"$LOG" 2>&1 && [ -x "$B/glyph-osd-host" ]; }
    say "compilando avisos"
    if ! { command -v cmake >/dev/null && command -v g++ >/dev/null && _osd_try; }; then
        if [ "$DEPS" -eq 1 ] && command -v sudo >/dev/null; then
            say "instalando dependencias de compilacion"
            if   command -v pacman  >/dev/null; then sudo pacman -S --needed --noconfirm cmake gcc make qt6-base qt6-declarative layer-shell-qt
            elif command -v apt-get >/dev/null; then sudo apt-get update -qq; sudo apt-get install -y cmake g++ make qt6-base-dev qt6-declarative-dev liblayershellqtinterface-dev
            elif command -v dnf     >/dev/null; then sudo dnf install -y cmake gcc-c++ make qt6-qtbase-devel qt6-qtdeclarative-devel layer-shell-qt-devel
            elif command -v zypper  >/dev/null; then sudo zypper --non-interactive install cmake gcc-c++ make qt6-base-devel qt6-declarative-devel layer-shell-qt6-devel
            else warn "gestor de paquetes no reconocido"; fi
            rm -rf "$B"; B=$(mktemp -d)
            _osd_try
        fi
    fi
    if [ -x "$B/glyph-osd-host" ]; then
        cp -f "$B/glyph-osd-host" "$GD/glyph-osd-host"; chmod +x "$GD/glyph-osd-host"
        if [ -n "$KW" ]; then
            "$KW" --file kwinrc --group Script-glyphdock --key OsdLayerShell false
            "$KW" --file kwinrc --group Script-glyphdock --key ShowStockInFullscreen false
        fi
        say "avisos compilados"
    else
        rm -f "$GD/glyph-osd-host"
        if [ -n "$KW" ]; then
            "$KW" --file kwinrc --group Script-glyphdock --key OsdLayerShell false
            "$KW" --file kwinrc --group Script-glyphdock --key ShowStockInFullscreen true
        fi
        warn "error al compilar avisos, ver $LOG"
        tail -n 8 "$LOG" 2>/dev/null | sed 's/^/   /'
    fi
    rm -rf "$B"
}
osd_setup() {
    local GD="$DATA/glyph/osd"
    mkdir -p "$GD" "$HOME/.local/bin" "$HOME/.config/autostart"
    cp -f "$SHARE/glyph/osd/glyph-osd.qml" "$GD/glyph-osd.qml"
    osd_build
    cp -f "$DIR/bin/glyph-osd-daemon" "$HOME/.local/bin/glyph-osd-daemon"; chmod +x "$HOME/.local/bin/glyph-osd-daemon"
    cat > "$HOME/.config/autostart/glyph-osd.desktop" <<OSDD
[Desktop Entry]
Type=Application
Name=Glyph OSD
Exec=$HOME/.local/bin/glyph-osd-daemon
X-KDE-autostart-phase=2
OSDD
    [ -n "$KW" ] && "$KW" --file kwinrc --group Script-glyphdock --key HideStockOsd true
    say "avisos"
    osd_stop
    (setsid -f "$HOME/.local/bin/glyph-osd-daemon" >/dev/null 2>&1 </dev/null)
    local QD; QD=$(command -v qdbus6 || command -v qdbus-qt6 || command -v qdbus)
    if [ -n "$QD" ]; then
        "$QD" org.kde.KWin /Scripting org.kde.kwin.Scripting.unloadScript glyphdock >/dev/null 2>&1
        "$QD" org.kde.KWin /Scripting org.kde.kwin.Scripting.loadScript "$DATA/kwin/scripts/glyphdock/contents/code/main.js" glyphdock >/dev/null 2>&1
        "$QD" org.kde.KWin /Scripting org.kde.kwin.Scripting.start >/dev/null 2>&1
        sleep 2
        local OF="${XDG_RUNTIME_DIR:-/tmp}/glyph-osd.json"
        if [ -f "$OF" ] && pgrep -f "glyph/osd/glyph-osd.qml" >/dev/null; then
            "$QD" org.kde.plasmashell /org/kde/osdService org.kde.osdService.volumeChanged 60 >/dev/null 2>&1
            sleep 1
            if grep -q '"seq":0,' "$OF"; then
                warn "el servicio no recibe la señal de Plasma"
            else
                say "avisos activos"
            fi
        else
            warn "el servicio de avisos no arrancó"
            [ -n "$(command -v qml6 qml qml-qt6 2>/dev/null)" ] || echo "   falta qt6-declarative"
            command -v dbus-monitor >/dev/null || echo "   falta dbus-monitor"
            QML_XHR_ALLOW_FILE_READ=1 timeout 3 "$(command -v qml6 || command -v qml)" "$GD/glyph-osd.qml" -- "$OF" 2>&1 | head -8
        fi
    fi
}
osd_restore() {
    [ -n "$KW" ] && "$KW" --file kwinrc --group Script-glyphdock --key HideStockOsd false
    osd_stop
    rm -f "$HOME/.config/autostart/glyph-osd.desktop"
    local QD; QD=$(command -v qdbus6 || command -v qdbus-qt6 || command -v qdbus)
    [ -n "$QD" ] && { "$QD" org.kde.KWin /Scripting org.kde.kwin.Scripting.unloadScript glyphdock >/dev/null 2>&1
      "$QD" org.kde.KWin /Scripting org.kde.kwin.Scripting.loadScript "$DATA/kwin/scripts/glyphdock/contents/code/main.js" glyphdock >/dev/null 2>&1
      "$QD" org.kde.KWin /Scripting org.kde.kwin.Scripting.start >/dev/null 2>&1; }
    say "avisos restaurados"
}

nerdfont_setup() {
    if fc-list 2>/dev/null | grep -qi "JetBrainsMono.*\(Nerd\|NF\)"; then say "fuente de iconos"
    else warn "falta la fuente de iconos"; fi
}

[ "${RESTOREOSD:-0}" -eq 1 ] && { osd_restore; exit 0; }
[ "${RESTORELOCK:-0}" -eq 1 ] && { lock_restore; exit 0; }
[ "$REMSDDM" -eq 1 ] && { sddm_remove; exit 0; }

deps_install

say "fuentes"
mkdir -p "$DATA/fonts/glyph"
cp -f "$SHARE"/fonts/* "$DATA/fonts/glyph/"
fc-cache -f >/dev/null 2>&1
nerdfont_setup

say "colores"
mkdir -p "$DATA/color-schemes"
cp -f "$SHARE"/color-schemes/*.colors "$DATA/color-schemes/"

say "tema"
copy_pkg() {
    rm -rf "$2"
    mkdir -p "$(dirname "$2")"
    cp -a "$1" "$2"
}
copy_pkg "$SHARE/plasma/desktoptheme/glyph" "$DATA/plasma/desktoptheme/glyph"
LKD="$DATA/plasma/look-and-feel/org.glyph.desktop/contents/lockscreen"
keep=$(mktemp -d)
for f in login-bg LoginConfig.qml; do [ -f "$LKD/$f" ] && cp -f "$LKD/$f" "$keep/"; done
copy_pkg "$SHARE/plasma/look-and-feel/org.glyph.desktop" "$DATA/plasma/look-and-feel/org.glyph.desktop"
for f in login-bg LoginConfig.qml; do [ -f "$keep/$f" ] && cp -f "$keep/$f" "$LKD/"; done
rm -rf "$keep"
copy_pkg "$SHARE/plasma/wallpapers/org.glyph.wallpaper" "$DATA/plasma/wallpapers/org.glyph.wallpaper"
mkdir -p "$HOME/Wallpapers"
for p in home launcher workspaces power clock dock quick deck clip shot island walls; do
    copy_pkg "$SHARE/plasma/plasmoids/org.glyph.$p" "$DATA/plasma/plasmoids/org.glyph.$p"
done
chmod +x "$DATA"/plasma/plasmoids/org.glyph.launcher/contents/code/*.sh "$DATA"/plasma/plasmoids/org.glyph.quick/contents/code/*.sh

say "Konsole"
mkdir -p "$DATA/konsole"
cp -f "$SHARE"/konsole/* "$DATA/konsole/"

say "herramientas"
mkdir -p "$HOME/.local/bin" "$DATA/glyph"
cp -f "$DIR/bin/glyph-shortcuts" "$HOME/.local/bin/glyph-shortcuts"
chmod +x "$HOME/.local/bin/glyph-shortcuts"
cp -f "$DIR/bin/login-configurate" "$HOME/.local/bin/login-configurate"
cp -f "$DIR/bin/wallpaper-login" "$HOME/.local/bin/wallpaper-login"
cp -f "$DIR/bin/login-configurate-apply" "$HOME/.local/bin/login-configurate-apply"
cp -f "$DIR/bin/login-configurate-classic" "$HOME/.local/bin/login-configurate-classic"
mkdir -p "$DATA/glyph/login-configurate"
cp -f "$SHARE/glyph/login-configurate/LoginConfigurate.qml" "$DATA/glyph/login-configurate/LoginConfigurate.qml"
chmod +x "$HOME/.local/bin/login-configurate" "$HOME/.local/bin/wallpaper-login" "$HOME/.local/bin/login-configurate-apply" "$HOME/.local/bin/login-configurate-classic"
rm -f "$DATA/applications/wallpaper-login.desktop"
mkdir -p "$DATA/applications"
cat > "$DATA/applications/login-configurate.desktop" <<DESK
[Desktop Entry]
Type=Application
Name=Login Configurate
GenericName=Estilo y fondo del inicio de sesion y bloqueo
Comment=Cambia el estilo (1 clasico, 2 nuevo) y el fondo del inicio de sesion (SDDM) y de la pantalla de bloqueo
Exec=$HOME/.local/bin/login-configurate
Icon=preferences-desktop-wallpaper
Terminal=false
Categories=Settings;DesktopSettings;
Keywords=wallpaper;login;lock;sddm;fondo;bloqueo;
DESK
cp -f "$DIR/bin/glyph-doctor" "$HOME/.local/bin/glyph-doctor"
cp -f "$DIR/bin/glyph-quick-test" "$HOME/.local/bin/glyph-quick-test"; chmod +x "$HOME/.local/bin/glyph-quick-test"
chmod +x "$HOME/.local/bin/glyph-doctor"
cp -f "$SHARE/layout/glyph-layout.js" "$DATA/glyph/glyph-layout.js"
cat > "$HOME/.local/bin/glyph-layout" <<EOF
#!/usr/bin/env bash
Q=\$(command -v qdbus6 || command -v qdbus-qt6 || command -v qdbus)
exec "\$Q" org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "\$(cat "$DATA/glyph/glyph-layout.js")"
EOF
chmod +x "$HOME/.local/bin/glyph-layout"

say "KWin"
copy_pkg "$SHARE/aurorae/themes/Glyph" "$DATA/aurorae/themes/Glyph"
copy_pkg "$SHARE/kwin/scripts/glyphdesktops" "$DATA/kwin/scripts/glyphdesktops"
copy_pkg "$SHARE/kwin/scripts/glyphdock" "$DATA/kwin/scripts/glyphdock"
if [ -n "$KW" ]; then
    "$KW" --file kwinrc --group Plugins --key glyphdesktopsEnabled true
    "$KW" --file kwinrc --group Plugins --key glyphdockEnabled true
    [ -n "$QD" ] && "$QD" org.kde.KWin /KWin reconfigure >/dev/null 2>&1
fi

command -v kbuildsycoca6 >/dev/null && kbuildsycoca6 >/dev/null 2>&1

if [ "$UPDATE" -eq 1 ]; then
    icons_setup
    decoration_apply
    colors_apply
    lock_apply
    lock_shell
    lock_verify
    osd_setup
    gtk_dark
    sddm_install
    [ "$SHORTCUTS" -eq 1 ] && "$HOME/.local/bin/glyph-shortcuts" apply
    say "reiniciando plasmashell"
    restart_shell
    sleep 6
    if [ -n "$QD" ]; then
        say "reconstruyendo panel"
        for f in plasma-org.kde.plasma.desktop-appletsrc; do backup "$CONF/$f"; done
        "$HOME/.local/bin/glyph-layout"
    fi
    say "actualizado"
    exit 0
fi

[ "$APPLY" -eq 1 ] || { say "archivos instalados"; exit 0; }

[ -n "$KW" ] || { warn "falta kwriteconfig6"; exit 0; }

say "copia en $BACKUP"
for f in kdeglobals plasmarc kwinrc kglobalshortcutsrc konsolerc plasma-org.kde.plasma.desktop-appletsrc; do backup "$CONF/$f"; done

say "tema global"
if command -v plasma-apply-lookandfeel >/dev/null; then plasma-apply-lookandfeel -a org.glyph.desktop >/dev/null 2>&1; fi
command -v plasma-apply-colorscheme >/dev/null && plasma-apply-colorscheme Glyph >/dev/null 2>&1
command -v plasma-apply-desktoptheme >/dev/null && plasma-apply-desktoptheme glyph >/dev/null 2>&1
"$KW" --file kdeglobals --group General --key font "Space Grotesk,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
"$KW" --file kdeglobals --group General --key fixed "Space Mono,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
"$KW" --file konsolerc --group "Desktop Entry" --key DefaultProfile Glyph.profile
icons_setup
decoration_apply
lock_apply
lock_shell
lock_verify
osd_setup
gtk_dark
sddm_install

if [ "$SHORTCUTS" -eq 1 ]; then
    say "atajos"
    "$HOME/.local/bin/glyph-shortcuts" apply
fi

if [ "$LAYOUT" -eq 1 ]; then
    say "panel"
    [ -n "$QD" ] && "$HOME/.local/bin/glyph-layout" || warn "no encuentro qdbus6"
fi

echo
say "listo"
echo "  - deshacer:  ./uninstall.sh"
echo "  - atajos:    glyph-shortcuts list"
