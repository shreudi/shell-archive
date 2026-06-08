#!/bin/bash

set -euo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
BOLD='\033[1m'
NC='\033[0m'

info() { echo -e "${CYAN}[INFO]${NC} $*"; }
ok() { echo -e "${GREEN}[ OK ]${NC} $*"; }
warn() { echo -e "${YELLOW}[WARN]${NC} $*"; }
err() { echo -e "${RED}[ERR]${NC} $*"; }

detect_aur_helper() {
  if command -v paru &>/dev/null; then
    echo "paru"
  elif command -v yay &>/dev/null; then
    echo "yay"
  else
    echo ""
  fi
}

is_installed() {
  pacman -Q "$1" &>/dev/null 2>&1
}

install_pacman() {
  local to_install=()
  for pkg in "$@"; do
    if is_installed "$pkg"; then
      ok "$pkg already installed"
    else
      to_install+=("$pkg")
    fi
  done

  if [ ${#to_install[@]} -gt 0 ]; then
    info "Installing via pacman: ${to_install[*]}"
    sudo pacman -S --needed --noconfirm "${to_install[@]}"
    for pkg in "${to_install[@]}"; do
      ok "$pkg installed"
    done
  fi
}

install_aur() {
  local helper="$1"
  shift
  local to_install=()
  for pkg in "$@"; do
    if is_installed "$pkg"; then
      ok "$pkg (AUR) already installed"
    else
      to_install+=("$pkg")
    fi
  done

  if [ ${#to_install[@]} -gt 0 ]; then
    info "Installing via $helper: ${to_install[*]}"
    "$helper" -S --needed --noconfirm "${to_install[@]}"
    for pkg in "${to_install[@]}"; do
      ok "$pkg (AUR) installed"
    done
  fi
}

install_google_sans_flex() {
  local script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  local project_root="$(cd "$script_dir/.." && pwd)"
  local src_font="$project_root/assets/fonts/GoogleSansFlex.ttf"
  local dest_dir="$HOME/.local/share/fonts/google-sans-flex"

  if [ -f "$src_font" ]; then
    info "Installing Google Sans Flex to user fonts..."
    mkdir -p "$dest_dir"
    cp "$src_font" "$dest_dir/GoogleSansFlex.ttf"
    fc-cache -f "$dest_dir"
    ok "Google Sans Flex registered in font cache"
  else
    warn "GoogleSansFlex.ttf not found in assets/fonts/ (skipping system registration)"
  fi
}

install_fontconfig_config() {
  local script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  local project_root="$(cd "$script_dir/.." && pwd)"
  local src_config="$project_root/dots/fontconfig/fonts.conf"
  local dest_dir="$HOME/.config/fontconfig"

  if [ -f "$src_config" ]; then
    info "Installing fontconfig configuration..."
    mkdir -p "$dest_dir"
    cp "$src_config" "$dest_dir/fonts.conf"
    fc-cache -f
    ok "Fontconfig configuration installed and cache refreshed"
  else
    warn "fonts.conf not found in dots/fontconfig/ (skipping config installation)"
  fi
}

echo ""
echo -e "${BOLD}Matushell Dependency Installer (Arch Linux)${NC}"
echo -e "${BOLD}============================================${NC}"
echo ""

AUR_HELPER=$(detect_aur_helper)

if [ -z "$AUR_HELPER" ]; then
  err "No AUR helper found. Install paru or yay first."
  echo ""
  echo "  paru:  https://github.com/Morganamilo/paru"
  echo "  yay:   https://github.com/Jguer/yay"
  exit 1
fi

info "Using AUR helper: $AUR_HELPER"
echo ""

PACMAN_PACKAGES=(
  hyprland
  pipewire
  wireplumber
  networkmanager
  brightnessctl
  bluez
  bluez-utils
  curl
  python
  qt6-base
  qt6-declarative
  qt6-shadertools
  qt6-svg
  qt6-tools
  qt6-wayland
  hyprsunset
  ddcutil
  libnotify
  jq
  libqalculate
  papirus-icon-theme
  ttf-jetbrains-mono-nerd
  noto-fonts-emoji
  fontconfig
)

AUR_PACKAGES=(
  quickshell
  matugen
  hyprshade
  waypaper
  python-pywalfox
  ttf-google-sans
  ttf-material-symbols-variable
)

echo -e "${BOLD}--- pacman packages ---${NC}"
install_pacman "${PACMAN_PACKAGES[@]}"
echo ""

echo -e "${BOLD}--- AUR packages ---${NC}"
install_aur "$AUR_HELPER" "${AUR_PACKAGES[@]}"
echo ""

echo -e "${BOLD}--- Google Sans Flex ---${NC}"
install_google_sans_flex
echo ""

echo -e "${BOLD}--- Fontconfig Configuration ---${NC}"
install_fontconfig_config
echo ""

echo -e "${BOLD}--- Optional packages (manual) ---${NC}"
echo ""
echo "  asdbctl — Apple Studio Display brightness control"
echo "    Install from AUR or source: https://github.com/juliuszint/asdbctl"
echo ""

echo -e "${BOLD}--- Summary ---${NC}"
echo ""
ALL_PACKAGES=("${PACMAN_PACKAGES[@]}" "${AUR_PACKAGES[@]}")

missing=0
for pkg in "${ALL_PACKAGES[@]}"; do
  if is_installed "$pkg"; then
    ok "  $pkg"
  else
    err "  $pkg - MISSING"
    missing=$((missing + 1))
  fi
done

echo ""
if [ "$missing" -eq 0 ]; then
  ok "All dependencies satisfied!"
else
  err "$missing package(s) still missing."
  exit 1
fi
