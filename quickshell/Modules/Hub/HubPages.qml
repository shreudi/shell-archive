pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Animations
import qs.Modules.Hub

// Nexus Pages equivalent: hosts exactly one incubated top-level Hub page.
// Switching fades out, destroys the old page, and incubates the new one
// asynchronously via PageCompRegistry.
Item {
    id: root

    // --- Public API ---
    required property HubState hubState
    readonly property alias currentItem: root.currentPage

    // --- Local State ---
    property Item currentPage: null
    property int lastPageIdx: 0
    // Bumped on every loadPage call so late-completing incubators from a
    // previous load can detect they were superseded and discard their page.
    property int loadGeneration: 0

    // --- Functions ---
    // Visual nav order for slide direction: the user page sits above the tab
    // list (sidebar header), so it maps to -1 regardless of registry index.
    function navOrder(idx: int): int {
        return idx === PageRegistry.userPageIdx ? -1 : idx
    }

    function loadPage(idx: int, onReady: var): void {
        root.loadGeneration++

        if (root.currentPage) {
            root.currentPage.destroy()
            root.currentPage = null
        }

        const comp = PageCompRegistry.pageComps[idx] ?? null
        if (!comp) {
            MatusLogger.warn("Hub", "HubPages: no component for index " + idx)
            if (typeof onReady === "function")
                onReady()
            return
        }

        const incubator = comp.incubateObject(container)
        const generation = root.loadGeneration
        const attach = () => {
            // A newer loadPage call superseded this incubation — discard the
            // page instead of parenting a second child to the container.
            if (generation !== root.loadGeneration) {
                incubator.object.destroy()
                return
            }
            incubator.object.anchors.fill = container
            root.currentPage = incubator.object
            if (typeof onReady === "function")
                onReady()
        }

        if (incubator.status === Component.Ready) {
            attach()
        } else {
            incubator.onStatusChanged = status => {
                if (status === Component.Ready) {
                    attach()
                } else if (status === Component.Error) {
                    MatusLogger.error("Hub", "HubPages: failed to incubate page " + idx + " — " + incubator.errorString())
                    if (typeof onReady === "function")
                        onReady()
                }
            }
        }
    }

    // --- Child Objects ---
    Component.onCompleted: root.loadPage(root.hubState.currentPageIdx, null)

    // Container that fades during page transitions. The Translate transform
    // carries the directional slide offset without touching layout position.
    Item {
        id: container

        anchors.fill: parent

        transform: Translate {
            id: slide
        }
    }

    ParallelAnimation {
        id: enterAnim

        MatusAnim {
            target: container
            property: "opacity"
            to: 1
            type: MatusAnim.Emphasized
        }

        MatusAnim {
            target: slide
            property: "y"
            to: 0
            type: MatusAnim.Emphasized
        }
    }

    // Top-level navigation: fade out, swap page, fade in with a directional
    // vertical slide — later tabs enter from below, earlier from above.
    // Enter leg rides the Emphasized family; the exit fade stays effects.
    SequentialAnimation {
        id: switchAnim

        // Guard the outgoing page from navigation signals fired mid-swap
        // (e.g. deep links calling openSubPage right after a tab change).
        onStarted: root.hubState.pageTransitioning = true

        MatusAnim {
            target: container
            property: "opacity"
            to: 0
            type: MatusAnim.FastEffects
        }

        ScriptAction {
            script: {
                const nextIdx = root.hubState.currentPageIdx
                slide.y = (root.navOrder(nextIdx) > root.navOrder(root.lastPageIdx) ? 1 : -1) * Theming.spacingXl * 2
                root.lastPageIdx = nextIdx
                root.loadPage(nextIdx, () => {
                    root.hubState.pageTransitioning = false
                    enterAnim.restart()
                })
            }
        }
    }

    Connections {
        function onCurrentPageIdxChanged() {
            root.loadGeneration++
            switchAnim.restart()
        }

        target: root.hubState
    }
}
