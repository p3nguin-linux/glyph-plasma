#!/bin/sh
# L
Q=$(command -v qdbus6 || command -v qdbus-qt6 || command -v qdbus) || exit 0
P=/org/mpris/MediaPlayer2
S=""
for s in $($Q 2>/dev/null | tr -d ' ' | grep '^org.mpris.MediaPlayer2\.'); do
    st=$($Q "$s" $P org.mpris.MediaPlayer2.Player.PlaybackStatus 2>/dev/null)
    if [ "$st" = "Playing" ]; then S=$s; break; fi
    [ -z "$S" ] && S=$s
done
[ -z "$S" ] && exit 0
st=$($Q "$S" $P org.mpris.MediaPlayer2.Player.PlaybackStatus 2>/dev/null)
id=$($Q "$S" $P org.mpris.MediaPlayer2.Identity 2>/dev/null)
md=$($Q "$S" $P org.mpris.MediaPlayer2.Player.Metadata 2>/dev/null)
pos=$($Q "$S" $P org.mpris.MediaPlayer2.Player.Position 2>/dev/null)
title=$(printf '%s\n' "$md" | sed -n 's/^xesam:title: //p' | head -1)
artist=$(printf '%s\n' "$md" | sed -n 's/^xesam:artist: //p' | head -1)
len=$(printf '%s\n' "$md" | sed -n 's/^mpris:length: //p' | head -1)
art=$(printf '%s\n' "$md" | sed -n 's/^mpris:artUrl: //p' | head -1)
clean() { printf '%s' "$1" | tr '|\n' '  '; }
printf '%s|%s|%s|%s|%s|%s|%s|%s\n' "$S" "$st" "$(clean "$id")" "$(clean "$title")" "$(clean "$artist")" "${pos:-0}" "${len:-0}" "$(clean "$art")"
