#!/bin/sh
# B
Q=$(command -v qdbus6 || command -v qdbus-qt6 || command -v qdbus)
K="org.kde.klipper /klipper org.kde.klipper.klipper"
case "$1" in
list)
    n=0
    while [ "$n" -lt 60 ]; do
        t=$($Q $K.getClipboardHistoryItem "$n" 2>/dev/null) || break
        [ -z "$t" ] && break
        printf '%s\036' "$t"
        n=$((n + 1))
    done ;;
copy) $Q $K.setClipboardContents "$2" >/dev/null 2>&1 ;;
clear) $Q $K.clearClipboardHistory >/dev/null 2>&1 ;;
esac
exit 0
