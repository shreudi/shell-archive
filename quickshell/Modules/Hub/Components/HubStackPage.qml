pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import Quickshell
import qs.Core
import qs.Components.Animations
import qs.Modules.Hub

// HubStackPage: StackView managing overview and subpages for a single chapter.
// Replays the subpage navigation depth from HubState when recreated.
StackView {
    id: root

    // --- Public API ---
    default property list<Component> pages
    // Chapter index corresponding to HubChapters (0 to 8).
    property int chapterIdx: -1
    property alias pageIdx: root.chapterIdx

    // --- Local State ---
    readonly property HubState hubState: QsWindow.window?.hubState ?? null
    property int currentSubIdx: 0
    property int navDirection: 1

    // --- Functions ---
    function openSubPage(idx: int, immediate: bool): void {
        if (root.chapterIdx >= 0 && root.hubState && root.hubState.currentChapterIdx !== root.chapterIdx)
            return
        const page = root.pages[idx]
        if (!page) {
            MatusLogger.warn("Hub", "HubStackPage: invalid sub-page index " + idx)
            root.hubState?.closeSubPage()
            return
        }

        root.navDirection = idx >= root.currentSubIdx ? 1 : -1
        root.currentSubIdx = idx

        const stackDepth = root.hubState?.subPageIdxStack?.length ?? 1

        if (root.depth > 1 && stackDepth <= 1) {
            // Sibling subpage switch: replace the current subpage directly without flashing home
            replace(page, immediate ? StackView.Immediate : StackView.ReplaceTransition)
        } else {
            // New subpage push from Overview or deeper nested drilldown
            push(page, immediate ? StackView.Immediate : StackView.PushTransition)
        }
    }

    function popToHome(immediate: bool): void {
        if (root.depth > 1) {
            root.currentSubIdx = 0
            root.pop(null, immediate ? StackView.Immediate : StackView.PopTransition)
        }
    }

    function replayFromState(): void {
        if (root.depth > 0 || !root.hubState)
            return
        if (root.chapterIdx >= 0 && root.hubState.currentChapterIdx !== root.chapterIdx)
            return

        // Push index 0 (the home view) and target subpage atomically if one is queued
        const stackItems = [root.pages[0]]
        const stackIndices = root.hubState.subPageIdxStack ?? []
        for (let i = 0; i < stackIndices.length; i++) {
            const idx = stackIndices[i]
            if (root.pages[idx]) {
                stackItems.push(root.pages[idx])
                root.currentSubIdx = idx
            }
        }

        if (stackItems.length === 1) {
            push(stackItems[0], StackView.Immediate)
        } else {
            push(stackItems, StackView.Immediate)
        }
    }

    // --- Bindings ---
    clip: busy

    // Forward/backward navigation: horizontal slide + fade on the Emphasized
    // spline with Material 3 shared-axis offset
    pushEnter: Transition {
        ParallelAnimation {
            MatusAnim {
                property: "opacity"
                from: 0
                to: 1
                type: MatusAnim.Emphasized
            }

            MatusAnim {
                property: "x"
                from: Math.round(32 * Theming.paddingMultiplier)
                to: 0
                type: MatusAnim.Emphasized
            }
        }
    }

    pushExit: Transition {
        ParallelAnimation {
            MatusAnim {
                property: "opacity"
                from: 1
                to: 0
                type: MatusAnim.FastEffects
            }

            MatusAnim {
                property: "x"
                from: 0
                to: -Math.round(24 * Theming.paddingMultiplier)
                type: MatusAnim.FastSpatial
            }
        }
    }

    popEnter: Transition {
        ParallelAnimation {
            MatusAnim {
                property: "opacity"
                from: 0
                to: 1
                type: MatusAnim.Emphasized
            }

            MatusAnim {
                property: "x"
                from: -Math.round(24 * Theming.paddingMultiplier)
                to: 0
                type: MatusAnim.Emphasized
            }
        }
    }

    popExit: Transition {
        ParallelAnimation {
            MatusAnim {
                property: "opacity"
                from: 1
                to: 0
                type: MatusAnim.FastEffects
            }

            MatusAnim {
                property: "x"
                from: 0
                to: Math.round(32 * Theming.paddingMultiplier)
                type: MatusAnim.FastSpatial
            }
        }
    }

    replaceEnter: Transition {
        ParallelAnimation {
            MatusAnim {
                property: "opacity"
                from: 0
                to: 1
                type: MatusAnim.Emphasized
            }

            MatusAnim {
                property: "y"
                from: root.navDirection >= 0 ? Math.round(24 * Theming.paddingMultiplier) : -Math.round(24 * Theming.paddingMultiplier)
                to: 0
                type: MatusAnim.Emphasized
            }
        }
    }

    replaceExit: Transition {
        ParallelAnimation {
            MatusAnim {
                property: "opacity"
                from: 1
                to: 0
                type: MatusAnim.FastEffects
            }

            MatusAnim {
                property: "y"
                from: 0
                to: root.navDirection >= 0 ? -Math.round(18 * Theming.paddingMultiplier) : Math.round(18 * Theming.paddingMultiplier)
                type: MatusAnim.FastSpatial
            }
        }
    }

    // --- Child Objects ---
    Component.onCompleted: root.replayFromState()

    // Window scope can resolve after completion — replay once it does.
    onHubStateChanged: root.replayFromState()

    Connections {
        function onSubPageOpened(idx: int) {
            root.openSubPage(idx, false)
        }

        function onSubPageClosed() {
            if (root.depth > 1)
                root.pop()
        }

        function onSubPagesReset() {
            root.popToHome(false)
        }

        // Ignore navigation while a top-level page swap is in flight — the
        // outgoing page must not react before it is destroyed. Null-safe:
        // hubState resolves from the window scope, which may not exist yet
        // during incubation (enabled stays true; target is null anyway).
        enabled: !root.hubState?.pageTransitioning && (root.chapterIdx < 0 || !root.hubState || root.hubState.currentChapterIdx === root.chapterIdx)
        target: root.hubState
    }
}
