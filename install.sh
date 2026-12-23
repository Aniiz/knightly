#!/bin/sh
set -eu
cd "$(dirname "$0")"
data=${XDG_DATA_HOME:-"$HOME/.local/share"}
id=local.knightly
dest="$data/plasma/plasmoids/$id"
icon="$data/icons/hicolor/scalable/apps/$id.svg"
pkg="$PWD/demo/$id.plasmoid"

if [ -f "$dest/metadata.json" ]; then
    action=--upgrade
else
    action=--install
fi
kpackagetool6 --type Plasma/Applet "$action" "$pkg"
install -Dm644 "$dest/contents/images/$id.svg" "$icon"
kbuildsycoca6 --noincremental
echo "Knightly installed. Search for Knightly in Add Widgets."
