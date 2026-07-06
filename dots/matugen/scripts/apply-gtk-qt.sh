#!/bin/bash
set -e

IS_DARK="$1"

if [ "$IS_DARK" = "true" ]; then
    GTK_THEME="adw-gtk3-dark"
    COLOR_SCHEME="prefer-dark"
    ICON_THEME="Papirus-Dark"
else
    GTK_THEME="adw-gtk3"
    COLOR_SCHEME="prefer-light"
    ICON_THEME="Papirus-Light"
fi

# Ensure gtk-4.0 directory exists
mkdir -p "$HOME/.config/gtk-4.0"

# Copy files from gtk-3.0 to gtk-4.0
cp "$HOME/.config/gtk-3.0/gtk.css" "$HOME/.config/gtk-4.0/gtk.css"
cp "$HOME/.config/gtk-3.0/thunar.css" "$HOME/.config/gtk-4.0/thunar.css"

# Set dconf entries for GTK theme and color scheme
dconf write /org/gnome/desktop/interface/gtk-theme "'$GTK_THEME'"
dconf write /org/gnome/desktop/interface/color-scheme "'$COLOR_SCHEME'"
dconf write /org/gnome/desktop/interface/icon-theme "'$ICON_THEME'"
