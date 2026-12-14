pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Hyprland
import Quickshell.Widgets
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Buttons
import qs.Components.Shapes
import qs.Components.Visual

// Header for the Control Center view in the right-edge Sidebar.
// Five faces (banner / compact / hero / headline / split) selected by
// MatusConfig.sidebar.headerStyle via the edit-mode HeaderStylePicker;
// shared avatar, greeting/uptime, and actions (edit, settings, lock, power).
Rectangle {
    id: root

    // --- Public API ---
    property bool isOpen: false
    property bool editMode: false
    property bool settingsOpen: false
    property bool enableBanner: true
    property string headerStyle: MatusConfig.sidebar.headerStyle

    readonly property string effectiveStyle: {
        if (!root.enableBanner)
            return "compact"
        const style = root.headerStyle === "media" ? "headline" : root.headerStyle
        return root._styles.indexOf(style) >= 0 ? style : "banner"
    }

    // --- Internal State ---
    readonly property var _styles: ["banner", "compact", "hero", "headline", "split"]

    readonly property string greetingText: {
        const hour = new Date().getHours()
        if (hour < 5)
            return "Good Night,"
        if (hour < 12)
            return "Good Morning,"
        if (hour < 18)
            return "Good Afternoon,"
        if (hour < 22)
            return "Good Evening,"
        return "Good Night,"
    }

    readonly property string formattedUsername: {
        const u = MatusSystemService.username || "User"
        return u.charAt(0).toUpperCase() + u.slice(1)
    }

    // --- Signals ---
    signal editModeToggled
    signal dispatchAfterCloseRequested(var actionFn)
    signal closeRequested

    implicitHeight: root.effectiveStyle === "banner" ? Math.round(200 * Theming.paddingMultiplier) : root.effectiveStyle === "hero" ? Math.round(176 * Theming.paddingMultiplier) : root.effectiveStyle === "headline" ? Math.round(124 * Theming.paddingMultiplier) : root.effectiveStyle === "split" ? Math.round(156 * Theming.paddingMultiplier) : Math.round(56 * Theming.paddingMultiplier)
    radius: Theming.radius
    color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)
    clip: true

    Behavior on implicitHeight {
        MatusAnim {
            type: MatusAnim.FastSpatial
        }
    }

    // Wallpaper banner face (original)
    BannerFace {
        anchors.fill: parent
        visible: root.effectiveStyle === "banner"
        editMode: root.editMode
        settingsOpen: root.settingsOpen
        greetingText: root.greetingText
        formattedUsername: root.formattedUsername
        uptimeString: MatusSystemService.uptimeString
        onEditModeToggled: root.editModeToggled()
        onDispatchAfterCloseRequested: fn => root.dispatchAfterCloseRequested(fn)
    }

    // Single dense row, no wallpaper
    CompactFace {
        anchors.fill: parent
        visible: root.effectiveStyle === "compact"
        editMode: root.editMode
        settingsOpen: root.settingsOpen
        greetingText: root.greetingText
        formattedUsername: root.formattedUsername
        uptimeString: MatusSystemService.uptimeString
        onEditModeToggled: root.editModeToggled()
        onDispatchAfterCloseRequested: fn => root.dispatchAfterCloseRequested(fn)
    }

    // Identity left, wallpaper panel with 2x2 actions right
    HeroFace {
        anchors.fill: parent
        visible: root.effectiveStyle === "hero"
        editMode: root.editMode
        settingsOpen: root.settingsOpen
        greetingText: root.greetingText
        formattedUsername: root.formattedUsername
        uptimeString: MatusSystemService.uptimeString
        onEditModeToggled: root.editModeToggled()
        onDispatchAfterCloseRequested: fn => root.dispatchAfterCloseRequested(fn)
    }

    // Hero greeting type, uptime chip, connected action pill
    HeadlineFace {
        anchors.fill: parent
        visible: root.effectiveStyle === "headline"
        editMode: root.editMode
        settingsOpen: root.settingsOpen
        greetingText: root.greetingText
        formattedUsername: root.formattedUsername
        uptimeString: MatusSystemService.uptimeString
        onEditModeToggled: root.editModeToggled()
        onDispatchAfterCloseRequested: fn => root.dispatchAfterCloseRequested(fn)
    }

    // PrimaryContainer band over neutral row, avatar overlapping the seam
    SplitFace {
        anchors.fill: parent
        visible: root.effectiveStyle === "split"
        editMode: root.editMode
        settingsOpen: root.settingsOpen
        greetingText: root.greetingText
        formattedUsername: root.formattedUsername
        uptimeString: MatusSystemService.uptimeString
        onEditModeToggled: root.editModeToggled()
        onDispatchAfterCloseRequested: fn => root.dispatchAfterCloseRequested(fn)
    }

    // Shared user avatar with edit-mode badge
    component HeaderAvatar: Item {
        id: avatarRoot

        required property real size
        required property bool editMode
        required property int ringWidth
        property var shape: MaterialShape.Shape.Circle

        implicitWidth: size
        implicitHeight: size

        MaterialShape {
            anchors.fill: parent
            shape: avatarRoot.shape
            color: Theming.surfaceContainer
        }

        ClippingMaterialShape {
            anchors.fill: parent
            anchors.margins: avatarRoot.ringWidth
            shape: avatarRoot.shape
            color: Theming.primaryContainer

            Image {
                id: faceImage

                anchors.fill: parent
                source: MatusFaceService.faceUrl
                sourceSize: Qt.size(Math.round(avatarRoot.width * (avatarRoot.Screen.devicePixelRatio || 1)), Math.round(avatarRoot.height * (avatarRoot.Screen.devicePixelRatio || 1)))
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: false
                smooth: true
                mipmap: true
                visible: status === Image.Ready
            }

            MatusIcon {
                anchors.centerIn: parent
                text: "account_circle"
                color: Theming.primaryContainerOn
                font.pixelSize: Theming.iconSize
                fill: 1
                visible: faceImage.status !== Image.Ready
            }
        }

        // Edit badge on avatar
        Rectangle {
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            width: Math.max(Math.round(12 * Theming.paddingMultiplier), Math.round(avatarRoot.size * 0.35))
            height: width
            radius: width / 2
            color: Theming.primary
            scale: avatarRoot.editMode ? 1.0 : 0.0
            opacity: avatarRoot.editMode ? 1.0 : 0.0
            visible: opacity > 0.01

            Behavior on scale {
                MatusAnim {
                    type: MatusAnim.FastSpatial
                }
            }

            Behavior on opacity {
                MatusAnim {
                    type: MatusAnim.FastEffects
                }
            }

            MatusIcon {
                anchors.centerIn: parent
                text: "edit"
                color: Theming.primaryOn
                font.pixelSize: Math.round(avatarRoot.size * 0.2)
            }
        }
    }

    // One header action button; colors/shapes adapt to the face's action mode ("cookie" or "segmented")
    component ActionButton: MatusIconButton {
        required property string action
        required property string mode
        required property bool editMode
        required property bool settingsOpen
        required property real btnSize

        readonly property bool _isPill: mode === "pill"
        readonly property bool _isEditActive: action === "edit" && editMode
        readonly property color _bg: _isEditActive ? Theming.primary : _isPill ? Theming.withAlpha(Theming.primary, 0.0) : Theming.primaryContainer
        readonly property color _fg: _isEditActive ? Theming.primaryOn : _isPill ? Theming.surfaceOn : Theming.primaryContainerOn

        signal actionClicked(string action)

        iconName: action === "power" ? "power_settings_new" : action
        active: _isEditActive || (action === "settings" && settingsOpen)
        buttonSize: btnSize
        iconSize: Theming.iconSizeSm
        engage: MatusIconButton.Engage.Leap
        restShape: _isPill ? MaterialShape.Shape.Circle : MaterialShape.Shape.Cookie9Sided
        morphShape: MaterialShape.Shape.Cookie9Sided
        bgColor: _bg
        iconColor: _fg
        hoverColor: Theming.primary
        hoverIconColor: Theming.primaryOn
        rippleColor: Theming.primaryOn
        onClicked: actionClicked(action)
    }

    // The four header actions in a face-specific arrangement ("cookie" row or "pill" container)
    component HeaderActions: Item {
        id: actionsRoot

        required property bool editMode
        required property bool settingsOpen
        property string mode: "cookie"
        property real buttonSize: Theming.iconCircleSize
        readonly property var _actions: ["edit", "settings", "lock", "power"]

        signal editModeToggled
        signal dispatchAfterCloseRequested(var actionFn)

        function _dispatch(action) {
            if (action === "edit")
                actionsRoot.editModeToggled()
            else if (action === "settings")
                actionsRoot.dispatchAfterCloseRequested(() => MatusOverlays.requestOverlay("hub"))
            else if (action === "lock")
                actionsRoot.dispatchAfterCloseRequested(() => Hyprland.dispatch("hl.dsp.global('matushell:lock')"))
            else if (action === "power")
                actionsRoot.dispatchAfterCloseRequested(() => MatusOverlays.togglePowerMenu())
        }

        implicitWidth: mode === "pill" ? segPill.implicitWidth : buttonsRow.implicitWidth
        implicitHeight: mode === "pill" ? segPill.implicitHeight : buttonsRow.implicitHeight

        // Cookie row
        Row {
            id: buttonsRow

            anchors.fill: parent
            visible: actionsRoot.mode === "cookie"
            spacing: Math.round(3 * Theming.spacingMultiplier)

            Repeater {
                model: actionsRoot._actions

                delegate: ActionButton {
                    required property string modelData

                    action: modelData
                    mode: "cookie"
                    editMode: actionsRoot.editMode
                    settingsOpen: actionsRoot.settingsOpen
                    btnSize: actionsRoot.buttonSize
                    onActionClicked: a => actionsRoot._dispatch(a)
                }
            }
        }

        // Connected pill (compact and split faces)
        Rectangle {
            id: segPill

            anchors.fill: parent
            visible: actionsRoot.mode === "pill"
            radius: height / 2
            color: Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.appearance.layerTransparency)
            implicitWidth: segRow.implicitWidth + Math.round(6 * Theming.spacingMultiplier)
            implicitHeight: segRow.implicitHeight + Math.round(6 * Theming.spacingMultiplier)

            Row {
                id: segRow

                anchors.centerIn: parent
                spacing: Math.round(4 * Theming.spacingMultiplier)

                Repeater {
                    model: actionsRoot._actions

                    delegate: ActionButton {
                        required property string modelData

                        action: modelData
                        mode: "pill"
                        editMode: actionsRoot.editMode
                        settingsOpen: actionsRoot.settingsOpen
                        btnSize: actionsRoot.buttonSize
                        onActionClicked: a => actionsRoot._dispatch(a)
                    }
                }
            }
        }
    }

    // Wallpaper banner face (original layout)
    component BannerFace: Item {
        id: bannerFace

        required property bool editMode
        required property bool settingsOpen
        required property string greetingText
        required property string formattedUsername
        required property string uptimeString

        readonly property real _bottomBarHeight: bannerFace.height * 0.32

        signal editModeToggled
        signal dispatchAfterCloseRequested(var actionFn)

        // Wallpaper banner section; Loader so the clip texture is created fresh at correct geometry when this face is shown (faces start hidden)
        Loader {
            id: wallpaperArea

            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: Math.round(parent.height * 0.68)
            active: bannerFace.visible
            sourceComponent: Component {
                ClippingRectangle {
                    anchors.fill: parent
                    radius: Theming.radius
                    color: "transparent"

                    MatusWallVisual {
                        anchors.fill: parent
                        path: MatusWallpaperService.currentPath
                    }

                    // Bottom gradient scrim for smooth visual blending into the container surface
                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        height: Math.round(parent.height * 0.55)
                        gradient: Gradient {
                            GradientStop {
                                position: 0.0
                                color: "transparent"
                            }

                            GradientStop {
                                position: 1.0
                                color: Theming.withAlpha(Theming.surfaceContainer, 0.95)
                            }
                        }
                    }
                }
            }
        }

        HeaderAvatar {
            anchors.left: parent.left
            anchors.leftMargin: Theming.spacingMd
            anchors.top: wallpaperArea.bottom
            anchors.topMargin: -Math.round(52 * Theming.paddingMultiplier) / 2
            size: Math.round(52 * Theming.paddingMultiplier)
            ringWidth: Math.round(3 * Theming.paddingMultiplier)
            shape: MaterialShape.Shape.Clover8Leaf
            editMode: bannerFace.editMode
        }

        // Greeting & uptime column
        ColumnLayout {
            anchors.left: parent.left
            anchors.leftMargin: Theming.spacingMd + Math.round(52 * Theming.paddingMultiplier) + Theming.spacingSm
            anchors.right: actions.left
            anchors.rightMargin: Theming.spacingSm
            y: wallpaperArea.height + (bannerFace._bottomBarHeight - height) / 2
            spacing: -Math.round(4 * Theming.fontMultiplier)

            MatusText {
                Layout.fillWidth: true
                text: bannerFace.greetingText + " " + bannerFace.formattedUsername
                size: Theming.fontSizeNormal
                weight: MatusText.Weight.DemiBold
                color: Theming.surfaceOn
                elide: Text.ElideRight
            }

            MatusText {
                Layout.fillWidth: true
                text: "Up • " + bannerFace.uptimeString
                size: Theming.fontSizeSmall
                color: Theming.surfaceVariantOn
                elide: Text.ElideRight
            }
        }

        HeaderActions {
            id: actions

            anchors.right: parent.right
            anchors.rightMargin: Theming.spacingSm
            anchors.bottom: parent.bottom
            anchors.bottomMargin: (bannerFace._bottomBarHeight - implicitHeight) / 2
            mode: "cookie"
            editMode: bannerFace.editMode
            settingsOpen: bannerFace.settingsOpen
            onEditModeToggled: bannerFace.editModeToggled()
            onDispatchAfterCloseRequested: fn => bannerFace.dispatchAfterCloseRequested(fn)
        }
    }

    // Twin-pill compact row: identity capsule left, connected action pill right
    component CompactFace: Item {
        id: compactFace

        required property bool editMode
        required property bool settingsOpen
        required property string greetingText
        required property string formattedUsername
        required property string uptimeString

        signal editModeToggled
        signal dispatchAfterCloseRequested(var actionFn)

        RowLayout {
            id: compactRow

            anchors.fill: parent
            anchors.leftMargin: Theming.spacingSm
            anchors.rightMargin: Theming.spacingSm
            spacing: Theming.spacingSm

            // Left identity pill: hugs avatar + greeting naturally; spacer takes remaining gap
            Rectangle {
                Layout.preferredWidth: compactAvatar.width + compactGreet.implicitWidth + Theming.spacingSm + Math.round(19 * Theming.paddingMultiplier)
                Layout.maximumWidth: Math.max(0, compactRow.width - compactActions.implicitWidth - Theming.spacingSm * 3)
                implicitHeight: Math.round(42 * Theming.paddingMultiplier)
                radius: height / 2
                color: Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.appearance.layerTransparency)

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Math.round(5 * Theming.paddingMultiplier)
                    anchors.rightMargin: Math.round(14 * Theming.paddingMultiplier)
                    spacing: Theming.spacingSm

                    HeaderAvatar {
                        id: compactAvatar

                        size: Math.round(32 * Theming.paddingMultiplier)
                        ringWidth: 0
                        shape: MaterialShape.Shape.Clover8Leaf
                        editMode: compactFace.editMode
                    }

                    MatusText {
                        id: compactGreet

                        Layout.fillWidth: true
                        text: compactFace.greetingText.replace(/,$/, "")
                        size: Theming.fontSizeNormal
                        weight: MatusText.Weight.DemiBold
                        color: Theming.surfaceOn
                        elide: Text.ElideRight
                    }
                }
            }

            Item {
                Layout.fillWidth: true
            }

            // Right action pill
            HeaderActions {
                id: compactActions

                mode: "pill"
                buttonSize: Math.round(30 * Theming.paddingMultiplier)
                editMode: compactFace.editMode
                settingsOpen: compactFace.settingsOpen
                onEditModeToggled: compactFace.editModeToggled()
                onDispatchAfterCloseRequested: fn => compactFace.dispatchAfterCloseRequested(fn)
            }
        }
    }

    // Full-bleed wallpaper poster with floating uptime/action bar and bottom identity dock
    component HeroFace: Item {
        id: heroFace

        required property bool editMode
        required property bool settingsOpen
        required property string greetingText
        required property string formattedUsername
        required property string uptimeString

        signal editModeToggled
        signal dispatchAfterCloseRequested(var actionFn)

        // Full-bleed wallpaper with bottom scrim (Loader so clip texture is created fresh when visible)
        Loader {
            anchors.fill: parent
            active: heroFace.visible
            sourceComponent: Component {
                ClippingRectangle {
                    anchors.fill: parent
                    radius: Theming.radius
                    color: "transparent"

                    MatusWallVisual {
                        anchors.fill: parent
                        path: MatusWallpaperService.currentPath
                    }

                    Rectangle {
                        anchors.fill: parent
                        gradient: Gradient {
                            GradientStop {
                                position: 0.0
                                color: Theming.withAlpha(Theming.surfaceContainer, Theming.opacityPress)
                            }

                            GradientStop {
                                position: 0.45
                                color: Theming.withAlpha(Theming.surfaceContainer, Theming.opacityScrimModal)
                            }

                            GradientStop {
                                position: 1.0
                                color: Theming.withAlpha(Theming.surfaceContainer, Theming.opacityNearFull)
                            }
                        }
                    }
                }
            }
        }

        // Top floating row: uptime pill left, cookie actions right
        RowLayout {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: Theming.spacingMd
            spacing: Theming.spacingSm

            Rectangle {
                radius: height / 2
                color: Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.appearance.layerTransparency)
                implicitWidth: heroUptimeRow.implicitWidth + Theming.spacingMd
                implicitHeight: heroUptimeRow.implicitHeight + Math.round(8 * Theming.paddingMultiplier)

                RowLayout {
                    id: heroUptimeRow

                    anchors.centerIn: parent
                    spacing: Math.round(6 * Theming.spacingMultiplier)

                    Rectangle {
                        width: Math.round(6 * Theming.paddingMultiplier)
                        height: width
                        radius: width / 2
                        color: Theming.primary
                    }

                    MatusText {
                        text: "Up • " + heroFace.uptimeString
                        size: Theming.fontSizeSmall
                        weight: MatusText.Weight.Medium
                        color: Theming.surfaceOn
                    }
                }
            }

            Item {
                Layout.fillWidth: true
            }

            HeaderActions {
                mode: "cookie"
                buttonSize: Math.round(32 * Theming.paddingMultiplier)
                editMode: heroFace.editMode
                settingsOpen: heroFace.settingsOpen
                onEditModeToggled: heroFace.editModeToggled()
                onDispatchAfterCloseRequested: fn => heroFace.dispatchAfterCloseRequested(fn)
            }
        }

        // Bottom identity dock
        RowLayout {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: Theming.spacingMd
            spacing: Theming.spacingMd

            HeaderAvatar {
                size: Math.round(52 * Theming.paddingMultiplier)
                ringWidth: Math.round(2 * Theming.paddingMultiplier)
                shape: MaterialShape.Shape.Cookie9Sided
                editMode: heroFace.editMode
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: -Math.round(2 * Theming.fontMultiplier)

                MatusText {
                    Layout.fillWidth: true
                    text: heroFace.greetingText
                    size: Theming.fontSizeSmall
                    weight: MatusText.Weight.Medium
                    color: Theming.surfaceVariantOn
                    elide: Text.ElideRight
                }

                MatusText {
                    Layout.fillWidth: true
                    text: heroFace.formattedUsername
                    size: Theming.fontSizeLarger
                    weight: MatusText.Weight.DemiBold
                    color: Theming.surfaceOn
                    elide: Text.ElideRight
                }
            }
        }
    }

    // Atmospheric typographic header: subtle shape watermark, top avatar + actions, full-width bold greeting
    component HeadlineFace: Item {
        id: headlineFace

        required property bool editMode
        required property bool settingsOpen
        required property string greetingText
        required property string formattedUsername
        required property string uptimeString

        signal editModeToggled
        signal dispatchAfterCloseRequested(var actionFn)

        // Subtle decorative corner shape
        Item {
            anchors.fill: parent
            clip: true

            MaterialShape {
                width: Math.round(170 * Theming.paddingMultiplier)
                height: width
                x: parent.width - width * 0.55
                y: -height * 0.35
                shape: MaterialShape.Shape.SoftBurst
                color: Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.appearance.layerTransparency)
                rotation: 18
            }
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Theming.spacingMd
            spacing: Theming.spacingSm

            // Top utility row: uptime chip left, cookie actions right (no avatar)
            RowLayout {
                Layout.fillWidth: true
                spacing: Theming.spacingSm

                Rectangle {
                    radius: height / 2
                    color: Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.appearance.layerTransparency)
                    implicitWidth: headlineUptimeRow.implicitWidth + Theming.spacingMd
                    implicitHeight: headlineUptimeRow.implicitHeight + Math.round(6 * Theming.paddingMultiplier)

                    RowLayout {
                        id: headlineUptimeRow

                        anchors.centerIn: parent
                        spacing: Math.round(6 * Theming.spacingMultiplier)

                        Rectangle {
                            width: Math.round(6 * Theming.paddingMultiplier)
                            height: width
                            radius: width / 2
                            color: Theming.primary
                        }

                        MatusText {
                            text: "Up • " + headlineFace.uptimeString
                            size: Theming.fontSizeSmall
                            color: Theming.surfaceVariantOn
                        }
                    }
                }

                Item {
                    Layout.fillWidth: true
                }

                HeaderActions {
                    mode: "cookie"
                    buttonSize: Math.round(32 * Theming.paddingMultiplier)
                    editMode: headlineFace.editMode
                    settingsOpen: headlineFace.settingsOpen
                    onEditModeToggled: headlineFace.editModeToggled()
                    onDispatchAfterCloseRequested: fn => headlineFace.dispatchAfterCloseRequested(fn)
                }
            }

            Item {
                Layout.fillHeight: true
            }

            // Full-width display greeting
            MatusText {
                Layout.fillWidth: true
                text: headlineFace.greetingText + " " + headlineFace.formattedUsername
                size: Theming.fontSizeLarger
                weight: MatusText.Weight.DemiBold
                color: Theming.surfaceOn
                elide: Text.ElideRight
            }
        }
    }

    // Side-by-side split: wallpaper + Flower avatar tile left, tonal identity & pill-actions card right
    component SplitFace: Item {
        id: splitFace

        required property bool editMode
        required property bool settingsOpen
        required property string greetingText
        required property string formattedUsername
        required property string uptimeString

        readonly property real _innerRadius: Math.max(Theming.radiusSm, Theming.radius - Theming.spacingSm)

        signal editModeToggled
        signal dispatchAfterCloseRequested(var actionFn)

        RowLayout {
            anchors.fill: parent
            anchors.margins: Theming.spacingSm
            spacing: Theming.spacingSm

            // Left wallpaper portrait tile (no avatar)
            Loader {
                Layout.preferredWidth: Math.round(splitFace.width * 0.36)
                Layout.fillHeight: true
                active: splitFace.visible
                sourceComponent: Component {
                    ClippingRectangle {
                        anchors.fill: parent
                        radius: splitFace._innerRadius
                        color: Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.appearance.layerTransparency)

                        MatusWallVisual {
                            anchors.fill: parent
                            path: MatusWallpaperService.currentPath
                        }
                    }
                }
            }

            // Right tonal identity + action pill card
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: splitFace._innerRadius
                color: Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.appearance.layerTransparency)

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Theming.spacingMd
                    spacing: Math.round(2 * Theming.spacingMultiplier)

                    MatusText {
                        Layout.fillWidth: true
                        text: splitFace.greetingText
                        size: Theming.fontSizeSmall
                        color: Theming.surfaceVariantOn
                        elide: Text.ElideRight
                    }

                    MatusText {
                        Layout.fillWidth: true
                        text: splitFace.formattedUsername
                        size: Theming.fontSizeLarge
                        weight: MatusText.Weight.DemiBold
                        color: Theming.surfaceOn
                        elide: Text.ElideRight
                    }

                    MatusText {
                        Layout.fillWidth: true
                        text: "Up • " + splitFace.uptimeString
                        size: Theming.fontSizeSmall
                        color: Theming.surfaceVariantOn
                        elide: Text.ElideRight
                    }

                    Item {
                        Layout.fillHeight: true
                    }

                    HeaderActions {
                        Layout.alignment: Qt.AlignRight
                        mode: "pill"
                        buttonSize: Math.round(30 * Theming.paddingMultiplier)
                        editMode: splitFace.editMode
                        settingsOpen: splitFace.settingsOpen
                        onEditModeToggled: splitFace.editModeToggled()
                        onDispatchAfterCloseRequested: fn => splitFace.dispatchAfterCloseRequested(fn)
                    }
                }
            }
        }
    }
}
