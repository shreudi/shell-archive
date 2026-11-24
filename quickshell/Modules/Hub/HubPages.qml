pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Animations
import qs.Modules.Hub

// Dynamic chapter content incubator for HubChapterContent.
Item {
    id: root

    required property HubState hubState
    readonly property alias currentItem: root.currentPage

    property Item currentPage: null
    property int lastChapterIdx: 0
    property int loadGeneration: 0

    function loadPage(idx: int, onReady: var): void {
        root.loadGeneration++

        if (root.currentPage) {
            root.currentPage.destroy()
            root.currentPage = null
        }

        const comp = PageCompRegistry.pageComps[idx] ?? null
        if (!comp) {
            MatusLogger.warn("Hub", "HubPages: no component for chapter index " + idx)
            if (typeof onReady === "function")
                onReady()
            return
        }

        const incubator = comp.incubateObject(container)
        const generation = root.loadGeneration
        const attach = () => {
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
                    MatusLogger.error("Hub", "HubPages: failed to incubate chapter page " + idx + " — " + incubator.errorString())
                    if (typeof onReady === "function")
                        onReady()
                }
            }
        }
    }

    Component.onCompleted: root.loadPage(root.hubState.currentChapterIdx, null)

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

    SequentialAnimation {
        id: switchAnim

        onStarted: root.hubState.pageTransitioning = true

        MatusAnim {
            target: container
            property: "opacity"
            to: 0
            type: MatusAnim.FastEffects
        }

        ScriptAction {
            script: {
                const nextIdx = root.hubState.currentChapterIdx
                slide.y = (nextIdx >= root.lastChapterIdx ? 1 : -1) * Math.round(24 * Theming.paddingMultiplier)
                root.lastChapterIdx = nextIdx
                root.loadPage(nextIdx, () => {
                    root.hubState.pageTransitioning = false
                    enterAnim.restart()
                })
            }
        }
    }

    Connections {
        function onCurrentChapterIdxChanged() {
            root.loadGeneration++
            switchAnim.restart()
        }

        target: root.hubState
    }
}
