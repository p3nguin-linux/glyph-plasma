#!/bin/sh
# A
f="$1"
[ -f "$f" ] || exit 0
id=$(basename "$f" .desktop)
for c in kioclient6 kioclient kioclient5; do
    if command -v "$c" >/dev/null 2>&1; then
        if command -v setsid >/dev/null 2>&1; then exec setsid -f "$c" exec "$f" >/dev/null 2>&1; fi
        exec "$c" exec "$f"
    fi
done
command -v gio >/dev/null 2>&1 && exec gio launch "$f"
exec gtk-launch "$id"
