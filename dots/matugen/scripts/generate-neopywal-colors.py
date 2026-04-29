#!/usr/bin/env python3
"""
Generate neopywal colorscheme from matugen output.

Reads matugen's generated colors JSON, harmonizes a base 16-color
palette toward the wallpaper accent using HCT color space, then outputs
a vim colorscheme file that neopywal reads from the wallust and wal caches.

Usage (as matugen post_hook):
  python3 generate-neopywal-colors.py ~/.cache/matugen/neopywal-colors.json

With custom harmonization strength:
  python3 generate-neopywal-colors.py ~/.cache/matugen/neopywal-colors.json --strength 0.95
"""

import argparse
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from harmonizer import (
    harmonize_from_matugen,
)

IS_UNIX = sys.platform != "win32"

if IS_UNIX:
    DEFAULT_WALLUST = os.path.expanduser("~/.cache/wallust/colors_neopywal.vim")
    DEFAULT_WAL = os.path.expanduser("~/.cache/wal/colors-wal.vim")
else:
    DEFAULT_WALLUST = os.path.join(
        os.environ.get("LOCALAPPDATA", os.path.expanduser("~")),
        "wallust",
        "colors_neopywal.vim",
    )
    DEFAULT_WAL = os.path.join(
        os.environ.get("LOCALAPPDATA", os.path.expanduser("~")),
        "wal",
        "colors-wal.vim",
    )


def write_neopywal_vim(term, mc, output_path, wallpaper_path):
    os.makedirs(os.path.dirname(output_path), exist_ok=True)

    background = term["term0"]
    foreground = term["term7"]
    cursor = term["term7"]

    with open(output_path, "w") as f:
        f.write('" Special\n')
        f.write(f'let wallpaper  = "{wallpaper_path}"\n')
        f.write(f'let background = "{background}"\n')
        f.write(f'let foreground = "{foreground}"\n')
        f.write(f'let cursor     = "{cursor}"\n')
        f.write("\n")
        f.write('" Colors\n')
        for i in range(16):
            key = f"term{i}"
            color_name = f"color{i}"
            f.write(f'let {color_name:<8s} = "{term[key]}"\n')


def main():
    parser = argparse.ArgumentParser(
        description="Generate neopywal colorscheme from matugen output"
    )
    parser.add_argument(
        "colors", help="Path to matugen-generated colors JSON"
    )
    parser.add_argument(
        "--strength",
        type=float,
        default=0.8,
        help="Harmonization strength 0.0-1.0 (default: 0.8)",
    )
    args = parser.parse_args()

    term, mc, mode, accent = harmonize_from_matugen(
        args.colors,
        strength=args.strength,
    )

    term["term0"] = mc.get("background", term["term0"])
    term["term7"] = mc.get("on_background", term["term7"])

    wallpaper_path = mc.get("wallpaper", "")

    write_neopywal_vim(term, mc, DEFAULT_WALLUST, wallpaper_path)
    write_neopywal_vim(term, mc, DEFAULT_WAL, wallpaper_path)

    print(f"mode:    {mode}")
    print(f"accent:  {accent}")
    print(f"wallust: {DEFAULT_WALLUST}")
    print(f"wal:     {DEFAULT_WAL}")
    print()
    print(f"  background = {term['term0']}")
    print(f"  foreground = {term['term7']}")
    print(f"  cursor     = {term['term7']}")
    print()
    for i in range(16):
        key = f"term{i}"
        print(f"  color{i:<4d} = {term[key]}")


if __name__ == "__main__":
    main()
