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

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$SCRIPT_DIR"

BACKUP_DIR=""
BACKUP_BASE="$HOME/.config/matushell/backups"

# --- Argument parsing ---

DEPS_ONLY=false

show_usage() {
  echo "Usage: $0 [OPTIONS]"
  echo ""
  echo "  (no args)   Full install: deps + dotfiles (copy/symlink) + sudoers + shaders + emojis"
  echo "  -d, --deps  Dependencies only"
  echo "  -h, --help  Show this help message"
}

while [[ $# -gt 0 ]]; do
  case "$1" in
  -d | --deps)
    DEPS_ONLY=true
    shift
    ;;
  -h | --help)
    show_usage
    exit 0
    ;;
  *)
    err "Unknown argument: $1"
    echo ""
    show_usage
    exit 1
    ;;
  esac
done

# --- Dependency helpers ---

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

install_user_font() {
  local display_name="$1"
  local font_file="$2"
  local dest_subdir="$3"
  local src_font="$PROJECT_ROOT/assets/fonts/$font_file"
  local dest_dir="$HOME/.local/share/fonts/$dest_subdir"

  if [ -f "$src_font" ]; then
    info "Installing $display_name to user fonts..."
    mkdir -p "$dest_dir"
    cp "$src_font" "$dest_dir/$font_file"
    fc-cache -f "$dest_dir"
    ok "$display_name registered in font cache"
  else
    warn "$font_file not found in assets/fonts/ (skipping system registration)"
  fi
}

# --- Full install helpers ---

ensure_backup_dir() {
  if [ -z "$BACKUP_DIR" ]; then
    BACKUP_DIR="$BACKUP_BASE/config.bak-$(date +%Y%m%d-%H%M%S)"
  fi
  mkdir -p "$BACKUP_DIR"
}

prompt_yesno() {
  local prompt_text="$1"
  local default_yes="${2:-true}"
  local hint
  if [ "$default_yes" = true ]; then
    hint="[Y/n]"
  else
    hint="[y/N]"
  fi
  local response
  read -rp "$prompt_text $hint " response
  if [ -z "$response" ]; then
    [ "$default_yes" = true ] && return 0 || return 1
  fi
  case "$(echo "$response" | tr '[:upper:]' '[:lower:]')" in
  y | yes) return 0 ;;
  *) return 1 ;;
  esac
}

prompt_choice() {
  local prompt_text="$1"
  local default_letter="$2"
  shift 2
  local valid_letters="$*"
  local response
  while true; do
    read -rp "$prompt_text [$default_letter] " response
    response="${response:-$default_letter}"
    response="$(echo "$response" | tr '[:upper:]' '[:lower:]')"
    for letter in $valid_letters; do
      if [ "$response" = "$letter" ]; then
        echo "$response"
        return
      fi
    done
    warn "Invalid choice. Enter one of: $valid_letters"
  done
}

install_config() {
  local src="$1"
  local dest="$2"
  local mode="$3"
  local name
  name=$(basename "$dest")

  if [ ! -d "$src" ]; then
    err "Source directory not found: $src"
    return 1
  fi

  local src_canon
  src_canon=$(cd "$src" && pwd)

  if [ ! -e "$dest" ] && [ ! -L "$dest" ]; then
    mkdir -p "$(dirname "$dest")"
    if [ "$mode" = "copy" ]; then
      cp -r "$src_canon" "$dest"
      ok "$name copied -> $dest"
    else
      ln -s "$src_canon" "$dest"
      ok "$name symlinked -> $src_canon"
    fi
    return 0
  fi

  local dest_canon
  dest_canon=$(readlink -f "$dest" 2>/dev/null || echo "")
  local is_symlink=false
  [ -L "$dest" ] && is_symlink=true

  if [ "$is_symlink" = true ] && [ "$dest_canon" = "$src_canon" ]; then
    if [ "$mode" = "copy" ]; then
      rm "$dest"
      cp -r "$src_canon" "$dest"
      ok "$name migrated symlink -> copy"
    else
      ok "$name already symlinked correctly"
    fi
    return 0
  fi

  if [ "$is_symlink" = true ]; then
    warn "Removing $name symlink (was -> $dest_canon)"
    rm "$dest"
  else
    ensure_backup_dir
    mv "$dest" "$BACKUP_DIR/$name"
    warn "Moved existing $name to $BACKUP_DIR/$name"
  fi

  mkdir -p "$(dirname "$dest")"
  if [ "$mode" = "copy" ]; then
    cp -r "$src_canon" "$dest"
    ok "$name copied -> $dest"
  else
    ln -s "$src_canon" "$dest"
    ok "$name symlinked -> $src_canon"
  fi
}

setup_papirus_sudoers() {
  local papirus_bin
  papirus_bin=$(command -v papirus-folders 2>/dev/null || echo "")

  if [ -z "$papirus_bin" ]; then
    warn "papirus-folders not found in PATH, skipping sudoers setup"
    return 0
  fi

  papirus_bin=$(readlink -f "$papirus_bin")

  local sudoers_file="/etc/sudoers.d/papirus-folders"

  if [ -f "$sudoers_file" ] && grep -qF "$papirus_bin" "$sudoers_file" 2>/dev/null; then
    ok "sudoers drop-in for papirus-folders already configured"
    return 0
  fi

  info "Setting up passwordless sudo for papirus-folders..."

  local current_user="${SUDO_USER:-$USER}"
  echo "$current_user ALL=(ALL) NOPASSWD: $papirus_bin" | sudo tee "$sudoers_file" >/dev/null
  sudo chmod 0440 "$sudoers_file"

  if sudo visudo -cf "$sudoers_file" &>/dev/null; then
    ok "sudoers drop-in for papirus-folders configured ($papirus_bin)"
  else
    err "sudoers syntax check failed, removing drop-in"
    sudo rm -f "$sudoers_file"
  fi
}

setup_input_permissions() {
  if ! id -nG "$USER" 2>/dev/null | grep -qw "input"; then
    info "Adding $USER to 'input' group for real-time hardware keyboard lock events..."
    sudo usermod -a -G input "$USER" 2>/dev/null && ok "Added $USER to input group (re-login required to apply)" || warn "Could not add $USER to input group"
  fi
}

compile_shaders() {
  local compile_script="$PROJECT_ROOT/scripts/internal/compile-shaders.sh"

  if [ -f "$compile_script" ]; then
    info "Compiling shaders..."
    bash "$compile_script" || warn "Shader compilation had errors"
    ok "Shader compilation done"
  else
    warn "compile-shaders.sh not found, skipping"
  fi
}

build_backend() {
  if [ -d "$PROJECT_ROOT/backend" ]; then
    info "Building Go backend daemon (matus)..."
    if (cd "$PROJECT_ROOT/backend" && make build); then
      ok "Go backend built successfully (backend/bin/matus)"
      
      # Optional convenience link to ~/.local/bin if directory exists
      if [ -d "$HOME/.local/bin" ]; then
        mkdir -p "$HOME/.local/bin"
        ln -sf "$PROJECT_ROOT/backend/bin/matus" "$HOME/.local/bin/matus"
        ok "Symlinked matus CLI -> ~/.local/bin/matus"
      fi
    else
      warn "Go backend build had errors"
    fi
  else
    warn "backend directory not found, skipping backend build"
  fi
}

fetch_emojis() {
  local fetch_script="$PROJECT_ROOT/scripts/dev/fetch-emojis.py"

  if [ -f "$fetch_script" ]; then
    info "Fetching emoji data..."
    python "$fetch_script" || {
      warn "Failed to fetch emojis (network error?)"
      return 0
    }
    ok "Emojis fetched"
  else
    warn "fetch-emojis.py not found, skipping"
  fi
}

# --- Banner ---

echo ""
if [ "$DEPS_ONLY" = true ]; then
  echo -e "${BOLD}Matushell Installer — deps only${NC}"
else
  echo -e "${BOLD}Matushell Installer — full${NC}"
fi
echo -e "${BOLD}============================================${NC}"
echo ""

# --- DEPS PHASE (always runs) ---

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
  libpulse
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
  hyprpicker
  grim
  gpu-screen-recorder
  swappy
  ddcutil
  libnotify
  jq
  libqalculate
  papirus-icon-theme
  ttf-jetbrains-mono-nerd
  noto-fonts-emoji
  fontconfig
  imagemagick
  matugen
  quickshell
  kitty
  foot
  fastfetch
  wl-clipboard
  cliphist
  thunar
  xdg-utils
  xdg-desktop-portal-hyprland
  yad
  adw-gtk-theme
  cava
  cpupower
  trash-cli
  gnome-keyring
  go
  zsh
  fzf
  eza
  zoxide
  lazygit
  yazi
  zsh-autosuggestions
  zsh-syntax-highlighting
)

AUR_PACKAGES=(
  python-materialyoucolor
  hyprshade
  ttf-google-sans
  ttf-material-symbols-variable
  papirus-folders
  qtengine
  qt6-m3shapes-git
  darkly-bin
  bibata-cursor-theme-bin
  oh-my-zsh-git
)

echo -e "${BOLD}--- pacman packages ---${NC}"
install_pacman "${PACMAN_PACKAGES[@]}"
echo ""

echo -e "${BOLD}--- AUR packages ---${NC}"
install_aur "$AUR_HELPER" "${AUR_PACKAGES[@]}"
echo ""

echo -e "${BOLD}--- Fonts ---${NC}"
install_user_font "Google Sans Flex" "GoogleSansFlex.ttf" "google-sans-flex"
install_user_font "Titan One" "TitanOne-Regular.ttf" "titan-one"
echo ""

echo -e "${BOLD}--- Dependency check ---${NC}"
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

echo ""

# --- Exit if deps-only mode ---

if [ "$DEPS_ONLY" = true ]; then
  echo ""
  echo -e "${BOLD}--- Optional packages (manual) ---${NC}"
  echo ""
  echo "  asdbctl — Apple Studio Display brightness control"
  echo "    Install from AUR or source: https://github.com/juliuszint/asdbctl"
  echo ""
  ok "Deps-only install complete."
  exit 0
fi

# --- FULL INSTALL PHASE ---

echo ""
echo -e "${BOLD}--- Dotfiles ---${NC}"
echo ""

# Per-config install helper: Y/n gate then copy/symlink choice (default: copy)
deploy_dotfile() {
  local name="$1"
  local src="$2"
  local dest="$3"

  if prompt_yesno "  Install $name?" true; then
    local choice
    choice=$(prompt_choice "  $name — (c)opy or (s)ymlink?" "c" "c s")
    echo ""
    if [ "$choice" = "c" ]; then
      install_config "$src" "$dest" "copy"
    else
      install_config "$src" "$dest" "symlink"
    fi
    echo ""
    return 0
  else
    info "Skipping $name"
    echo ""
    return 1
  fi
}

deploy_dotfile "hypr" "$PROJECT_ROOT/dots/hypr" "$HOME/.config/hypr" || true

if deploy_dotfile "matugen" "$PROJECT_ROOT/dots/matugen" "$HOME/.config/matugen"; then
  echo -e "${BOLD}--- papirus-folders sudoers (matugen post-hook) ---${NC}"
  setup_papirus_sudoers
  echo ""
fi

deploy_dotfile "fontconfig" "$PROJECT_ROOT/dots/fontconfig" "$HOME/.config/fontconfig" || true
deploy_dotfile "kitty" "$PROJECT_ROOT/dots/kitty" "$HOME/.config/kitty" || true
deploy_dotfile "foot" "$PROJECT_ROOT/dots/foot" "$HOME/.config/foot" || true
deploy_dotfile "yazi" "$PROJECT_ROOT/dots/yazi" "$HOME/.config/yazi" || true

# Thunar + XFCE4 deployed together (Thunar prefs span both dirs)
if prompt_yesno "  Install thunar+xfce4?" true; then
  choice=$(prompt_choice "  thunar+xfce4 — (c)opy or (s)ymlink?" "c" "c s")
  echo ""
  if [ "$choice" = "c" ]; then
    mode="copy"
  else
    mode="symlink"
  fi
  install_config "$PROJECT_ROOT/dots/Thunar" "$HOME/.config/Thunar" "$mode"
  echo ""
  install_config "$PROJECT_ROOT/dots/xfce4" "$HOME/.config/xfce4" "$mode"
  echo ""
  if command -v xdg-mime >/dev/null 2>&1; then
    xdg-mime default thunar.desktop inode/directory 2>/dev/null &&
      ok "Thunar set as default directory handler" ||
      warn "Could not set Thunar as default directory handler"
  fi
  echo ""
else
  info "Skipping thunar+xfce4"
  echo ""
fi

# ZSH config is copy only
if prompt_yesno "  Install zshrc?" true; then
  echo ""
  zshrc_src="$PROJECT_ROOT/dots/zshrc"
  zshrc_dest="$HOME/.zshrc"
  if [ -e "$zshrc_dest" ] && [ ! -L "$zshrc_dest" ]; then
    ensure_backup_dir
    mv "$zshrc_dest" "$BACKUP_DIR/.zshrc"
    warn "Moved existing .zshrc to $BACKUP_DIR/.zshrc"
  elif [ -L "$zshrc_dest" ]; then
    rm "$zshrc_dest"
  fi
  cp "$zshrc_src" "$zshrc_dest"
  ok ".zshrc copied -> $zshrc_dest"
  echo ""
else
  info "Skipping zshrc"
  echo ""
fi

# Fastfetch config
deploy_dotfile "fastfetch" "$PROJECT_ROOT/dots/fastfetch" "$HOME/.config/fastfetch" || true

fc-cache -f
ok "Font cache refreshed"
echo ""

echo -e "${BOLD}--- Backend ---${NC}"
setup_input_permissions
build_backend
echo ""

echo -e "${BOLD}--- Shaders ---${NC}"
compile_shaders
echo ""

echo -e "${BOLD}--- Emojis ---${NC}"
fetch_emojis
echo ""

echo ""
echo -e "${BOLD}--- Optional packages (manual) ---${NC}"
echo ""
echo "  asdbctl — Apple Studio Display brightness control"
echo "    Install from AUR or source: https://github.com/juliuszint/asdbctl"
echo ""

printf "%b" "$BOLD"
cat <<'BANNER'
    __  ______  ________  _______ __  __________    __ 
   /  |/  /   |/_  __/ / / / ___// / / / ____/ /   / / 
  / /|_/ / /| | / / / / / /\__ \/ /_/ / __/ / /   / /  
 / /  / / ___ |/ / / /_/ /___/ / __  / /___/ /___/ /___
/_/  /_/_/  |_/_/  \____//____/_/ /_/_____/_____/_____/
BANNER
echo ""
echo "================================================="
printf "%b\n" "$NC"

ok "Full install complete!"
if [ -n "$BACKUP_DIR" ]; then
  warn "Existing configs backed up to: $BACKUP_DIR"
fi
echo ""
