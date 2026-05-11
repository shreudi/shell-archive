#!/usr/bin/env python3
"""Generate neopywal colorscheme from matugen output."""

import argparse
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from harmonizer import harmonize_from_matugen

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

    background = mc.get("background", term["term0"])
    foreground = mc.get("on_background", term["term7"])
    cursor = mc.get("primary", term["term7"])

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
    parser.add_argument(
        "--wallust",
        default=DEFAULT_WALLUST,
        help=f"Wallust cache output path (default: {DEFAULT_WALLUST})",
    )
    parser.add_argument(
        "--wal",
        default=DEFAULT_WAL,
        help=f"Wal cache output path (default: {DEFAULT_WAL})",
    )
    args = parser.parse_args()

    term, mc, mode, accent = harmonize_from_matugen(
        args.colors,
        strength=args.strength,
    )

    term["term0"] = mc.get("background", term["term0"])
    term["term7"] = mc.get("on_background", term["term7"])
    term["term8"] = mc.get("outline", term["term8"])
    term["term15"] = mc.get("on_surface", term["term15"])

    wallpaper_path = mc.get("wallpaper", "")

    write_neopywal_vim(term, mc, args.wallust, wallpaper_path)
    write_neopywal_vim(term, mc, args.wal, wallpaper_path)

    print(f"mode:    {mode}")
    print(f"accent:  {accent}")
    print(f"wallust: {args.wallust}")
    print(f"wal:     {args.wal}")
    print()
    print(f"  background = {mc.get('background', term['term0'])}")
    print(f"  foreground = {mc.get('on_background', term['term7'])}")
    print(f"  cursor     = {mc.get('primary', term['term7'])}")
    print()
    for i in range(16):
        key = f"term{i}"
        print(f"  color{i:<4d} = {term[key]}")


if __name__ == "__main__":
    main()
