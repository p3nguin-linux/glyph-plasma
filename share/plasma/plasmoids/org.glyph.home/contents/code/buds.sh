#!/bin/sh
# B
u=$(upower -e 2>/dev/null | grep -iE 'headset|headphone|bluez|bluetooth|earbud|buds' | head -1)
if [ -n "$u" ]; then
    upower -i "$u" 2>/dev/null | awk '/model:/{sub(/^ *model: */,""); m=$0} /percentage:/{gsub(/[ %]/,"",$2); p=$2} END{print "bud|" m "|" p}'
    exit 0
fi
v=$(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null | awk '{print int($2*100)}')
[ -z "$v" ] && v=$(pactl get-sink-volume @DEFAULT_SINK@ 2>/dev/null | grep -oE '[0-9]+%' | head -1 | tr -d %)
echo "vol||${v:-0}"
