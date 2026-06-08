#!/usr/bin/env fish

set -l hypr_conf ~/.config/hypr/hyprland.conf
set -l state_file ~/.config/hypr/.shell
set -l shells caelestia dms matus

set -l current_shell ""
if test -f $state_file
    set current_shell (cat $state_file | string trim)
end

# --- --off mode: disable all shells, use only binds.conf ---
if test "$argv[1]" = --off
    echo off >$state_file

    if test "$current_shell" = caelestia
        caelestia shell -k 2>/dev/null
    else if test "$current_shell" = dms
        dms kill 2>/dev/null
    else if test "$current_shell" = matus
        killall qs 2>/dev/null
    end

    # Ensure binds.conf is sourced, disable all shell binds
    sed -i "s|^# source = ./conf/keybinds/binds\.conf|source = ./conf/keybinds/binds.conf|" $hypr_conf
    for shell in $shells
        sed -i "s|^source = ./conf/keybinds/binds-$shell\.conf|# source = ./conf/keybinds/binds-$shell.conf|" $hypr_conf
    end

    # Disable all shell rules
    for shell in $shells
        sed -i "s|^source = ./conf/rules/rules-$shell\.conf|# source = ./conf/rules/rules-$shell.conf|" $hypr_conf
    end

    # Disable all shell env
    for shell in $shells
        sed -i "s|^source = ./conf/env/env-$shell\.conf|# source = ./conf/env/env-$shell.conf|" $hypr_conf
    end

    # Unset env vars at runtime
    set -Ux QT_QPA_PLATFORMTHEME ""
    set -Ux QT_QPA_PLATFORMTHEME_QT6 ""

    echo "Shell disabled (plain mode)"
    hyprctl reload
    exit
end

# --- Direct mode: --caelestia, --dms, or --matus ---
set -l new_shell ""
if test "$argv[1]" = --caelestia
    set new_shell caelestia
else if test "$argv[1]" = --dms
    set new_shell dms
else if test "$argv[1]" = --matus
    set new_shell matus
else
    # Toggle mode: cycle caelestia -> dms -> matus
    switch $current_shell
        case caelestia
            set new_shell dms
        case dms
            set new_shell matus
        case '*'
            set new_shell caelestia
    end
end

echo $new_shell >$state_file

# Kill old shell processes
if test "$current_shell" = caelestia
    caelestia shell -k 2>/dev/null
else if test "$current_shell" = dms
    dms kill 2>/dev/null
else if test "$current_shell" = matus
    killall qs 2>/dev/null
end

# Ensure binds.conf is sourced, toggle shell binds on top
sed -i "s|^# source = ./conf/keybinds/binds\.conf|source = ./conf/keybinds/binds.conf|" $hypr_conf
for shell in $shells
    if test "$shell" = "$new_shell"
        sed -i "s|^# source = ./conf/keybinds/binds-$shell\.conf|source = ./conf/keybinds/binds-$shell.conf|" $hypr_conf
    else
        sed -i "s|^source = ./conf/keybinds/binds-$shell\.conf|# source = ./conf/keybinds/binds-$shell.conf|" $hypr_conf
    end
end

# Toggle rules
for shell in $shells
    if test "$shell" = "$new_shell"
        sed -i "s|^# source = ./conf/rules/rules-$shell\.conf|source = ./conf/rules/rules-$shell.conf|" $hypr_conf
    else
        sed -i "s|^source = ./conf/rules/rules-$shell\.conf|# source = ./conf/rules/rules-$shell.conf|" $hypr_conf
    end
end

# Toggle env
for shell in $shells
    if test "$shell" = "$new_shell"
        sed -i "s|^# source = ./conf/env/env-$shell\.conf|source = ./conf/env/env-$shell.conf|" $hypr_conf
    else
        sed -i "s|^source = ./conf/env/env-$shell\.conf|# source = ./conf/env/env-$shell.conf|" $hypr_conf
    end
end

# Set env vars at runtime
if test "$new_shell" = dms
    set -Ux QT_QPA_PLATFORMTHEME qt6ct
    set -Ux QT_QPA_PLATFORMTHEME_QT6 qt6ct
else if test "$new_shell" = caelestia
    set -Ux QT_QPA_PLATFORMTHEME qtengine
    set -Ux QT_QPA_PLATFORMTHEME_QT6 qtengine
end

hyprctl reload

# Start new shell
if test "$new_shell" = caelestia
    caelestia shell -d &
else if test "$new_shell" = dms
    dms run -d &
else if test "$new_shell" = matus
    qs -c Matushell -d
end
disown

echo "Switched to $new_shell"
