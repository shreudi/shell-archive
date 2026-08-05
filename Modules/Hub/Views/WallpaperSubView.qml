pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
import Qt.labs.folderlistmodel
import Quickshell.Io
import qs.Core
import qs.Services
import qs.Components.Buttons
import qs.Components.Visual

Rectangle {
    id: root

    property var overlay: null
    property int activeProvider: 0

    signal backRequested

    color: "transparent"
    Layout.fillWidth: true
    Layout.fillHeight: true

    // Main column: header, provider pills, provider stack
    ColumnLayout {
        id: mainCol

        anchors.fill: parent
        spacing: Theming.spacingMd

        // Header: Back Button + Title
        RowLayout {
            Layout.fillWidth: true
            spacing: Theming.spacingSm

            MatusIconButton {
                iconName: "arrow_back"
                flat: true
                iconColor: Theming.primary
                onClicked: root.backRequested()
            }

            Text {
                text: "Select wallpaper"
                color: Theming.primary
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeHuge
                font.variableAxes: Theming.fontAxesDemiBold
                Layout.fillWidth: true
            }
        }

        // General section with Provider select pills
        ColumnLayout {
            Layout.fillWidth: true
            spacing: Theming.spacingSm

            RowLayout {
                spacing: Theming.spacingSm

                MatusButton {
                    text: "Local"
                    iconName: "folder_open"
                    active: root.activeProvider === 0
                    onClicked: root.activeProvider = 0
                }

                MatusButton {
                    text: "Wallhaven"
                    iconName: "explore"
                    active: root.activeProvider === 1
                    onClicked: root.activeProvider = 1
                }

                MatusButton {
                    text: "Wallpaper Engine"
                    iconName: "animation"
                    active: root.activeProvider === 2
                    onClicked: root.activeProvider = 2
                }

                MatusButton {
                    text: "Random"
                    iconName: "shuffle"
                    active: root.activeProvider === 3
                    onClicked: root.activeProvider = 3
                }
            }
        }

        // Provider Stack Layout
        StackLayout {
            id: providerStack

            Layout.fillWidth: true
            Layout.fillHeight: true
            currentIndex: root.activeProvider

            // Provider 0: Browse Local
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: Theming.spacingMd

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theming.spacingSm

                    Text {
                        text: "Local wallpapers"
                        color: Theming.surfaceOn
                        opacity: Theming.opacitySecondary
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeNormal
                        font.variableAxes: Theming.fontAxesMedium
                        Layout.fillWidth: true
                    }

                    // Folder selector — shows all added folders; click to switch grid source.
                    MatusSplitButton {
                        id: folderSplitBtn

                        mode: MatusSplitButton.Mode.TextOnly
                        leftOpensMenu: true
                        menuWidth: 320
                        menuOnTop: false
                        type: MatusSplitButton.Type.Tonal
                        model: MatusWallpaperService.directoryModel.length > 0 ? MatusWallpaperService.directoryModel : [
                            {
                                "text": "Default (~/Pictures/Wallpapers)",
                                "value": ""
                            }
                        ]
                        currentIndex: MatusWallpaperService.selectedDirectoryIndex
                        enabled: MatusWallpaperService.directoryModel.length > 0
                        onSelected: function (index) {
                            MatusWallpaperService.selectDirectory(index);
                        }
                    }

                    // Add folder — opens GTK folder picker via yad.
                    MatusButton {
                        iconName: "create_new_folder"
                        text: "Add"
                        customColor: Theming.secondaryContainer
                        customTextColor: Theming.secondaryContainerOn
                        onClicked: {
                            MatusLogger.log("Wp", "Opening folder picker");
                            folderPicker.running = true;
                        }
                    }

                    // Remove active folder.
                    MatusButton {
                        iconName: "folder_delete"
                        text: "Remove"
                        customColor: Theming.secondaryContainer
                        customTextColor: Theming.secondaryContainerOn
                        enabled: MatusWallpaperService.directoryModel.length > 0
                        onClicked: MatusWallpaperService.removeDirectory(MatusWallpaperService.selectedDirectoryIndex)
                    }

                    // GTK folder picker process (yad). Closes the overlay only when
                    // yad actually starts (onStarted), so a missing yad binary won't
                    // leave the overlay closed. Reopens after yad exits.
                    Process {
                        id: folderPicker

                        command: ["yad", "--file", "--directory", "--title=Pick wallpaper folder", "--width=850", "--height=550"]

                        stdout: StdioCollector {
                            onStreamFinished: {
                                var path = text.trim();
                                if (path.length > 0)
                                    MatusWallpaperService.addDirectory(path);
                            }
                        }

                        onStarted: if (root.overlay)
                            root.overlay.close()
                        onExited: function (exitCode) {
                            if (exitCode !== 0)
                                MatusLogger.log("Wp", "Folder picker cancelled (exit " + exitCode + ")");
                            if (root.overlay)
                                root.overlay.open();
                        }
                    }
                }

                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    // Wallpaper thumbnail grid
                    GridView {
                        id: grid

                        anchors.fill: parent
                        clip: true
                        flickableDirection: Flickable.VerticalFlick
                        maximumFlickVelocity: 8000
                        flickDeceleration: 800
                        leftMargin: Theming.spacingMd
                        rightMargin: scrollBar.implicitWidth
                        topMargin: Theming.spacingMd
                        bottomMargin: Theming.spacingMd
                        cellWidth: Math.floor((width - leftMargin - rightMargin) / 3)
                        cellHeight: Math.floor(cellWidth * 0.6)

                        model: FolderListModel {
                            folder: MatusWallpaperService.effectiveDirectory
                            nameFilters: ["*.jpg", "*.jpeg", "*.png", "*.webp", "*.avif"]
                            showDirs: false
                            showDotAndDotDot: false
                            sortCaseSensitive: false
                        }

                        delegate: Item {
                            id: wpDelegate

                            required property url fileUrl
                            required property int index

                            width: GridView.view.cellWidth - Theming.spacingMd
                            height: GridView.view.cellHeight - Theming.spacingMd

                            Rectangle {
                                id: thumb

                                anchors.fill: parent
                                radius: Theming.radiusMd
                                clip: true
                                color: Theming.surfaceContainerHigh
                                scale: thumbMouse.containsMouse ? 1.02 : 1.0
                                z: thumbMouse.containsMouse ? 1 : 0

                                Behavior on scale {
                                    NumberAnimation {
                                        duration: Theming.motionDurationFastEffects
                                        easing.bezierCurve: Theming.motionCurveFastEffects
                                    }
                                }

                                MaterialLoadingIndicator {
                                    anchors.centerIn: parent
                                    implicitSize: Math.min(thumb.width, thumb.height) - Theming.spacingMd
                                    loading: thumbImage.status === Image.Loading
                                    visible: loading
                                }

                                Rectangle {
                                    id: thumbMask

                                    anchors.fill: parent
                                    radius: thumb.radius
                                    visible: false
                                    layer.enabled: true
                                }

                                Item {
                                    id: thumbImageLayer

                                    anchors.fill: parent
                                    layer.enabled: true
                                    layer.effect: MultiEffect {
                                        maskEnabled: true
                                        maskSource: thumbMask
                                        maskThresholdMin: 0.5
                                        maskSpreadAtMin: 1.0
                                        brightness: thumbMouse.containsMouse ? 0.10 : 0.0

                                        Behavior on brightness {
                                            NumberAnimation {
                                                duration: Theming.motionDurationFastEffects
                                                easing.bezierCurve: Theming.motionCurveFastEffects
                                            }
                                        }
                                    }

                                    Image {
                                        id: thumbImage

                                        anchors.fill: parent
                                        source: MatusWallpaperService.thumbUrl(wpDelegate.fileUrl)
                                        fillMode: Image.PreserveAspectCrop
                                        asynchronous: true
                                        sourceSize.width: 400
                                        sourceSize.height: 400
                                        onStatusChanged: if (status === Image.Error) {
                                            source = wpDelegate.fileUrl;
                                            MatusWallpaperService.ensureThumb(wpDelegate.fileUrl);
                                        }
                                    }
                                }

                                Rectangle {
                                    anchors.top: parent.top
                                    anchors.right: parent.right
                                    anchors.margins: Theming.spacingSm
                                    width: Math.round(Theming.iconCircleSize * 0.75)
                                    height: width
                                    radius: width / 2
                                    color: Theming.primaryContainer
                                    visible: MatusWallpaperService.isCurrentWallpaper(wpDelegate.fileUrl)

                                    MatusIcon {
                                        anchors.centerIn: parent
                                        text: "check"
                                        color: Theming.primaryContainerOn
                                        font.pixelSize: Theming.iconSizeSm
                                    }
                                }

                                MouseArea {
                                    id: thumbMouse

                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: MatusWallpaperService.applyWallpaper(wpDelegate.fileUrl)
                                }
                            }
                        }

                        // Vertical scrollbar
                        ScrollBar.vertical: ScrollBar {
                            id: scrollBar

                            active: grid.moving || grid.contentHeight > grid.height
                            policy: ScrollBar.AsNeeded
                            implicitWidth: Theming.spacingMd
                            visible: grid.contentHeight > grid.height

                            contentItem: Rectangle {
                                radius: Theming.radiusHandle
                                color: Theming.outlineVariant
                                opacity: scrollBar.active ? Theming.opacitySecondary : 0

                                Behavior on opacity {
                                    NumberAnimation {
                                        duration: Theming.plainDurationShort3
                                    }
                                }
                            }
                        }
                    }

                    // Empty-state label when no images found
                    Text {
                        anchors.centerIn: parent
                        visible: grid.count === 0
                        text: "No images found in\n" + MatusWallpaperService.effectiveDirectory
                        color: Theming.surfaceVariantOn
                        horizontalAlignment: Text.AlignHCenter
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeSmall
                    }
                }
            }

            // Provider 1: Wallhaven (WIP)
            WipProvider {
                description: "Wallhaven integration is currently under development."
            }

            // Provider 2: Wallpaper Engine (WIP)
            WipProvider {
                description: "Wallpaper Engine integration is currently under development."
            }

            // Provider 3: Random (WIP)
            WipProvider {
                description: "Random wallpaper selection is currently under development."
            }
        }
    }

    // Local WIP placeholder for not-yet-implemented providers (Wallhaven, etc.).
    component WipProvider: Item {
        id: wip

        property string description: ""

        Layout.fillWidth: true
        Layout.fillHeight: true

        ColumnLayout {
            anchors.centerIn: parent
            spacing: Theming.spacingMd

            MatusIcon {
                text: "construction"
                color: Theming.primary
                font.pixelSize: Theming.iconSizeXXl * 2
                Layout.alignment: Qt.AlignHCenter
            }

            Text {
                text: "Work in Progress"
                color: Theming.surfaceOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeLarge
                font.variableAxes: Theming.fontAxesDemiBold
                Layout.alignment: Qt.AlignHCenter
            }

            Text {
                text: wip.description
                color: Theming.surfaceVariantOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSmall
                Layout.alignment: Qt.AlignHCenter
            }
        }
    }
}
