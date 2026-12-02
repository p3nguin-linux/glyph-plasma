#!/bin/sh
# L
lang=${LC_MESSAGES:-${LANG:-en_US}}
lang=${lang%%.*}
lang=${lang%%@*}
short=${lang%%_*}

dirs="${XDG_DATA_HOME:-$HOME/.local/share}/applications"
old_ifs=$IFS
IFS=:
for d in ${XDG_DATA_DIRS:-/usr/local/share:/usr/share}; do
    dirs="$dirs:$d/applications"
done
dirs="$dirs:$HOME/.local/share/flatpak/exports/share/applications:/var/lib/flatpak/exports/share/applications:/var/lib/snapd/desktop/applications"

list=$(mktemp)
trap 'rm -f "$list"' EXIT
for d in $dirs; do
    [ -d "$d" ] && find -L "$d" -name '*.desktop' -type f 2>/dev/null >> "$list"
done
IFS=$old_ifs

[ -s "$list" ] || exit 0
xargs -d '\n' awk -v lang="$lang" -v short="$short" -F= '
function flush(   n) {
    if (path != "" && !(id in seen)) {
        seen[id] = 1
        n = (nl != "" ? nl : (ns != "" ? ns : name))
        if (n != "" && !nodisplay && !hidden && type == "Application" && ok)
            print id "\t" n "\t" icon "\t" gen " " kw "\t" path
    }
}
FNR == 1 {
    flush()
    path = FILENAME; id = FILENAME; sub(".*/", "", id)
    name = ""; nl = ""; ns = ""; icon = ""; kw = ""; gen = ""
    nodisplay = 0; hidden = 0; type = ""; ok = 1; sec = 0
}
/^\[/ { sec = ($0 == "[Desktop Entry]"); next }
!sec { next }
{
    k = $1; v = $0; sub(/^[^=]*=/, "", v); gsub(/\t/, " ", v)
    if (k == "Name") name = v
    else if (k == "Name[" lang "]") nl = v
    else if (k == "Name[" short "]" && ns == "") ns = v
    else if (k == "Icon") icon = v
    else if (k == "GenericName") gen = v
    else if (k == "Keywords") kw = v
    else if (k == "NoDisplay" && v == "true") nodisplay = 1
    else if (k == "Hidden" && v == "true") hidden = 1
    else if (k == "Type") type = v
    else if (k == "OnlyShowIn" && v !~ /KDE/) ok = 0
    else if (k == "NotShowIn" && v ~ /KDE/) ok = 0
}
END { flush() }
' < "$list"
