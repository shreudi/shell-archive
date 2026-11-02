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

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
PROJECT_ROOT="$SCRIPT_DIR"

BACKUP_DIR=""
BACKUP_BASE="$HOME/.config/matushell/backups"

# --- Argument parsing ---

DEPS_ONLY=false

show_usage() {
  echo "Usage: $0 [OPTIONS]"
  echo ""
  echo "  (no args)   Full install: deps + dotfiles (copy) + sudoers + shaders + emojis"
  echo "  -d, --deps  Dependencies only (asks which dot deps to include before installing)"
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

# --- Dot selection state ---
# Optional per-dot dependencies (term_shell [fish/zsh], kitty, fontconfig, yazi, fastfetch) are
# only installed when their dotfiles are selected, so the choice must be
# recorded before the deps phase runs. foot / hypr / matugen / thunar packages
# stay core regardless of the choice: default binds launch foot, matugen is
# driven directly by the shell, thunar is the file manager (taskbar target),
# and hyprland is a major dependency. The matugen dotfiles additionally pull
# the app-theming extras (adw-gtk-theme, darkly, papirus-folders,
# materialyoucolor, qtengine) — the shell itself only needs the matugen binary.
# Everything deploys as a copy; an existing symlink install is migrated to a
# real dir by install_config.

declare -A DOT_WANT=(
  [HYPR]=false
  [MATUGEN]=false
  [FONTCONFIG]=false
  [KITTY]=false
  [FOOT]=false
  [YAZI]=false
  [THUNAR]=false
  [TERM_SHELL]=false
  [FASTFETCH]=false
)
SELECTED_TERM_SHELL=""
TAPES_MODE=false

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
  local src_font="$PROJECT_ROOT/quickshell/assets/fonts/$font_file"
  local dest_dir="$HOME/.local/share/fonts/$dest_subdir"

  if [ -f "$src_font" ]; then
    info "Installing $display_name to user fonts..."
    mkdir -p "$dest_dir"
    cp "$src_font" "$dest_dir/$font_file"
    if command -v fc-cache &>/dev/null; then
      fc-cache -f "$dest_dir"
      ok "$display_name registered in font cache"
    else
      warn "fc-cache not found, skipping font cache refresh for $display_name"
    fi
  else
    warn "$font_file not found in quickshell/assets/fonts/ (skipping system registration)"
  fi
}

# --- Dot selection ---

# Ask whether a dotfile group should be installed. Records into WANT_<KEY>.
ask_dot_group() {
  local key="$1"
  local name="$2"

  if prompt_yesno "  Install $name?" true; then
    DOT_WANT["$key"]=true
  else
    DOT_WANT["$key"]=false
  fi
}

ask_dot_choices() {
  echo ""
  if [ "$DEPS_ONLY" = true ]; then
    echo -e "${BOLD}--- Optional dot deps selection ---${NC}"
  else
    echo -e "${BOLD}--- Dotfiles selection ---${NC}"
  fi
  echo ""

  echo "    1) Full dots (shell + dotfiles)"
  echo "    2) Shell only (shell + required deps, no app dotfiles)"
  echo "    3) Full dots with tapes (experimental)"
  local install_type
  install_type=$(prompt_choice "  Select install mode (1, 2 or 3):" "1" "1" "2" "3")
  echo ""

  if [ "$install_type" = "2" ]; then
    info "Shell-only mode selected — all optional dotfiles will be skipped."
    echo ""
    return 0
  fi

  if [ "$install_type" = "3" ]; then
    TAPES_MODE=true
    info "Tapes mode selected — full dotfiles will be installed via tapes-v2."
    echo ""
    DOT_WANT[HYPR]=true
    DOT_WANT[MATUGEN]=true
    DOT_WANT[FONTCONFIG]=true
    DOT_WANT[KITTY]=true
    DOT_WANT[FOOT]=true
    DOT_WANT[YAZI]=true
    DOT_WANT[THUNAR]=true
    DOT_WANT[TERM_SHELL]=true
    DOT_WANT[FASTFETCH]=true

    echo "    1) fish"
    echo "    2) zsh"
    local shell_choice
    shell_choice=$(prompt_choice "  Select terminal shell (1 or 2):" "1" "1" "2")
    if [ "$shell_choice" = "1" ]; then
      SELECTED_TERM_SHELL="fish"
    else
      SELECTED_TERM_SHELL="zsh"
    fi
    echo ""
    return 0
  fi

  info "Optional dependencies are installed only when their dotfiles are selected."
  echo ""
  ask_dot_group HYPR "hypr config (binds and rules)"
  ask_dot_group MATUGEN "matugen extra (full app theming)"
  ask_dot_group FONTCONFIG "fontconfig"
  ask_dot_group KITTY "kitty (theming and config)"
  ask_dot_group FOOT "foot (theming and config)"
  ask_dot_group YAZI "yazi (theming)"
  ask_dot_group THUNAR "thunar+xfce4"
  if prompt_yesno "  Install terminal shell (fish/zsh)?" true; then
    DOT_WANT[TERM_SHELL]=true
    echo "    1) fish"
    echo "    2) zsh"
    local shell_choice
    shell_choice=$(prompt_choice "  Select terminal shell (1 or 2):" "1" "1" "2")
    if [ "$shell_choice" = "1" ]; then
      SELECTED_TERM_SHELL="fish"
    else
      SELECTED_TERM_SHELL="zsh"
    fi
  else
    DOT_WANT[TERM_SHELL]=false
    SELECTED_TERM_SHELL=""
  fi
  ask_dot_group FASTFETCH "fastfetch"
  echo ""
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
  read -rp "$prompt_text $hint " response || response=""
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
    read -rp "$prompt_text [$default_letter] " response || response="$default_letter"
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
  src_canon=$(cd "$src" && pwd -P)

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

setup_default_shell() {
  local target_shell="$1"
  local shell_bin
  shell_bin=$(command -v "$target_shell" 2>/dev/null || echo "")

  if [ -z "$shell_bin" ]; then
    warn "$target_shell binary not found in PATH, skipping default shell change"
    return 0
  fi

  local current_user="${SUDO_USER:-$USER}"
  local user_shell
  user_shell=$(getent passwd "$current_user" 2>/dev/null | cut -d: -f7)

  if [ "$user_shell" = "$shell_bin" ]; then
    ok "$target_shell is already the default shell for $current_user"
    return 0
  fi

  info "Setting $target_shell as default shell for $current_user..."
  if sudo chsh -s "$shell_bin" "$current_user" 2>/dev/null || chsh -s "$shell_bin" 2>/dev/null; then
    ok "Default shell set to $shell_bin ($target_shell)"
  else
    warn "Could not change default shell automatically; run 'chsh -s $shell_bin' manually"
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
    if make -C "$PROJECT_ROOT" build; then
      ok "Go backend built successfully (backend/bin/matus)"

      # link into /usr/local/bin
      sudo mkdir -p /usr/local/bin
      sudo ln -sfn "$PROJECT_ROOT/backend/bin/matus" /usr/local/bin/matus
      ok "Symlinked matus CLI -> /usr/local/bin/matus"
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

# Deploy a dotfile group pre-selected in the dot selection phase. Returns 1
# when the group was not selected.
deploy_dot_group() {
  local name="$1"
  local src="$2"
  local dest="$3"
  local key="$4"

  if [ "${DOT_WANT[$key]}" != true ]; then
    info "Skipping $name (not selected)"
    echo ""
    return 1
  fi

  install_config "$src" "$dest" "copy"
  echo ""
}

deploy_tapes_dotfiles() {
  info "Installing tapes-v2..."
  curl -fsSL https://raw.githubusercontent.com/futurekismo-oss/tapes-v2/main/install.sh | bash || {
    err "Failed to install tapes-v2"
    exit 1
  }

  export PATH="$HOME/.local/bin:$PATH"
  if ! command -v tapes-v2 &>/dev/null; then
    err "tapes-v2 binary not found in PATH"
    exit 1
  fi

  local tapes_dest="$HOME/.tapes/matushell"
  if [ -e "$tapes_dest" ]; then
    ensure_backup_dir
    mv "$tapes_dest" "$BACKUP_DIR/tapes-matushell"
    warn "Moved existing ~/.tapes/matushell to $BACKUP_DIR/tapes-matushell"
    rm -rf "$tapes_dest"
  fi

  info "Installing dotfiles via tapes-v2..."
  tapes-v2 install "$PROJECT_ROOT/dots" -n matushell || {
    err "Failed to install dots with tapes-v2"
    exit 1
  }
  ok "Tapes package 'matushell' installed successfully"
  echo ""

  echo -e "${BOLD}--- papirus-folders sudoers (matugen post-hook) ---${NC}"
  setup_papirus_sudoers
  echo ""

  if [ "$SELECTED_TERM_SHELL" = "fish" ]; then
    setup_default_shell "fish"
  fi
}

# --- Hypr user overrides ---
# dots/hypr/user holds personal overrides that hyprland.lua requires, so on
# re-installs over an existing real config dir ask before touching it: user
# overrides are never removed or backed up unless explicitly confirmed.
deploy_hypr_config() {
  if [ "${DOT_WANT[HYPR]}" != true ]; then
    info "Skipping hypr (not selected)"
    echo ""
    return 1
  fi

  local src="$PROJECT_ROOT/dots/hypr"
  local dest="$HOME/.config/hypr"

  if [ ! -d "$src" ]; then
    err "Source directory not found: $src"
    return 1
  fi

  local src_canon
  src_canon=$(cd "$src" && pwd -P)

  # Fresh install, or already symlinked to the repo: install_config migrates a
  # repo symlink to a real dir (copy) and there is nothing to protect.
  if [ ! -e "$dest" ] || { [ -L "$dest" ] && [ "$(readlink -f "$dest")" = "$src_canon" ]; }; then
    install_config "$src" "$dest" "copy"
    echo ""
    return 0
  fi

  # Real dir without a user/ overrides folder: default behavior is safe.
  if [ ! -d "$dest/user" ]; then
    install_config "$src" "$dest" "copy"
    echo ""
    return 0
  fi

  echo "  Existing hypr user overrides found at $dest/user"
  local choice
  choice=$(prompt_choice "  (R)eplace them (backed up) or (k)eep them untouched?" "k" "r k")
  echo ""

  ensure_backup_dir
  local staging
  staging=$(mktemp -d "$HOME/.config/hypr-user-keep.XXXXXX") || {
    err "Could not create staging dir — aborting, nothing was changed"
    exit 1
  }
  local staged_user="$staging/user"

  # Between the first mv and the restore below, the kept overrides exist only
  # in staging. Command failures are checked explicitly (errexit is disabled
  # inside this function because the caller runs it in a || context); the
  # INT/TERM trap covers Ctrl-C mid-copy, which explicit checks cannot.
  restore_kept_user() {
    trap - INT TERM
    if [ ! -e "$dest" ] && [ -d "$BACKUP_DIR/hypr" ]; then
      mv "$BACKUP_DIR/hypr" "$dest" 2>/dev/null || true
      warn "Interrupted — original hypr config restored from $BACKUP_DIR/hypr"
    fi
    if [ -d "$staged_user" ] && [ ! -e "$dest/user" ]; then
      mkdir -p "$dest" 2>/dev/null || true
      if mv "$staged_user" "$dest/user" 2>/dev/null; then
        warn "Interrupted — kept user overrides restored to $dest/user"
        rm -rf "$staging" 2>/dev/null || true
      else
        warn "Interrupted — user overrides could not be restored, they are in: $staging"
      fi
    elif [ -d "$staged_user" ]; then
      warn "Interrupted — user overrides left in: $staging"
    fi
    exit 1
  }
  trap restore_kept_user INT TERM

  if ! mv "$dest/user" "$staging/user"; then
    trap - INT TERM
    rm -rf "$staging"
    err "Failed to stage $dest/user — aborting before any change"
    exit 1
  fi
  if ! mv "$dest" "$BACKUP_DIR/hypr"; then
    mv "$staging/user" "$dest/user"
    trap - INT TERM
    rm -rf "$staging"
    err "Failed to back up $dest — aborting, user overrides restored"
    exit 1
  fi
  warn "Moved existing hypr config to $BACKUP_DIR/hypr"

  if ! install_config "$src" "$dest" "copy"; then
    restore_kept_user
  fi
  if [ "$choice" = "k" ]; then
    rm -rf "$dest/user"
    if mv "$staged_user" "$dest/user"; then
      ok "Kept existing user overrides at $dest/user"
      rm -rf "$staging"
    else
      warn "Could not restore user overrides — they are kept in: $staging"
    fi
  else
    if mv "$staged_user" "$BACKUP_DIR/hypr-user"; then
      warn "Backed up previous user overrides to $BACKUP_DIR/hypr-user"
      rm -rf "$staging"
    else
      warn "Could not store old user overrides — they are kept in: $staging"
    fi
  fi
  trap - INT TERM
  echo ""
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

# --- AUR helper (required in all modes) ---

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

# --- DOT SELECTION (before deps so optional dot deps install only when chosen) ---

ask_dot_choices

# --- DEPS PHASE (always runs) ---

# Core packages — always installed, regardless of dot choices.
CORE_PACMAN_PACKAGES=(
  bluez
  bluez-utils
  brightnessctl
  cava
  cliphist
  cpupower
  curl
  ddcutil
  ffmpeg
  foot
  gnome-keyring
  go
  gpu-screen-recorder
  hyprland
  hyprsunset
  imagemagick
  jq
  libnotify
  libpulse
  libqalculate
  matugen
  networkmanager
  noto-fonts-emoji
  papirus-icon-theme
  pipewire
  python
  qt6-base
  qt6-declarative
  qt6-shadertools
  qt6-svg
  qt6-tools
  qt6-wayland
  quickshell
  swappy
  thunar
  trash-cli
  ttf-jetbrains-mono-nerd
  wireplumber
  wl-clipboard
  xdg-desktop-portal-hyprland
  xdg-utils
  yad
)

CORE_AUR_PACKAGES=(
  bibata-cursor-theme-bin
  qt6-m3shapes-git
  skwd-deck-bin
  skwd-deck-steamworks-bin
  skwd-paper-bin
  ttf-material-symbols-variable
  yamis-icon-theme-git
)

# Optional per-dot packages — appended only when the matching dotfiles are selected.
PACMAN_PACKAGES=("${CORE_PACMAN_PACKAGES[@]}")
AUR_PACKAGES=("${CORE_AUR_PACKAGES[@]}")

if [ "${DOT_WANT[MATUGEN]}" = true ]; then
  # The shell only needs the matugen binary; the app-theming templates and
  # hooks ship with the matugen dotfiles: adw-gtk-theme + darkly/qtengine
  # (GTK/Qt apps), papirus-folders (folder-color post-hook) and
  # materialyoucolor (harmonizer script).
  PACMAN_PACKAGES+=(adw-gtk-theme)
  AUR_PACKAGES+=(darkly-bin papirus-folders python-materialyoucolor qtengine)
fi

# Shared terminal/shell dependencies used by both zsh and fish
TERM_SHELL_PACKAGES=(
  eza
  figlet
  fzf
  lazygit
  zoxide
)

if [ "${DOT_WANT[TERM_SHELL]}" = true ]; then
  PACMAN_PACKAGES+=("${TERM_SHELL_PACKAGES[@]}")
  if [ "$SELECTED_TERM_SHELL" = "zsh" ]; then
    PACMAN_PACKAGES+=(zsh zsh-autosuggestions zsh-syntax-highlighting)
    AUR_PACKAGES+=(oh-my-zsh-git)
  elif [ "$SELECTED_TERM_SHELL" = "fish" ]; then
    PACMAN_PACKAGES+=(fish)
  fi
fi

if [ "${DOT_WANT[KITTY]}" = true ]; then
  PACMAN_PACKAGES+=(kitty)
fi

if [ "${DOT_WANT[FONTCONFIG]}" = true ]; then
  PACMAN_PACKAGES+=(fontconfig)
fi

if [ "${DOT_WANT[YAZI]}" = true ]; then
  PACMAN_PACKAGES+=(yazi)
fi

if [ "${DOT_WANT[FASTFETCH]}" = true ]; then
  PACMAN_PACKAGES+=(fastfetch)
fi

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

# Declined optional groups are expected to be absent — surface them so the
# check doesn't look incomplete.
SKIPPED_GROUPS=()
if [ "${DOT_WANT[TERM_SHELL]}" = false ]; then
  SKIPPED_GROUPS+=("terminal shell (fish/zsh)")
fi
if [ "${DOT_WANT[KITTY]}" = false ]; then
  SKIPPED_GROUPS+=("kitty")
fi
if [ "${DOT_WANT[FONTCONFIG]}" = false ]; then
  SKIPPED_GROUPS+=("fontconfig")
fi
if [ "${DOT_WANT[YAZI]}" = false ]; then
  SKIPPED_GROUPS+=("yazi")
fi
if [ "${DOT_WANT[FASTFETCH]}" = false ]; then
  SKIPPED_GROUPS+=("fastfetch")
fi
if [ "${DOT_WANT[MATUGEN]}" = false ]; then
  SKIPPED_GROUPS+=("matugen theming")
fi
if [ ${#SKIPPED_GROUPS[@]} -gt 0 ]; then
  warn "Optional dot deps not installed (dotfiles not selected): ${SKIPPED_GROUPS[*]}"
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

if [ "$TAPES_MODE" = true ]; then
  echo ""
  echo -e "${BOLD}--- Tapes Dotfiles ---${NC}"
  echo ""
  deploy_tapes_dotfiles
else
  echo ""
  echo -e "${BOLD}--- Dotfiles ---${NC}"
  echo ""

  deploy_hypr_config || true

  if deploy_dot_group "matugen" "$PROJECT_ROOT/dots/matugen" "$HOME/.config/matugen" "MATUGEN"; then
    echo -e "${BOLD}--- papirus-folders sudoers (matugen post-hook) ---${NC}"
    setup_papirus_sudoers
    echo ""
  fi

  deploy_dot_group "fontconfig" "$PROJECT_ROOT/dots/fontconfig" "$HOME/.config/fontconfig" "FONTCONFIG" || true
  deploy_dot_group "kitty" "$PROJECT_ROOT/dots/kitty" "$HOME/.config/kitty" "KITTY" || true
  deploy_dot_group "foot" "$PROJECT_ROOT/dots/foot" "$HOME/.config/foot" "FOOT" || true
  deploy_dot_group "yazi" "$PROJECT_ROOT/dots/yazi" "$HOME/.config/yazi" "YAZI" || true

  # Thunar + XFCE4 deployed together (Thunar prefs span both dirs)
  if [ "${DOT_WANT[THUNAR]}" = true ]; then
    install_config "$PROJECT_ROOT/dots/Thunar" "$HOME/.config/Thunar" "copy"
    echo ""
    install_config "$PROJECT_ROOT/dots/xfce4" "$HOME/.config/xfce4" "copy"
    echo ""
    if command -v xdg-mime >/dev/null 2>&1; then
      xdg-mime default thunar.desktop inode/directory 2>/dev/null &&
        ok "Thunar set as default directory handler" ||
        warn "Could not set Thunar as default directory handler"
    fi
    echo ""
  else
    info "Skipping thunar+xfce4 (not selected)"
    echo ""
  fi

  # Terminal shell config (fish or zsh)
  if [ "${DOT_WANT[TERM_SHELL]}" = true ]; then
    echo ""
    if [ "$SELECTED_TERM_SHELL" = "fish" ]; then
      install_config "$PROJECT_ROOT/dots/fish" "$HOME/.config/fish" "copy"
      if [ -f "$BACKUP_DIR/fish/fish_variables" ] && [ ! -f "$HOME/.config/fish/fish_variables" ]; then
        cp "$BACKUP_DIR/fish/fish_variables" "$HOME/.config/fish/fish_variables" 2>/dev/null || true
      fi
      setup_default_shell "fish"
    elif [ "$SELECTED_TERM_SHELL" = "zsh" ]; then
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
    fi
    echo ""
  else
    info "Skipping terminal shell (fish/zsh) (not selected)"
    echo ""
  fi

  deploy_dot_group "fastfetch" "$PROJECT_ROOT/dots/fastfetch" "$HOME/.config/fastfetch" "FASTFETCH" || true
fi

if command -v fc-cache &>/dev/null; then
  fc-cache -f
  ok "Font cache refreshed"
else
  warn "fc-cache not found, skipping font cache refresh"
fi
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

if [ "$TAPES_MODE" = true ]; then
  tapes_cmd="tapes-v2"
  command -v tapes &>/dev/null && tapes_cmd="tapes"
  echo -e "${CYAN}${BOLD}To activate your dotfiles with tapes, run:${NC}"
  echo -e "  ${BOLD}$tapes_cmd insert matushell${NC}"
  echo ""
fi
