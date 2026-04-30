#!/bin/bash
QSB="/usr/lib/qt6/bin/qsb"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
SHADERS_DIR="$(dirname "$SCRIPT_DIR")/Shaders"

if [ ! -f "$QSB" ]; then
    echo "Error: qsb not found at $QSB"
    echo "Install: sudo pacman -S qtshadertools"
    exit 1
fi

mkdir -p "$SHADERS_DIR/qsb"

for frag in "$SHADERS_DIR/frag"/*.frag; do
    [ -f "$frag" ] || continue
    base=$(basename "$frag" .frag)
    out="$SHADERS_DIR/qsb/$base.frag.qsb"
    echo "Compiling $base.frag -> $base.frag.qsb"
    "$QSB" --glsl "100 es,120,150" --hlsl 100 --msl 12 -o "$out" "$frag"
done

echo "Done."
