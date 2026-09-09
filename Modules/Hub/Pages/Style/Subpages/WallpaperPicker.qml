pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
import Qt.labs.folderlistmodel
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Buttons
import qs.Components.Inputs
import qs.Components.Shapes
import qs.Components.Visual
import qs.Modules.Hub.Components

HubPageBase {
    id: root

    property int activeProvider: 0
    property string searchQuery: ""
    property string typedQuery: ""

    title: "Select wallpaper"
    isSubPage: true
    useScrollView: false

    bodyChildren: [
        // Focus-stealer background MouseArea
        MouseArea {
            anchors.fill: parent
            onClicked: root.forceActiveFocus()
        },

        // Main column: provider pills, provider stack
        ColumnLayout {
            id: mainCol

            anchors.fill: parent
            spacing: Theming.spacingMd

            // General section with Provider select pills (centered)
            MatusConnectedButton {
                Layout.alignment: Qt.AlignHCenter
                model: [
                    {
                        text: "Local",
                        icon: "folder_open"
                    },
                    {
                        text: "Wallhaven",
                        icon: "explore"
                    },
                    {
                        text: "Wallpaper Engine",
                        icon: "animation"
                    }
                ]
                currentIndex: root.activeProvider
                onSelected: function (index) {
                    root.activeProvider = index;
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

                        StyledTextInput {
                            id: searchInput

                            Layout.fillWidth: true
                            inputRadius: searchInput.implicitHeight / 2
                            showUnfocusedBorder: false
                            text: root.typedQuery
                            textInput.anchors.leftMargin: Theming.spacingLg
                            textInput.anchors.rightMargin: root.typedQuery !== "" ? Math.round(36 * Theming.paddingMultiplier) : Theming.spacingLg
                            onTextEdited: function (newText) {
                                root.typedQuery = newText;
                                searchDebounce.schedule();
                            }

                            Keys.onEscapePressed: function (event) {
                                searchDebounce.stop();
                                root.typedQuery = "";
                                root.searchQuery = "";
                                searchInput.text = "";
                                root.forceActiveFocus();
                                event.accepted = true;
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: Theming.spacingLg
                                anchors.rightMargin: Theming.spacingLg
                                spacing: Theming.spacingSm
                                visible: searchInput.text === "" && !searchInput.textInput.activeFocus

                                MatusIcon {
                                    text: "search"
                                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                                    font.pixelSize: Theming.iconSize
                                    Layout.alignment: Qt.AlignVCenter
                                }

                                Text {
                                    text: "Search wallpapers..."
                                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                                    font.family: Theming.fontFamily
                                    font.pixelSize: Theming.fontSizeNormal
                                    Layout.fillWidth: true
                                    Layout.alignment: Qt.AlignVCenter
                                }
                            }

                            MatusIconButton {
                                visible: root.typedQuery !== ""
                                iconName: "close"
                                anchors.right: parent.right
                                anchors.rightMargin: Theming.spacingSm
                                anchors.verticalCenter: parent.verticalCenter
                                buttonSize: Theming.iconSizeXXl
                                iconSize: Theming.iconSize
                                onClicked: {
                                    searchDebounce.stop();
                                    root.typedQuery = "";
                                    root.searchQuery = "";
                                    searchInput.text = "";
                                }
                            }
                        }

                        // Folder selector — shows all added folders; click to switch grid source.
                        MatusSplitButton {
                            id: folderSplitBtn

                            mode: MatusSplitButton.Mode.TextOnly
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

                        // Add folder — opens folder picker via MatusYadService (yad).
                        MatusButton {
                            iconName: "create_new_folder"
                            text: "Add"
                            customColor: Theming.secondaryContainer
                            customTextColor: Theming.secondaryContainerOn
                            onClicked: {
                                MatusLogger.log("Wp", "Opening folder picker");
                                MatusYadService.pick({
                                    "title": "Pick wallpaper folder",
                                    "directory": true
                                }, function (path) {
                                    MatusWallpaperService.addDirectory(path);
                                });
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
                    }

                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        // Disabled placeholder — wallpaper manager is off
                        ColumnLayout {
                            anchors.centerIn: parent
                            visible: !MatusConfig.wallpaper.enabled
                            spacing: Theming.spacingMd

                            MaterialWatermark {
                                Layout.alignment: Qt.AlignHCenter
                            }

                            Text {
                                text: "Wallpaper manager is disabled"
                                color: Theming.surfaceOn
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSizeLarge
                                font.variableAxes: Theming.fontAxesDemiBold
                                Layout.alignment: Qt.AlignHCenter
                            }

                            Text {
                                text: "Enable the wallpaper manager in Style & Theming settings"
                                color: Theming.surfaceVariantOn
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSizeSmall
                                Layout.alignment: Qt.AlignHCenter
                            }
                        }

                        // Wallpaper thumbnail grid
                        GridView {
                            id: grid

                            visible: MatusConfig.wallpaper.enabled
                            anchors.fill: parent
                            clip: true
                            flickableDirection: Flickable.VerticalFlick
                            layer.enabled: true
                            layer.effect: MatusFadeEffect {
                                view: grid
                            }
                            leftMargin: Theming.spacingMd
                            //rightMargin: Theming.spacingMd (Dont use right margin, because the scrollbar hidden makes it looks like extra padding)
                            topMargin: Theming.spacingMd
                            bottomMargin: Theming.spacingMd
                            cellWidth: Math.floor((width - leftMargin - rightMargin) / 3)
                            cellHeight: Math.floor(cellWidth * 0.6)

                            add: Transition {
                                NumberAnimation {
                                    properties: "opacity,scale"
                                    from: 0.0
                                    duration: Theming.motionDurationFastEffects
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: Theming.motionCurveFastEffects
                                }
                            }

                            remove: Transition {
                                NumberAnimation {
                                    properties: "opacity,scale"
                                    to: 0.0
                                    duration: Theming.motionDurationFastEffects
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: Theming.motionCurveFastEffects
                                }
                            }

                            displaced: Transition {
                                NumberAnimation {
                                    properties: "x,y"
                                    duration: Theming.motionDurationFastSpatial
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: Theming.motionCurveFastSpatial
                                }
                            }

                            model: FolderListModel {
                                folder: MatusWallpaperService.effectiveDirectory
                                nameFilters: {
                                    var q = root.searchQuery.trim();
                                    if (q === "") {
                                        return ["*.jpg", "*.jpeg", "*.png", "*.webp", "*.avif"];
                                    }
                                    return ["*" + q + "*.jpg", "*" + q + "*.jpeg", "*" + q + "*.png", "*" + q + "*.webp", "*" + q + "*.avif"];
                                }
                                showDirs: false
                                showDotAndDotDot: false
                                caseSensitive: false
                                sortCaseSensitive: false
                            }

                            delegate: Item {
                                id: wpDelegate

                                required property url fileUrl
                                required property string fileName
                                required property int index

                                // Hover overlay gate — source colors only exist for the
                                // applied wallpaper, so swatches show on it exclusively.
                                readonly property bool isCurrent: MatusWallpaperService.isCurrentWallpaper(fileUrl)

                                width: GridView.view.cellWidth - Theming.spacingMd
                                height: GridView.view.cellHeight - Theming.spacingMd

                                Rectangle {
                                    id: thumb

                                    anchors.fill: parent
                                    radius: Theming.radiusMd
                                    clip: true
                                    color: Theming.surfaceContainerHigh
                                    scale: thumbHover.hovered ? 1.02 : 1.0
                                    z: thumbHover.hovered ? 1 : 0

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
                                            brightness: thumbHover.hovered ? 0.10 : 0.0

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

                                    // Click passthrough — hover and cursor live on the
                                    // passive thumbHover so overlay buttons don't steal.
                                    MouseArea {
                                        id: thumbMouse

                                        anchors.fill: parent
                                        onClicked: MatusWallpaperService.applyWallpaper(wpDelegate.fileUrl)
                                    }

                                    // Passive card-level hover — stays true while the
                                    // cursor is over the overlay buttons on top.
                                    HoverHandler {
                                        id: thumbHover

                                        cursorShape: Qt.PointingHandCursor
                                        onHoveredChanged: {
                                            if (thumbHover.hovered) {
                                                nameAnim.reset();
                                                nameAnim.start();
                                                if (wpDelegate.isCurrent)
                                                    MatusMatugenService.ensureSourceColors();
                                            } else {
                                                nameAnim.reset();
                                            }
                                        }
                                    }

                                    // Hover filename pill (top-left)
                                    Rectangle {
                                        id: namePill

                                        anchors.top: parent.top
                                        anchors.left: parent.left
                                        anchors.margins: Theming.spacingSm
                                        width: Math.min(nameText.implicitWidth + 2 * Theming.spacing, wpDelegate.width - 2 * Theming.spacing)
                                        implicitHeight: nameText.implicitHeight + 2 * Theming.spacingSm
                                        radius: height / 2
                                        color: Theming.withAlpha(Theming.surfaceContainerHighest, MatusConfig.appearance.layerTransparency)
                                        opacity: 0.0
                                        visible: opacity > 0.01

                                        Text {
                                            id: nameText

                                            anchors.fill: parent
                                            anchors.leftMargin: Theming.spacing
                                            anchors.rightMargin: Theming.spacing
                                            verticalAlignment: Text.AlignVCenter
                                            text: wpDelegate.fileName
                                            color: Theming.surfaceOn
                                            elide: Text.ElideMiddle
                                            font.family: Theming.fontFamily
                                            font.pixelSize: Theming.fontSizeSmaller
                                        }

                                        FadeAnim {
                                            id: nameAnim

                                            target: namePill
                                            delayBase: 120
                                        }
                                    }

                                    // Hover swatch row — source color index picker for the
                                    // applied wallpaper (colors exist for it only)
                                    Rectangle {
                                        id: swatchDock

                                        // Show condition can flip mid-hover (colors finish
                                        // generating, hovered wallpaper becomes current), so
                                        // the entrance is driven here, not by the hover signal.
                                        readonly property bool show: thumbHover.hovered && wpDelegate.isCurrent && MatusMatugenService.sourceColors.length > 0

                                        anchors.bottom: parent.bottom
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        anchors.margins: Theming.spacingSm
                                        implicitWidth: swatchRow.implicitWidth + 2 * Theming.spacingSm
                                        implicitHeight: swatchRow.implicitHeight + 2 * Theming.spacingSm
                                        radius: height / 2
                                        color: Theming.withAlpha(Theming.surfaceContainerHighest, MatusConfig.appearance.layerTransparency)
                                        opacity: 0.0
                                        visible: opacity > 0.01

                                        onShowChanged: {
                                            if (swatchDock.show) {
                                                swatchAnim.reset();
                                                swatchAnim.start();
                                            } else {
                                                swatchAnim.reset();
                                            }
                                        }

                                        Row {
                                            id: swatchRow

                                            anchors.centerIn: parent
                                            spacing: Theming.spacingSm

                                            Repeater {
                                                model: MatusMatugenService.sourceColors.length

                                                delegate: Item {
                                                    id: swatchSlot

                                                    required property int index

                                                    readonly property bool active: MatusMatugenService.sourceIndex === swatchSlot.index
                                                    readonly property var colors: MatusMatugenService.sourceSwatchFor(swatchSlot.index)

                                                    width: Math.round(22 * Theming.paddingMultiplier)
                                                    height: width

                                                    ColorSwatch {
                                                        anchors.fill: parent
                                                        colors: swatchSlot.colors
                                                        opacity: swatchSlot.active || swatchMa.containsMouse ? 1.0 : Theming.opacityHint
                                                        scale: swatchMa.containsMouse ? 1.15 : 1.0

                                                        Behavior on scale {
                                                            NumberAnimation {
                                                                duration: Theming.motionDurationFastEffects
                                                                easing.type: Easing.BezierSpline
                                                                easing.bezierCurve: Theming.motionCurveFastEffects
                                                            }
                                                        }
                                                    }

                                                    MouseArea {
                                                        id: swatchMa

                                                        anchors.fill: parent
                                                        hoverEnabled: true
                                                        cursorShape: Qt.PointingHandCursor
                                                        onClicked: MatusMatugenService.setSourceIndex(swatchSlot.index)
                                                    }
                                                }
                                            }
                                        }

                                        FadeAnim {
                                            id: swatchAnim

                                            target: swatchDock
                                            delayBase: 120
                                        }
                                    }
                                }
                            }

                            // Vertical scrollbar
                            ScrollBar.vertical: MatusScrollBar {
                                flickable: grid
                            }
                        }

                        // Empty-state label when no images found
                        Text {
                            anchors.centerIn: parent
                            visible: grid.count === 0 && MatusConfig.wallpaper.enabled
                            text: root.searchQuery.trim() !== "" ? "No wallpapers match \"" + root.searchQuery + "\"" : "No images found in\n" + MatusWallpaperService.effectiveDirectory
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
            }
        }
    ]

    MatusDebounce {
        id: searchDebounce

        interval: 150
        onTriggered: {
            root.searchQuery = root.typedQuery;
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
