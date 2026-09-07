#!/bin/sh
# Used by: Services/MatusWallpaperService.qml (Quickshell.execDetached in ensureThumb)
#
# Downscale a wallpaper preserving its full aspect ratio — QML's
# Image.PreserveAspectCrop handles the cell-fit crop at display time.
# Do NOT pre-crop here (e.g. to a square) or QML double-crops → zoomed in.
# Usage: wallthumb.sh <source> <dest> <maxSize>
# Atomic: writes to a PID-suffixed temp file, then renames into place.
set -e
src=$1
dest=$2
size=${3:-400}
mkdir -p "$(dirname "$dest")"
tmp="$dest.tmp.$$"
# -resize WxH (no ^) fits within the box preserving aspect; no -extent crop.
# jpeg: prefix forces format since the .tmp.$$ suffix breaks extension detection.
magick "$src" -resize "${size}x${size}" "jpeg:$tmp"
mv -f "$tmp" "$dest"
