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

# Set window button layout based on session
if [ "$XDG_CURRENT_DESKTOP" = "Hyprland" ] || [ -n "$HYPRLAND_INSTANCE_SIGNATURE" ]; then
  # Hide window controls in Hyprland
  BUTTON_LAYOUT=":"
else
  # Default GTK layout (menu on left, minimize/maximize/close on right)
  BUTTON_LAYOUT="appmenu:minimize,maximize,close"
fi

# Read by xdg-desktop-portal-hyprland's Settings portal
gsettings set org.gnome.desktop.interface gtk-theme "$GTK_THEME"
gsettings set org.gnome.desktop.wm.preferences button-layout "$BUTTON_LAYOUT"
gsettings set org.gnome.desktop.interface color-scheme "$COLOR_SCHEME"
gsettings set org.gnome.desktop.interface icon-theme "$ICON_THEME"
