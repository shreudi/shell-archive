pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Shapes
import qs.Modules.Drawers.Widgets.Launcher.Views

// Launcher command registry — the plugin point for ">commands".
//
// To add a command, append an entry to `commands`:
//   - Every command: `name` (unique, matches its ">name" shorthand),
//     `description`, `icon` (Material Symbols name), `shape`
//     (MaterialShape.Shape for the search-icon morph), `shorthands`
//     (extra ">aliases"; name is always an implicit shorthand).
//   - View command: `view` (a Component) + optional `placeholder` for the
//     search field. The view implements the launcher view contract
//     (see the LauncherContent.qml header).
//   - Action command: `action` (a function). Runs on Enter/click and closes
//     the launcher. Action commands don't auto-switch while typing — they
//     appear as suggestions in ">command" mode.
QtObject {
    id: root

    // --- Public API ---
    property Component clipboardView: ClipboardView {}
    property Component emojiView: EmojiView {}
    property Component calculatorView: CalculatorView {}

    // For Plugins:
    // In the future action could be an exec detached instead
    // view could be pluginable allowing user to create custom views for example
    readonly property var commands: [
        {
            "name": "clipboard",
            "description": "Browse clipboard history",
            "icon": "content_paste",
            "shape": MaterialShape.Shape.Ghostish,
            "placeholder": "Search clipboard...",
            "shorthands": ["clip", "clipboard"],
            "view": clipboardView
        },
        {
            "name": "emoji",
            "description": "Search and copy emojis",
            "icon": "mood",
            "shape": MaterialShape.Shape.Sunny,
            "placeholder": "Search emojis...",
            "shorthands": ["emoji"],
            "view": emojiView
        },
        {
            "name": "calculator",
            "description": "Evaluate math expressions",
            "icon": "calculate",
            "shape": MaterialShape.Shape.PixelCircle,
            "placeholder": "Type a math expression...",
            "shorthands": ["calc", "calculator"],
            "view": calculatorView
        },
        {
            "name": "settings",
            "description": "Open the settings hub",
            "icon": "settings",
            "shape": MaterialShape.Shape.Cookie9Sided,
            "shorthands": ["settings", "config"],
            "action": () => MatusOverlays.toggleHub()
        }
    ]

    // Search-icon shape for modes without an active command (apps, ">browse").
    readonly property int defaultShape: MaterialShape.Shape.Cookie6Sided

    function byName(name) {
        return commands.find(cmd => cmd.name === name) || null;
    }

    // Detects ">shorthand [arg]" input and maps it to a matching view command.
    // Action commands are skipped — they run from the suggestion list on Enter.
    function matchShorthand(text) {
        if (!text || text.charAt(0) !== '>')
            return null;

        for (let i = 0; i < commands.length; i++) {
            const cmd = commands[i];
            if (cmd.action)
                continue;
            const shorthands = cmd.shorthands || [cmd.name];
            for (let j = 0; j < shorthands.length; j++) {
                const prefix = ">" + shorthands[j];
                if (text.indexOf(prefix) !== 0)
                    continue;
                const nextChar = text.length > prefix.length ? text.charAt(prefix.length) : "";
                // Only switch when the prefix ends the text, hits a space, or
                // starts a math char (so ">calc" doesn't hijack ">calculator").
                const shouldSwitch = nextChar === "" || nextChar === " " || /[0-9().,+\-*/%^]/.test(nextChar);
                if (!shouldSwitch)
                    continue;
                let expr = text.substring(prefix.length);
                if (expr.indexOf(" ") === 0)
                    expr = expr.substring(1);
                return {
                    "command": cmd,
                    "arg": expr
                };
            }
        }

        return null;
    }
}
