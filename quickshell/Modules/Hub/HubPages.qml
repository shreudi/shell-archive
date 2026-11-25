pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Animations
import qs.Modules.Hub

// Dynamic chapter content incubator for HubChapterContent.
Item {
    id: root

    required property HubState hubState
    readonly property alias currentItem: root._currentPage

    property Item _currentPage: null
    property int _lastChapterIdx: -1
    property int _loadGeneration: 0
    property bool _loadingPage: false

    function _loadPage(idx: int, onReady: var): void {
        root._loadGeneration++
        root._loadingPage = false

        if (root._currentPage) {
            root._currentPage.destroy()
            root._currentPage = null
        }

        const comp = PageCompRegistry.pageComps[idx] ?? null
        if (!comp) {
            MatusLogger.warn("Hub", "HubPages: no component for chapter index " + idx)
            if (typeof onReady === "function")
                onReady()
            else
                root.hubState.pageTransitioning = false
            return
        }

        const incubator = comp.incubateObject(container)
        const generation = root._loadGeneration
        const attach = () => {
            if (generation !== root._loadGeneration) {
                if (incubator.object)
                    incubator.object.destroy()
                if (!switchAnim.running && !root._loadingPage)
                    root.hubState.pageTransitioning = false
                return
            }
            root._loadingPage = false
            incubator.object.anchors.fill = container
            root._currentPage = incubator.object
            if (typeof onReady === "function")
                onReady()
        }

        if (incubator.status === Component.Ready) {
            attach()
        } else {
            root._loadingPage = true
            incubator.onStatusChanged = status => {
                if (status === Component.Ready) {
                    attach()
                } else if (status === Component.Error) {
                    if (generation !== root._loadGeneration) {
                        if (!switchAnim.running && !root._loadingPage)
                            root.hubState.pageTransitioning = false
                        return
                    }
                    root._loadingPage = false
                    MatusLogger.error("Hub", "HubPages: failed to incubate chapter page " + idx + " — " + incubator.errorString())
                    if (typeof onReady === "function")
                        onReady()
                    else
                        root.hubState.pageTransitioning = false
                }
            }
        }
    }

    function _syncChapter(animate: bool): void {
        if (root.hubState.viewMode !== HubState.ViewMode.Chapter) {
            if (switchAnim.running || root.hubState.pageTransitioning || root._loadingPage) {
                root._loadGeneration++
                switchAnim.stop()
                enterAnim.stop()
                container.opacity = 1
                slide.y = 0
                root._loadingPage = false
                root.hubState.pageTransitioning = false
            }
            return
        }

        const nextIdx = root.hubState.currentChapterIdx
        if (root._currentPage && root._lastChapterIdx === nextIdx)
            return
        if (!animate || !root._currentPage || !root.visible || !container.visible) {
            switchAnim.stop()
            enterAnim.stop()
            container.opacity = 1
            slide.y = 0
            root._lastChapterIdx = nextIdx
            root.hubState.pageTransitioning = false
            root._loadPage(nextIdx, null)
            return
        }

        root._loadGeneration++
        switchAnim.restart()
    }

    Component.onCompleted: root._syncChapter(false)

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
                slide.y = (nextIdx >= root._lastChapterIdx ? 1 : -1) * Math.round(24 * Theming.paddingMultiplier)
                root._lastChapterIdx = nextIdx
                root._loadPage(nextIdx, () => {
                    root.hubState.pageTransitioning = false
                    enterAnim.restart()
                })
            }
        }
    }

    Connections {
        function onCurrentChapterIdxChanged() {
            root._syncChapter(true)
        }

        function onViewModeChanged() {
            root._syncChapter(false)
        }

        target: root.hubState
    }
}
