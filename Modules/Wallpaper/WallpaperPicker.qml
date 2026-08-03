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
import qs.Components.Overlays
import qs.Components.Rows
import qs.Components.Sliders
import qs.Components.Visual

MatusCenteredOverlay {
    id: root

    // --- Tab State ---
    property int activeTab: 0

    // --- Helper Functions for Settings ---
    function _typeLabel(value) {
        var map = {
            "scheme-tonal-spot": "Tonal spot",
            "scheme-content": "Content",
            "scheme-expressive": "Expressive",
            "scheme-fidelity": "Fidelity",
            "scheme-fruit-salad": "Fruit salad",
            "scheme-monochrome": "Monochrome",
            "scheme-neutral": "Neutral",
            "scheme-rainbow": "Rainbow",
            "scheme-vibrant": "Vibrant",
            "scheme-smart": "Smart"
        };
        return map[value] || value;
    }

    function _typeIndex(value) {
        var order = ["scheme-tonal-spot", "scheme-content", "scheme-expressive", "scheme-fidelity", "scheme-fruit-salad", "scheme-monochrome", "scheme-neutral", "scheme-rainbow", "scheme-vibrant", "scheme-smart"];
        var idx = order.indexOf(value);
        return idx >= 0 ? idx : 0;
    }

    windowNamespace: "matushell:wallpaperpicker"
    modalWidth: 1200
    modalHeight: 660

    onCloseRequested: root.close()

    RowLayout {
        anchors.fill: parent
        anchors.margins: Theming.spacingLg
        spacing: Theming.spacingLg

        // --- LEFT SIDEBAR PANEL ---
        ColumnLayout {
            Layout.preferredWidth: 120
            Layout.fillHeight: true
            spacing: Theming.spacingMd

            // Tab 0: Wallpaper & Theming (Standalone Rounded Card)
            Rectangle {
                id: tab0Btn

                Layout.fillWidth: true
                implicitHeight: 56 * Theming.paddingMultiplier
                radius: height / 2
                color: root.activeTab === 0 ? Theming.primaryContainer : (tab0MA.containsMouse ? Theming.surfaceContainerHighest : Theming.withAlpha(Theming.surfaceContainer, MatusConfig.layerTransparency))

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Theming.spacingMd
                    anchors.rightMargin: Theming.spacingMd
                    spacing: Theming.spacingSm

                    MatusIcon {
                        text: "wallpaper"
                        color: root.activeTab === 0 ? Theming.primaryContainerOn : Theming.surfaceOn
                        font.pixelSize: Theming.iconSize
                        Layout.alignment: Qt.AlignVCenter
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0

                        Text {
                            text: "Wallpaper & Theming"
                            color: root.activeTab === 0 ? Theming.primaryContainerOn : Theming.surfaceOn
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeNormal
                            font.variableAxes: root.activeTab === 0 ? Theming.fontAxesMedium : Theming.fontAxesRegular
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                        }

                        Text {
                            text: "Wallpaper, fonts, colours"
                            color: root.activeTab === 0 ? Theming.primaryContainerOn : Theming.surfaceVariantOn
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeSmaller
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                        }
                    }
                }

                MouseArea {
                    id: tab0MA

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.activeTab = 0
                }
            }

            // Grouped Tabs block (Connected radii style)
            ColumnLayout {
                Layout.fillWidth: true
                spacing: Theming.spacingSm

                // Tab 1: Local Wallpaper Picker
                Rectangle {
                    id: tab1Btn

                    Layout.fillWidth: true
                    implicitHeight: 56 * Theming.paddingMultiplier
                    topLeftRadius: height / 2
                    topRightRadius: height / 2
                    bottomLeftRadius: Theming.radiusSm
                    bottomRightRadius: Theming.radiusSm
                    color: root.activeTab === 1 ? Theming.primaryContainer : (tab1MA.containsMouse ? Theming.surfaceContainerHighest : Theming.withAlpha(Theming.surfaceContainer, MatusConfig.layerTransparency))

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Theming.spacingMd
                        anchors.rightMargin: Theming.spacingMd
                        spacing: Theming.spacing

                        MatusIcon {
                            text: "wallpaper"
                            color: root.activeTab === 1 ? Theming.primaryContainerOn : Theming.surfaceOn
                            font.pixelSize: Theming.iconSize
                            Layout.alignment: Qt.AlignVCenter
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0

                            Text {
                                text: "Local Wallpaper"
                                color: root.activeTab === 1 ? Theming.primaryContainerOn : Theming.surfaceOn
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSizeNormal
                                font.variableAxes: root.activeTab === 1 ? Theming.fontAxesMedium : Theming.fontAxesRegular
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                            }

                            Text {
                                text: "Choose a local wallpaper"
                                color: root.activeTab === 1 ? Theming.primaryContainerOn : Theming.surfaceVariantOn
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSizeSmaller
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                            }
                        }
                    }

                    MouseArea {
                        id: tab1MA

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.activeTab = 1
                    }
                }

                // Tab 2: Work in Progress 2
                Rectangle {
                    id: tab2Btn

                    Layout.fillWidth: true
                    implicitHeight: 56 * Theming.paddingMultiplier
                    radius: Theming.radiusSm
                    color: root.activeTab === 2 ? Theming.primaryContainer : (tab2MA.containsMouse ? Theming.surfaceContainerHighest : Theming.withAlpha(Theming.surfaceContainer, MatusConfig.layerTransparency))

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Theming.spacingMd
                        anchors.rightMargin: Theming.spacingMd
                        spacing: Theming.spacingSm

                        MatusIcon {
                            text: "construction"
                            color: root.activeTab === 2 ? Theming.primaryContainerOn : Theming.surfaceOn
                            font.pixelSize: Theming.iconSize
                            Layout.alignment: Qt.AlignVCenter
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0

                            Text {
                                text: "Work in Progress2"
                                color: root.activeTab === 2 ? Theming.primaryContainerOn : Theming.surfaceOn
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSizeNormal
                                font.variableAxes: root.activeTab === 2 ? Theming.fontAxesMedium : Theming.fontAxesRegular
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                            }

                            Text {
                                text: "Under development"
                                color: root.activeTab === 2 ? Theming.primaryContainerOn : Theming.surfaceVariantOn
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSizeSmaller
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                            }
                        }
                    }

                    MouseArea {
                        id: tab2MA

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.activeTab = 2
                    }
                }

                // Tab 3: Work in Progress 3
                Rectangle {
                    id: tab3Btn

                    Layout.fillWidth: true
                    implicitHeight: 56 * Theming.paddingMultiplier
                    topLeftRadius: Theming.radiusSm
                    topRightRadius: Theming.radiusSm
                    bottomLeftRadius: height / 2
                    bottomRightRadius: height / 2
                    color: root.activeTab === 3 ? Theming.primaryContainer : (tab3MA.containsMouse ? Theming.surfaceContainerHighest : Theming.withAlpha(Theming.surfaceContainer, MatusConfig.layerTransparency))

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Theming.spacingMd
                        anchors.rightMargin: Theming.spacingMd
                        spacing: Theming.spacingSm

                        MatusIcon {
                            text: "help"
                            color: root.activeTab === 3 ? Theming.primaryContainerOn : Theming.surfaceOn
                            font.pixelSize: Theming.iconSize
                            Layout.alignment: Qt.AlignVCenter
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0

                            Text {
                                text: "Work in Progress3"
                                color: root.activeTab === 3 ? Theming.primaryContainerOn : Theming.surfaceOn
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSizeNormal
                                font.variableAxes: root.activeTab === 3 ? Theming.fontAxesMedium : Theming.fontAxesRegular
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                            }

                            Text {
                                text: "Under development"
                                color: root.activeTab === 3 ? Theming.primaryContainerOn : Theming.surfaceVariantOn
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSizeSmaller
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                            }
                        }
                    }

                    MouseArea {
                        id: tab3MA

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.activeTab = 3
                    }
                }
            }

            Item {
                Layout.fillHeight: true
            }
        }

        // --- RIGHT CONTENT PANE ---
        StackLayout {
            id: rightStack

            Layout.fillWidth: true
            Layout.fillHeight: true
            currentIndex: root.activeTab

            // Tab 0: Wallpaper & Theming Overview
            Item {
                id: tab0View

                Layout.fillWidth: true
                Layout.fillHeight: true

                Flickable {
                    id: tab0Flickable

                    anchors.fill: parent
                    contentWidth: width
                    contentHeight: tab0ContentCol.implicitHeight
                    clip: true
                    flickableDirection: Flickable.VerticalFlick

                    // Blur text inputs when clicking empty areas; Flickable steals for scrolling
                    MouseArea {
                        width: tab0ContentCol.width
                        height: tab0ContentCol.implicitHeight
                        onClicked: tab0Flickable.forceActiveFocus()
                    }

                    Column {
                        id: tab0ContentCol

                        width: parent.width - tab0Scroll.implicitWidth
                        spacing: Theming.spacingLg

                        Text {
                            text: "Wallpaper & Theming"
                            color: Theming.primary
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeHuge
                            font.variableAxes: Theming.fontAxesDemiBold
                        }

                        // Landscape Preview Container
                        Item {
                            width: parent.width
                            height: 292 * Theming.spacingMultiplier

                            Rectangle {
                                id: previewContainer

                                width: Math.min(parent.width, 520 * Theming.spacingMultiplier)
                                height: 292 * Theming.spacingMultiplier
                                anchors.horizontalCenter: parent.horizontalCenter
                                radius: 24 * Theming.radiusMultiplier
                                color: Theming.surfaceContainerHigh
                                clip: true

                                Rectangle {
                                    id: previewMask

                                    anchors.fill: parent
                                    radius: previewContainer.radius
                                    visible: false
                                    layer.enabled: true
                                }

                                Item {
                                    anchors.fill: parent
                                    layer.enabled: true
                                    layer.effect: MultiEffect {
                                        maskEnabled: true
                                        maskSource: previewMask
                                        maskThresholdMin: 0.5
                                        maskSpreadAtMin: 1.0
                                    }

                                    Image {
                                        anchors.fill: parent
                                        source: MatusWallpaperService.currentPath.length > 0 ? MatusWallpaperService.currentPath : "file://" + MatusWallpaperService._defaultPath()
                                        fillMode: Image.PreserveAspectCrop
                                        asynchronous: true
                                    }
                                }

                                Rectangle {
                                    anchors.fill: parent
                                    color: "black"
                                    opacity: (previewMA.containsMouse && MatusConfig.wallpaperEnabled) ? 0.35 : 0.0
                                    radius: previewContainer.radius

                                    Behavior on opacity {
                                        NumberAnimation {
                                            duration: Theming.motionDurationFastEffects
                                        }
                                    }
                                }

                                MatusButton {
                                    id: changeWpFAB

                                    anchors.centerIn: parent
                                    text: "Change wallpaper"
                                    iconName: "wallpaper"
                                    active: true
                                    buttonHeight: 44
                                    enabled: MatusConfig.wallpaperEnabled
                                    opacity: (previewMA.containsMouse && enabled) ? 1.0 : 0.0
                                    visible: opacity > 0.01
                                    onClicked: root.activeTab = 1

                                    Behavior on opacity {
                                        NumberAnimation {
                                            duration: Theming.motionDurationFastEffects
                                        }
                                    }
                                }

                                MouseArea {
                                    id: previewMA

                                    anchors.fill: parent
                                    hoverEnabled: true
                                    propagateComposedEvents: true
                                    onClicked: function (mouse) {
                                        mouse.accepted = false;
                                    }
                                }
                            }
                        }

                        // Migrated Settings list
                        Column {
                            width: parent.width
                            spacing: Theming.spacingMd

                            MatusSettingsRow {
                                iconName: "wallpaper"
                                title: "Wallpaper manager"
                                subtitle: "Manage wallpapers from Matushell"
                                active: MatusConfig.wallpaperEnabled

                                MatusToggleSwitch {
                                    checked: MatusConfig.wallpaperEnabled
                                    onToggled: {
                                        MatusConfig.wallpaperEnabled = !MatusConfig.wallpaperEnabled;
                                        MatusLogger.log("Set", "Wallpaper manager: " + MatusConfig.wallpaperEnabled);
                                    }
                                }
                            }

                            MatusSettingsRow {
                                enabled: MatusConfig.wallpaperEnabled
                                iconName: "animation"
                                title: "Transition"
                                active: true
                                subtitle: {
                                    switch (MatusConfig.wallpaperTransition) {
                                    case "fade":
                                        return "Cross-fade";
                                    case "zoomIn":
                                        return "Zoom in";
                                    case "zoomOut":
                                        return "Zoom out";
                                    case "slideUp":
                                        return "Slide up";
                                    case "slideDown":
                                        return "Slide down";
                                    case "slideLeft":
                                        return "Slide left";
                                    case "slideRight":
                                        return "Slide right";
                                    default:
                                        return "Random mix of all effects";
                                    }
                                }

                                MatusSplitButton {
                                    mode: MatusSplitButton.Mode.TextOnly
                                    model: [
                                        {
                                            text: "Random",
                                            value: "random"
                                        },
                                        {
                                            text: "Fade",
                                            value: "fade"
                                        },
                                        {
                                            text: "Zoom in",
                                            value: "zoomIn"
                                        },
                                        {
                                            text: "Zoom out",
                                            value: "zoomOut"
                                        },
                                        {
                                            text: "Slide up",
                                            value: "slideUp"
                                        },
                                        {
                                            text: "Slide down",
                                            value: "slideDown"
                                        },
                                        {
                                            text: "Slide left",
                                            value: "slideLeft"
                                        },
                                        {
                                            text: "Slide right",
                                            value: "slideRight"
                                        }
                                    ]
                                    currentIndex: ["random", "fade", "zoomIn", "zoomOut", "slideUp", "slideDown", "slideLeft", "slideRight"].indexOf(MatusConfig.wallpaperTransition)
                                    onSelected: function (index) {
                                        MatusConfig.wallpaperTransition = model[index].value;
                                        MatusLogger.log("Set", "Wallpaper transition: " + model[index].value);
                                    }
                                }
                            }

                            MatusSettingsRow {
                                enabled: MatusConfig.wallpaperEnabled && !MatusConfig.useCustomGenerator
                                iconName: "palette"
                                title: "Theme mode"
                                active: true
                                subtitle: MatusConfig.colorScheme === "smart" ? "Smart · " + (Theming.currentTheme === "dark" ? "Dark" : "Light") : MatusConfig.colorScheme === "light" ? "Light" : "Dark"

                                MatusSplitButton {
                                    mode: MatusSplitButton.Mode.TextOnly
                                    model: [
                                        {
                                            text: "Dark",
                                            value: "dark"
                                        },
                                        {
                                            text: "Light",
                                            value: "light"
                                        },
                                        {
                                            text: "Smart",
                                            value: "smart"
                                        }
                                    ]
                                    currentIndex: ["dark", "light", "smart"].indexOf(MatusConfig.colorScheme)
                                    onSelected: function (index) {
                                        Theming.setThemeMode(model[index].value);
                                    }
                                }
                            }

                            MatusSettingsRow {
                                enabled: MatusConfig.wallpaperEnabled && !MatusConfig.useCustomGenerator
                                iconName: "invert_colors"
                                title: "Scheme type"
                                active: true
                                subtitle: root._typeLabel(MatusConfig.matugenType)

                                MatusSplitButton {
                                    mode: MatusSplitButton.Mode.TextOnly
                                    model: [
                                        {
                                            text: "Tonal spot",
                                            value: "scheme-tonal-spot"
                                        },
                                        {
                                            text: "Content",
                                            value: "scheme-content"
                                        },
                                        {
                                            text: "Expressive",
                                            value: "scheme-expressive"
                                        },
                                        {
                                            text: "Fidelity",
                                            value: "scheme-fidelity"
                                        },
                                        {
                                            text: "Fruit salad",
                                            value: "scheme-fruit-salad"
                                        },
                                        {
                                            text: "Monochrome",
                                            value: "scheme-monochrome"
                                        },
                                        {
                                            text: "Neutral",
                                            value: "scheme-neutral"
                                        },
                                        {
                                            text: "Rainbow",
                                            value: "scheme-rainbow"
                                        },
                                        {
                                            text: "Vibrant",
                                            value: "scheme-vibrant"
                                        },
                                        {
                                            text: "Smart",
                                            value: "scheme-smart"
                                        }
                                    ]
                                    currentIndex: root._typeIndex(MatusConfig.matugenType)
                                    onSelected: function (index) {
                                        MatusConfig.matugenType = model[index].value;
                                        MatusLogger.log("Set", "Matugen scheme type: " + model[index].value);
                                        Theming.recolorRequested();
                                    }
                                }
                            }

                            MatusSettingsRow {
                                enabled: MatusConfig.wallpaperEnabled
                                iconName: "settings"
                                title: "Use custom generator"
                                subtitle: "Use a custom command instead of matugen"
                                active: MatusConfig.useCustomGenerator

                                MatusToggleSwitch {
                                    checked: MatusConfig.useCustomGenerator
                                    onToggled: {
                                        MatusConfig.useCustomGenerator = !MatusConfig.useCustomGenerator;
                                        MatusLogger.log("Set", "Use custom generator: " + MatusConfig.useCustomGenerator);
                                        Theming.recolorRequested();
                                    }
                                }
                            }

                            MatusTextInputRow {
                                enabled: MatusConfig.wallpaperEnabled && MatusConfig.useCustomGenerator
                                title: "Color generator"
                                subtitle: "Placeholders: $wallpaper, $mode, $output"
                                iconName: "terminal"
                                active: MatusConfig.wallpaperGenerator.length > 0
                                inputText: MatusConfig.wallpaperGenerator
                                inputWidth: 240
                                isModified: MatusConfig.wallpaperGenerator.length > 0
                                onTextSubmitted: function (text) {
                                    MatusConfig.wallpaperGenerator = text;
                                    MatusLogger.log("Set", "Custom color generator: " + text);
                                    Theming.recolorRequested();
                                }
                                onResetClicked: {
                                    MatusConfig.wallpaperGenerator = "";
                                    MatusLogger.log("Set", "Color generator reverted to default (matugen)");
                                }
                            }
                        }
                    }

                    ScrollBar.vertical: ScrollBar {
                        id: tab0Scroll

                        active: tab0Flickable.moving || tab0Flickable.contentHeight > tab0Flickable.height
                        policy: ScrollBar.AsNeeded
                        implicitWidth: Theming.spacingMd
                        visible: tab0Flickable.contentHeight > tab0Flickable.height

                        contentItem: Rectangle {
                            radius: Theming.radiusHandle
                            color: Theming.outlineVariant
                            opacity: tab0Scroll.active ? Theming.opacitySecondary : 0

                            Behavior on opacity {
                                NumberAnimation {
                                    duration: Theming.plainDurationShort3
                                }
                            }
                        }
                    }
                }
            }

            // Tab 1: Work in Progress 1 (Wallpaper Grid Picker)
            ColumnLayout {
                id: tab1View

                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: Theming.spacingMd

                Text {
                    Layout.fillWidth: true
                    text: "Select Wallpaper"
                    color: Theming.primary
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeHuge
                    font.variableAxes: Theming.fontAxesDemiBold
                }

                RowLayout {
                    Layout.alignment: Qt.AlignRight
                    spacing: Theming.spacingSm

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
                            root.close();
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

                    // GTK folder picker process (yad). Runs on demand; closes the overlay
                    // while open so the layer shell doesn't render under yad's window.
                    // Reopens after yad exits regardless of cancel/OK.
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

                        onExited: function (exitCode) {
                            if (exitCode !== 0)
                                MatusLogger.log("Wp", "Folder picker cancelled (exit " + exitCode + ")");
                            root.open();
                        }
                    }
                }

                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    Timer {
                        id: focusTimer

                        interval: 50
                        onTriggered: grid.forceActiveFocus()
                    }

                    Connections {
                        function onActiveTabChanged() {
                            if (root.activeTab === 1)
                                focusTimer.start();
                        }

                        target: root
                    }

                    GridView {
                        id: grid

                        anchors.fill: parent
                        clip: true
                        cellWidth: Math.floor(width / 3)
                        cellHeight: Math.floor(cellWidth * 0.6)
                        currentIndex: 0

                        Keys.onReturnPressed: if (grid.currentItem)
                            MatusWallpaperService.applyWallpaper(grid.currentItem.fileUrl)
                        Keys.onEnterPressed: if (grid.currentItem)
                            MatusWallpaperService.applyWallpaper(grid.currentItem.fileUrl)

                        model: FolderListModel {
                            folder: MatusWallpaperService.effectiveDirectory
                            nameFilters: ["*.jpg", "*.jpeg", "*.png", "*.webp", "*.avif"]
                            showDirs: false
                            showDotAndDotDot: false
                            sortCaseSensitive: false
                        }

                        delegate: Item {
                            required property url fileUrl
                            required property int index

                            width: GridView.view.cellWidth - Theming.spacing
                            height: GridView.view.cellHeight - Theming.spacing

                            Rectangle {
                                id: thumb

                                anchors.fill: parent
                                radius: Theming.radiusMd
                                clip: true
                                color: Theming.surfaceContainerHigh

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
                                    }

                                    Image {
                                        id: thumbImage

                                        anchors.fill: parent
                                        source: MatusWallpaperService.thumbUrl(fileUrl)
                                        fillMode: Image.PreserveAspectCrop
                                        asynchronous: true
                                        sourceSize.width: 400
                                        sourceSize.height: 400
                                        onStatusChanged: if (status === Image.Error) {
                                            source = fileUrl;
                                            MatusWallpaperService.ensureThumb(fileUrl);
                                        }
                                    }
                                }

                                Rectangle {
                                    id: selectionRing

                                    anchors.fill: parent
                                    radius: thumb.radius
                                    color: "transparent"
                                    border.width: (thumbMouse.containsMouse || grid.currentIndex === index) ? 2 : 0
                                    border.color: Theming.primary
                                }

                                Rectangle {
                                    anchors.top: parent.top
                                    anchors.right: parent.right
                                    anchors.margins: Theming.spacingSm
                                    width: Math.round(Theming.iconCircleSize * 0.75)
                                    height: width
                                    radius: width / 2
                                    color: Theming.primaryContainer
                                    visible: MatusWallpaperService.isCurrentWallpaper(fileUrl)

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
                                    onEntered: grid.currentIndex = index
                                    onClicked: MatusWallpaperService.applyWallpaper(fileUrl)
                                }
                            }
                        }
                    }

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

            // Tab 2: Work in Progress 2
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                Text {
                    anchors.centerIn: parent
                    text: "Work in Progress2"
                    color: Theming.primary
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeHuge
                    font.variableAxes: Theming.fontAxesDemiBold
                }
            }

            // Tab 3: Work in Progress 3
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                Text {
                    anchors.centerIn: parent
                    text: "Work in Progress3"
                    color: Theming.primary
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeHuge
                    font.variableAxes: Theming.fontAxesDemiBold
                }
            }
        }
    }
}
