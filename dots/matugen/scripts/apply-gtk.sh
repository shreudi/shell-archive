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

# Mirror matugen-generated gtk-3.0 css into gtk-4.0
mkdir -p "$HOME/.config/gtk-4.0"
cp "$HOME/.config/gtk-3.0/gtk.css" "$HOME/.config/gtk-4.0/gtk.css"
cp "$HOME/.config/gtk-3.0/thunar.css" "$HOME/.config/gtk-4.0/thunar.css"

# Read by xdg-desktop-portal-hyprland's Settings portal
gsettings set org.gnome.desktop.interface gtk-theme "$GTK_THEME"
gsettings set org.gnome.desktop.interface color-scheme "$COLOR_SCHEME"
gsettings set org.gnome.desktop.interface icon-theme "$ICON_THEME"
