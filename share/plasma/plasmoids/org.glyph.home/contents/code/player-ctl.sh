#!/bin/sh
# U
Q=$(command -v qdbus6 || command -v qdbus-qt6 || command -v qdbus) || exit 0
exec "$Q" "$1" /org/mpris/MediaPlayer2 "org.mpris.MediaPlayer2.Player.$2"
