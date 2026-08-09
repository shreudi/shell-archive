# KDE / KWin / QtEngine Integration
MATUSHELL_COLORS="$HOME/.config/qtengine/matushell.colors"
KDEGLOBALS="$HOME/.config/kdeglobals"

if [ -f "$MATUSHELL_COLORS" ]; then
  # Sync Matugen-generated colors into kdeglobals so KWin & Plasma read the [WM] section
  cp "$MATUSHELL_COLORS" "$KDEGLOBALS"

  # Register scheme locally for standard KDE components
  mkdir -p "$HOME/.local/share/color-schemes"
  cp "$MATUSHELL_COLORS" "$HOME/.local/share/color-schemes/Matushell.colors"

  # If KWin is running, force it to reconfigure and repaint Darkly title bars live
  if pgrep -x "kwin_wayland" >/dev/null || pgrep -x "kwin_x11" >/dev/null; then
    qdbus org.kde.KWin /KWin org.kde.KWin.reconfigure 2>/dev/null || true
  fi

  # Broadcast KGlobalSettings change for any legacy KDE applications
  dbus-send --session --type=method_call --dest=org.kde.KGlobalSettings \
    /KGlobalSettings org.kde.KGlobalSettings.notifyChange int32:0 int32:0 2>/dev/null || true

  # If PlasmaShell is running, trigger a quick internal theme refresh to drop SVG caches
  if pgrep -x "plasmashell" >/dev/null; then
    dbus-send --session --dest=org.kde.plasmashell /PlasmaShell \
      org.kde.PlasmaShell.evaluateScript 'string:var t = theme.currentTheme; theme.currentTheme = ""; theme.currentTheme = t;' 2>/dev/null || true
  fi
fi
