#!/bin/sh
# B
export LC_ALL=C LANG=C LANGUAGE=C
Q=$(command -v qdbus6 || command -v qdbus-qt6 || command -v qdbus)
has() { command -v "$1" >/dev/null 2>&1; }
BR=/org/kde/Solid/PowerManagement/Actions/BrightnessControl
BI=org.kde.Solid.PowerManagement.Actions.BrightnessControl
bri_dev() { D=$($Q org.kde.ScreenBrightness /org/kde/ScreenBrightness org.kde.ScreenBrightness.DisplaysDBusNames 2>/dev/null | head -1); echo "/org/kde/ScreenBrightness/${D:-display0}"; }
btj() { timeout 5 busctl --system --json=short call org.bluez / org.freedesktop.DBus.ObjectManager GetManagedObjects 2>/dev/null </dev/null; }
saved_wifi() { nmcli -t -f NAME,TYPE connection show 2>/dev/null | awk -F: -v n="$1" '$1==n && $2=="802-11-wireless"{f=1} END{exit !f}'; }

volinfo() {
    if has wpctl; then
        v=$(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null)
        echo "vol=$(echo "$v" | awk '{printf "%d", $2*100}')"
        case "$v" in *MUTED*) echo "muted=1" ;; *) echo "muted=0" ;; esac
        wpctl get-volume @DEFAULT_AUDIO_SOURCE@ 2>/dev/null | grep -q MUTED && echo "mic=1" || echo "mic=0"
    elif has pactl; then
        echo "vol=$(pactl get-sink-volume @DEFAULT_SINK@ 2>/dev/null | grep -o '[0-9]*%' | head -1 | tr -d %)"
        pactl get-sink-mute @DEFAULT_SINK@ 2>/dev/null | grep -q yes && echo "muted=1" || echo "muted=0"
        pactl get-source-mute @DEFAULT_SOURCE@ 2>/dev/null | grep -q yes && echo "mic=1" || echo "mic=0"
    fi
}
briinfo() {
    briv=""; brip=""; brimax=""; b=""
    if [ -n "$Q" ]; then
        BC="${XDG_RUNTIME_DIR:-/tmp}/glyph-bri"; d=""; max=""; cur=""
        [ -r "$BC" ] && IFS='|' read -r d max < "$BC"
        [ -n "$d" ] && cur=$($Q org.kde.ScreenBrightness "$d" org.kde.ScreenBrightness.Display.Brightness 2>/dev/null)
        if [ -z "$d" ] || [ -z "$cur" ]; then
            d=$(bri_dev)
            cur=$($Q org.kde.ScreenBrightness "$d" org.kde.ScreenBrightness.Display.Brightness 2>/dev/null)
            max=$($Q org.kde.ScreenBrightness "$d" org.kde.ScreenBrightness.Display.MaxBrightness 2>/dev/null)
            [ -n "$cur" ] && [ "${max:-0}" -gt 0 ] 2>/dev/null && echo "$d|$max" > "$BC"
        fi
        if [ -n "$cur" ] && [ "${max:-0}" -gt 0 ] 2>/dev/null; then briv=kde; brip=$d; brimax=$max; b=$((cur * 100 / max))
        else
            cur=$($Q org.kde.Solid.PowerManagement $BR $BI.brightness 2>/dev/null)
            max=$($Q org.kde.Solid.PowerManagement $BR $BI.brightnessMax 2>/dev/null)
            if [ -n "$cur" ] && [ "${max:-0}" -gt 0 ] 2>/dev/null; then briv=pm; brimax=$max; b=$((cur * 100 / max)); fi
        fi
    fi
    if [ -z "$briv" ] && has brightnessctl; then b=$(brightnessctl -m 2>/dev/null | cut -d, -f4 | tr -d %); [ -n "$b" ] && briv=ctl; fi
    echo "bri=$b"; echo "briv=$briv"; echo "brip=$brip"; echo "brimax=$brimax"; echo "qd=$Q"
}

profinfo() {
    pp=$(timeout 3 busctl --system get-property net.hadess.PowerProfiles /net/hadess/PowerProfiles net.hadess.PowerProfiles ActiveProfile 2>/dev/null </dev/null)
    [ -n "$pp" ] || pp=$(timeout 3 busctl --system get-property org.freedesktop.UPower.PowerProfiles /org/freedesktop/UPower/PowerProfiles org.freedesktop.UPower.PowerProfiles ActiveProfile 2>/dev/null </dev/null)
    pp=${pp#s \"}; pp=${pp%\"}
    [ -n "$pp" ] || pp=$(powerprofilesctl get 2>/dev/null)
    echo "profile=$pp"
    echo "profiles=$(timeout 3 powerprofilesctl list 2>/dev/null </dev/null | sed -n 's/^[ *]*\([a-z-]*\):$/\1/p' | tr '\n' ',')"
}

case "$1" in
icon)
    echo "wifi=$(nmcli -t radio wifi 2>/dev/null)"
    nmcli -t -f TYPE,STATE device 2>/dev/null | grep -q '^wifi:connected' && echo "conn=1" || echo "conn=0"
    profinfo
    ;;
pollfast) volinfo; briinfo ;;
poll)
    echo "wifi=$(nmcli -t radio wifi 2>/dev/null)"
    if nmcli -t -f TYPE,STATE device 2>/dev/null | grep -q '^wifi:connected'; then
        echo "conn=1"
    echo "net=$(nmcli -t -f ACTIVE,SSID dev wifi list --rescan no 2>/dev/null | grep '^yes' | head -1 | cut -d: -f2- | sed 's/\\:/:/g')"
    else
        echo "conn=0"; echo "net="
    fi
    echo "btj=$(btj)"
    volinfo
    briinfo
    nc=$(awk '/^\[/{g=($0=="[NightColor]")} g&&/^Active=/{a=substr($0,8)} g&&/^NightTemperature=/{t=substr($0,18)} END{gsub(/[ \t\r]+$/,"",a); gsub(/[ \t\r]+$/,"",t); print a "|" t}' "${XDG_CONFIG_HOME:-$HOME/.config}/kwinrc" 2>/dev/null)
    n1=${nc%%|*}; n2=${nc#*|}
    [ -n "$n1" ] || n1=$(kreadconfig6 --file kwinrc --group NightColor --key Active 2>/dev/null)
    [ -n "$n2" ] || n2=$(kreadconfig6 --file kwinrc --group NightColor --key NightTemperature 2>/dev/null)
    echo "night=$n1"; echo "ntemp=$n2"
    pgrep -f 'why=glyph-caffein[e]' >/dev/null && echo "caffeine=1" || echo "caffeine=0"
    nmcli -t -f TYPE connection show --active 2>/dev/null | grep -qE '^(vpn|wireguard)' && echo "vpn=1" || echo "vpn=0"
    [ -f "${XDG_RUNTIME_DIR:-/tmp}/glyph-game" ] && echo "game=1" || echo "game=0"
    profinfo
    ;;
wifilist)
    RT="${XDG_RUNTIME_DIR:-/tmp}"
    if [ -z "$(find "$RT/glyph-wifi-scan" -mmin -0.33 2>/dev/null)" ]; then
        : > "$RT/glyph-wifi-scan"
        nmcli dev wifi rescan >/dev/null 2>&1 &
    fi
    if [ -z "$(find "$RT/glyph-wifi-psk" -mmin -0.5 2>/dev/null)" ]; then
        nmcli -t -f NAME,TYPE connection show 2>/dev/null | awk -F: '$2=="802-11-wireless"{print $1}' | while read -r n; do
            p=$(nmcli -s -g 802-11-wireless-security.psk connection show id "$n" 2>/dev/null </dev/null)
            [ -n "$p" ] && echo "S|$n|1" || echo "S|$n|0"
        done > "$RT/glyph-wifi-psk.tmp"
        mv -f "$RT/glyph-wifi-psk.tmp" "$RT/glyph-wifi-psk"
    fi
    cat "$RT/glyph-wifi-psk" 2>/dev/null
    nmcli -t -f IN-USE,SIGNAL,SECURITY,SSID dev wifi list --rescan no 2>/dev/null | awk 'NF'
    ;;
btscan) (timeout 12 bluetoothctl --timeout 10 scan on </dev/null >/dev/null 2>&1 &) ;;
btlist) btj ;;
vpnlist)
    nmcli -t -f NAME,TYPE,DEVICE connection show 2>/dev/null | grep -E ':(vpn|wireguard):' | sed -E 's/^(.*):(vpn|wireguard):(.*)$/\1|\2|\3/'
    ;;
wifi)   nmcli radio wifi "$2" ;;
bt)
    [ "$2" = on ] && rfkill unblock bluetooth 2>/dev/null
    timeout 8 busctl --system set-property org.bluez "${3:-/org/bluez/hci0}" org.bluez.Adapter1 Powered b "$([ "$2" = on ] && echo true || echo false)" >/dev/null 2>&1 </dev/null ;;
btconn)
    timeout 25 busctl --system call org.bluez "$3" org.bluez.Device1 "$2" >/dev/null 2>&1 </dev/null && echo ok || echo fail ;;
btpair)
    timeout 40 busctl --system call org.bluez "$2" org.bluez.Device1 Pair >/dev/null 2>&1 </dev/null
    timeout 5 busctl --system set-property org.bluez "$2" org.bluez.Device1 Trusted b true >/dev/null 2>&1 </dev/null
    timeout 25 busctl --system call org.bluez "$2" org.bluez.Device1 Connect >/dev/null 2>&1 </dev/null && echo ok || echo fail ;;
btremove) timeout 8 busctl --system call org.bluez "${3:-/org/bluez/hci0}" org.bluez.Adapter1 RemoveDevice o "$2" >/dev/null 2>&1 </dev/null ;;
connect)
    rm -f "${XDG_RUNTIME_DIR:-/tmp}/glyph-wifi-psk"
    if [ -z "$3" ]; then
        if saved_wifi "$2"; then out=$(nmcli --wait 15 connection up id "$2" 2>&1) && echo ok || echo "$out"
        else out=$(nmcli --wait 20 device wifi connect "$2" 2>&1) && echo ok || echo "$out"; fi
    elif saved_wifi "$2"; then
        nmcli connection modify id "$2" wifi-sec.psk "$3" wifi-sec.psk-flags 0 >/dev/null 2>&1
        out=$(nmcli --wait 20 connection up id "$2" 2>&1) && echo ok || echo "$out"
    else
        out=$(nmcli --wait 25 device wifi connect "$2" password "$3" 2>&1) && echo ok || { nmcli connection delete id "$2" >/dev/null 2>&1; echo "$out"; }
    fi
    ;;
disconnect) nmcli connection down id "$2" >/dev/null 2>&1 ;;
forget)     rm -f "${XDG_RUNTIME_DIR:-/tmp}/glyph-wifi-psk"; nmcli connection delete id "$2" >/dev/null 2>&1 ;;
vpnimport)
    f="$2"; case "$f" in "~"*) f="$HOME${f#\~}" ;; esac
    [ -f "$f" ] || { echo "file not found"; exit 0; }
    case "$f" in *.ovpn) t=openvpn ;; *) t=wireguard ;; esac
    out=$(nmcli connection import type $t file "$f" 2>&1 </dev/null) && echo ok || echo "$out" ;;
vpnup)   nmcli --wait 20 connection up id "$2" >/dev/null 2>&1 ;;
vpndown) nmcli -t -f NAME,TYPE connection show --active 2>/dev/null | grep -E ':(vpn|wireguard)$' | sed 's/:[^:]*$//' | while read -r n; do nmcli connection down id "$n" >/dev/null 2>&1; done ;;
mute)  if has wpctl; then wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle; else pactl set-sink-mute @DEFAULT_SINK@ toggle; fi ;;
mic)   if has wpctl; then wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle; else pactl set-source-mute @DEFAULT_SOURCE@ toggle; fi ;;
night)
    if [ "$2" = on ]; then
        kwriteconfig6 --file kwinrc --group NightColor --key Active true
        kwriteconfig6 --file kwinrc --group NightColor --key Mode Constant
    else kwriteconfig6 --file kwinrc --group NightColor --key Active false; fi
    $Q org.kde.KWin /KWin reconfigure >/dev/null 2>&1
    ;;
nighttemp)
    kwriteconfig6 --file kwinrc --group NightColor --key NightTemperature "$2"
    kwriteconfig6 --file kwinrc --group NightColor --key Active true
    kwriteconfig6 --file kwinrc --group NightColor --key Mode Constant
    $Q org.kde.KWin /KWin reconfigure >/dev/null 2>&1
    ;;
caffeine)
    if pgrep -f 'why=glyph-caffein[e]' >/dev/null; then pkill -f 'why=glyph-caffein[e]'
    else setsid -f systemd-inhibit --what=idle:sleep --who=Glyph --why=glyph-caffeine sleep infinity >/dev/null 2>&1; fi
    ;;
air)
    if [ "$2" = on ]; then nmcli radio all off; timeout 8 busctl --system set-property org.bluez /org/bluez/hci0 org.bluez.Adapter1 Powered b false >/dev/null 2>&1 </dev/null; rfkill block bluetooth 2>/dev/null
    else rfkill unblock bluetooth 2>/dev/null; nmcli radio all on; timeout 8 busctl --system set-property org.bluez /org/bluez/hci0 org.bluez.Adapter1 Powered b true >/dev/null 2>&1 </dev/null; fi
    ;;
profile) powerprofilesctl set "$2" ;;
game)
    M="${XDG_RUNTIME_DIR:-/tmp}/glyph-game"
    if [ "$2" = on ]; then
        c=0; pgrep -f 'why=glyph-caffein[e]' >/dev/null && c=1
        printf '%s\n%s\n' "$(powerprofilesctl get 2>/dev/null || echo balanced)" "$c" > "$M"
        powerprofilesctl set performance >/dev/null 2>&1
        [ "$c" = 1 ] || setsid -f systemd-inhibit --what=idle:sleep --who=Glyph --why=glyph-caffeine sleep infinity >/dev/null 2>&1
        [ -n "$Q" ] && $Q org.kde.KWin /Compositor org.kde.kwin.Compositing.suspend >/dev/null 2>&1
    else
        p=$(sed -n 1p "$M" 2>/dev/null); c=$(sed -n 2p "$M" 2>/dev/null)
        [ -n "$p" ] && powerprofilesctl set "$p" >/dev/null 2>&1
        [ "$c" = 1 ] || pkill -f 'why=glyph-caffein[e]'
        [ -n "$Q" ] && $Q org.kde.KWin /Compositor org.kde.kwin.Compositing.resume >/dev/null 2>&1
        rm -f "$M"
    fi ;;
esac
exit 0
