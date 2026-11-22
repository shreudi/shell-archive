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

    // --- Public API ---
    property bool isFloating: true

    // --- Local State ---
    readonly property HubState hubState: HubState {}
    readonly property var currentTone: hubState.viewMode === HubState.ViewMode.Chapter ? HubChapters.cardTone(hubState.currentChapterIdx) : null

    // Hyprland window address — captured from openwindow event on first open.
    // Used to match changefloatingmode events so external keybinds update the icon.
    property string windowAddress: ""

    // --- Functions ---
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

    // --- Bindings ---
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

    // --- Child Objects ---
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

        // 1. Home View: Header + Bento Grid
        Item {
            id: homeView

            anchors.fill: parent
            visible: opacity > 0.001
            enabled: root.hubState.viewMode === HubState.ViewMode.Home
            opacity: root.hubState.viewMode === HubState.ViewMode.Home ? 1.0 : 0.0
            scale: root.hubState.viewMode === HubState.ViewMode.Home ? 1.0 : 0.96
            transformOrigin: Item.Center

            Behavior on opacity {
                MatusAnim {
                    type: MatusAnim.DefaultEffects
                }
            }

            Behavior on scale {
                MatusAnim {
                    type: MatusAnim.FastSpatial
                }
            }

            ColumnLayout {
                anchors.fill: parent
                spacing: Math.round(18 * Theming.spacingMultiplier)

                HubHeader {
                    Layout.fillWidth: true
                    hubState: root.hubState
                }

                HubBentoGrid {
                    id: bentoGrid

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    hubState: root.hubState
                }

                HubFooter {
                    Layout.fillWidth: true
                }
            }
        }

        // 2. Search Results View: Header + Grouped Cards
        Item {
            id: searchView

            anchors.fill: parent
            visible: opacity > 0.001
            enabled: root.hubState.viewMode === HubState.ViewMode.Search
            opacity: root.hubState.viewMode === HubState.ViewMode.Search ? 1.0 : 0.0
            scale: root.hubState.viewMode === HubState.ViewMode.Search ? 1.0 : 0.97
            transformOrigin: Item.Center

            transform: Translate {
                id: searchSlide

                y: root.hubState.viewMode === HubState.ViewMode.Search ? 0 : Math.round(16 * Theming.paddingMultiplier)

                Behavior on y {
                    MatusAnim {
                        type: MatusAnim.FastSpatial
                    }
                }
            }

            Behavior on opacity {
                MatusAnim {
                    type: MatusAnim.DefaultEffects
                }
            }

            Behavior on scale {
                MatusAnim {
                    type: MatusAnim.FastSpatial
                }
            }

            ColumnLayout {
                anchors.fill: parent
                spacing: Math.round(24 * Theming.spacingMultiplier)

                HubHeader {
                    Layout.fillWidth: true
                    hubState: root.hubState
                }

                HubSearchResultsView {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    hubState: root.hubState
                }
            }
        }

        // 3. Chapter View: Navigation Header + 2-Column Hero & Content
        Item {
            id: chapterViewContainer

            anchors.fill: parent
            visible: opacity > 0.001
            enabled: root.hubState.viewMode === HubState.ViewMode.Chapter
            opacity: root.hubState.viewMode === HubState.ViewMode.Chapter ? 1.0 : 0.0
            scale: root.hubState.viewMode === HubState.ViewMode.Chapter ? 1.0 : 0.96
            transformOrigin: Item.Center

            transform: Translate {
                id: chapterSlide

                y: root.hubState.viewMode === HubState.ViewMode.Chapter ? 0 : Math.round(20 * Theming.paddingMultiplier)

                Behavior on y {
                    MatusAnim {
                        type: MatusAnim.FastSpatial
                    }
                }
            }

            Behavior on opacity {
                MatusAnim {
                    type: MatusAnim.DefaultEffects
                }
            }

            Behavior on scale {
                MatusAnim {
                    type: MatusAnim.FastSpatial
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
