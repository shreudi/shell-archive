pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import qs.Core
import qs.Components.Animations
import qs.Components.Overlays
import qs.Modules.Hub
import qs.Modules.Hub.Components

// Hub — Desktop Settings Hub window backed by MatusFloatingWindow.
// Hosts KiiteShell's Garden Chapters: Home Bento Grid, Two-Column Chapter View, and Interactive Search.
MatusFloatingWindow {
    id: root

    property bool isFloating: true

    readonly property HubState hubState: HubState {}
    readonly property var currentTone: hubState.viewMode === HubState.ViewMode.Chapter ? HubChapters.cardTone(hubState.currentChapterIdx) : null

    // Hyprland window address — captured from openwindow event on first open.
    // Used to match changefloatingmode events so external keybinds update the icon.
    property string windowAddress: ""

    function toggleWallpaperPicker(): void {
        const onWallpaperPicker = root.hubState.viewMode === HubState.ViewMode.Chapter && root.hubState.currentChapterIdx === 0 && root.hubState.currentSubPageIdx === 0
        if (root.isOpen && onWallpaperPicker) {
            root.close()
        } else {
            root.hubState.openChapter(0, 0)
            if (!root.isOpen)
                root.open()
        }
    }

    function toggleWidgetSettings(subPageIdx: var): void {
        const onTarget = root.hubState.viewMode === HubState.ViewMode.Chapter && root.hubState.currentChapterIdx === 1
        if (root.isOpen && onTarget && (typeof subPageIdx === "undefined" || subPageIdx < 0)) {
            root.close()
        } else {
            let targetSub = -1
            if (typeof subPageIdx === "number" && subPageIdx >= 0) {
                const subs = HubChapters.chapters[1]?.subpages ?? []
                for (let i = 0; i < subs.length; i++) {
                    if (subs[i].pageCompId === subPageIdx) {
                        targetSub = i
                        break
                    }
                }
            }
            root.hubState.openChapter(1, targetSub)
            if (!root.isOpen)
                root.open()
        }
    }

    title: "matushell:hub"
    visible: false
    implicitWidth: 1240
    implicitHeight: 800
    enableShadow: false
    minimumSize: Qt.size(960, 640)

    onVisibleChanged: {
        if (visible)
            isFloating = true
    }

    onCloseFinished: {
        try {
            if (chapterView && chapterView.currentItem && chapterView.currentItem.currentItem && typeof chapterView.currentItem.currentItem.resetDropdowns === "function")
                chapterView.currentItem.currentItem.resetDropdowns()
        } catch (e) {}
        root.hubState.openHome()
    }

    // Listen for Hyprland window events to track float state from external keybinds
    Connections {
        function onRawEvent(event) {
            if (event.name === "openwindow") {
                // data format: "address,workspacename,class,title"
                var parts = event.data.split(",")
                if (parts.length >= 4 && parts.slice(3).join(",") === "matushell:hub")
                    root.windowAddress = parts[0]
            } else if (event.name === "changefloatingmode" && root.windowAddress !== "") {
                // data format: "address,1" (1=floating) or "address,0" (tiled)
                var parts = event.data.split(",")
                if (parts[0] === root.windowAddress)
                    root.isFloating = parts[1] === "1"
            }
        }

        target: Hyprland
    }

    // Main window viewport
    Item {
        anchors.fill: parent
        anchors.leftMargin: Math.round(40 * Theming.paddingMultiplier)
        anchors.rightMargin: Math.round(40 * Theming.paddingMultiplier)
        anchors.topMargin: Math.round(34 * Theming.paddingMultiplier)
        anchors.bottomMargin: Math.round(34 * Theming.paddingMultiplier)
        clip: true

        // 1. Home & Search View (shared HubHeader at top)
        Item {
            id: homeView

            readonly property bool active: root.hubState.viewMode === HubState.ViewMode.Home || root.hubState.viewMode === HubState.ViewMode.Search

            anchors.fill: parent
            visible: opacity > 0.001
            enabled: active
            opacity: active ? 1.0 : 0.0

            transform: Translate {
                id: homeSlide

                x: root.hubState.viewMode === HubState.ViewMode.Chapter ? -Math.round(40 * Theming.paddingMultiplier) : 0

                Behavior on x {
                    MatusAnim {
                        type: homeView.active ? MatusAnim.Standard : MatusAnim.StandardSmall
                    }
                }
            }

            Behavior on opacity {
                MatusAnim {
                    type: homeView.active ? MatusAnim.DefaultEffects : MatusAnim.FastEffects
                }
            }

            ColumnLayout {
                anchors.fill: parent
                spacing: Math.round(18 * Theming.spacingMultiplier)

                HubHeader {
                    Layout.fillWidth: true
                    Layout.fillHeight: false
                    hubState: root.hubState
                }

                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    // Bento Grid (Home mode)
                    Item {
                        id: bentoGridContainer

                        readonly property bool isHome: root.hubState.viewMode === HubState.ViewMode.Home

                        anchors.fill: parent
                        visible: opacity > 0.001
                        enabled: isHome
                        opacity: isHome ? 1.0 : 0.0

                        transform: Translate {
                            y: bentoGridContainer.isHome ? 0 : Math.round(16 * Theming.paddingMultiplier)

                            Behavior on y {
                                MatusAnim {
                                    type: MatusAnim.Standard
                                }
                            }
                        }

                        Behavior on opacity {
                            MatusAnim {
                                type: MatusAnim.FastEffects
                            }
                        }

                        HubBentoGrid {
                            id: bentoGrid

                            anchors.fill: parent
                            hubState: root.hubState
                        }
                    }

                    // Search Results (Search mode)
                    Item {
                        id: searchResultsContainer

                        readonly property bool isSearch: root.hubState.viewMode === HubState.ViewMode.Search

                        anchors.fill: parent
                        visible: opacity > 0.001
                        enabled: isSearch
                        opacity: isSearch ? 1.0 : 0.0

                        transform: Translate {
                            y: searchResultsContainer.isSearch ? 0 : Math.round(16 * Theming.paddingMultiplier)

                            Behavior on y {
                                MatusAnim {
                                    type: MatusAnim.Standard
                                }
                            }
                        }

                        Behavior on opacity {
                            MatusAnim {
                                type: MatusAnim.FastEffects
                            }
                        }

                        HubSearchResultsView {
                            anchors.fill: parent
                            hubState: root.hubState
                        }
                    }
                }

                HubFooter {
                    Layout.fillWidth: true
                    visible: root.hubState.viewMode === HubState.ViewMode.Home
                }
            }
        }

        // 2. Chapter View: Navigation Header + 2-Column Hero & Content
        Item {
            id: chapterViewContainer

            readonly property bool active: root.hubState.viewMode === HubState.ViewMode.Chapter

            anchors.fill: parent
            visible: opacity > 0.001
            enabled: active
            opacity: active ? 1.0 : 0.0

            transform: Translate {
                id: chapterSlide

                x: chapterViewContainer.active ? 0 : Math.round(48 * Theming.paddingMultiplier)

                Behavior on x {
                    MatusAnim {
                        type: chapterViewContainer.active ? MatusAnim.Standard : MatusAnim.StandardSmall
                    }
                }
            }

            Behavior on opacity {
                MatusAnim {
                    type: chapterViewContainer.active ? MatusAnim.DefaultEffects : MatusAnim.FastEffects
                }
            }

            HubChapterView {
                id: chapterView

                anchors.fill: parent
                hubState: root.hubState
            }
        }
    }
}
