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
// Renders an expressive banner with wallpaper preview, user avatar,
// greeting, uptime, and action buttons (edit mode, settings, lock, power, close).
Rectangle {
    id: root

    // --- Public API ---
    property bool isOpen: false
    property bool editMode: false
    property bool settingsOpen: false
    property bool enableBanner: true

    // --- Internal State ---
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

    width: parent.width
    height: root.enableBanner ? Math.round(200 * Theming.paddingMultiplier) : Theming.rowHeightTall
    radius: Theming.radius
    color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)
    clip: true

    // Wallpaper Banner Section
    ClippingRectangle {
        id: wallpaperArea

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: Math.round(parent.height * 0.68)
        radius: root.radius
        color: "transparent"
        visible: root.enableBanner

        Image {
            anchors.fill: parent
            fillMode: Image.PreserveAspectCrop
            source: {
                const p = MatusWallpaperService.currentPath || ""
                if (!p)
                    return ""
                const lower = p.toLowerCase()
                const isVideo = lower.endsWith(".mp4") || lower.endsWith(".webm") || lower.endsWith(".mkv") || lower.endsWith(".mov")
                if (isVideo || MatusWallpaperService.isWallpaperEngine(p))
                    return MatusWallpaperService.thumbUrl(p)
                return p.startsWith("file://") ? p : ("file://" + p)
            }
            asynchronous: true
            cache: false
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

    // User Avatar
    Item {
        id: avatarContainer

        anchors.left: parent.left
        anchors.leftMargin: Theming.spacingMd
        anchors.verticalCenter: root.enableBanner ? wallpaperArea.bottom : parent.verticalCenter
        width: root.enableBanner ? Math.round(52 * Theming.paddingMultiplier) : Math.round(Theming.iconCircleSize * 1.1)
        height: width
        z: 2

        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: Theming.surfaceContainer
            border.width: root.enableBanner ? 3 : 0
            border.color: Theming.surfaceContainer

            MatusMaskedImage {
                anchors.fill: parent
                anchors.margins: root.enableBanner ? 3 : 0
                radius: width / 2
                color: Theming.primaryContainer
                source: MatusFaceService.faceUrl
                sourceSize: Qt.size(128, 128)
                cache: false
                fallbackIcon: "account_circle"
                fallbackIconColor: Theming.primaryContainerOn
                fallbackIconSize: Theming.iconSize
            }
        }

        // Edit Badge on Avatar
        Rectangle {
            id: editBadge

            anchors.right: parent.right
            anchors.bottom: parent.bottom
            width: Math.round(18 * Theming.paddingMultiplier)
            height: width
            radius: width / 2
            color: Theming.primary

            scale: root.editMode ? 1.0 : 0.0
            opacity: root.editMode ? 1.0 : 0.0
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
                font.pixelSize: Math.round(10 * Theming.fontMultiplier)
            }
        }
    }

    // Greeting & Uptime Column
    ColumnLayout {
        anchors.left: avatarContainer.right
        anchors.leftMargin: Theming.spacingSm
        anchors.right: actionButtonsRow.left
        anchors.rightMargin: Theming.spacingSm
        anchors.top: root.enableBanner ? wallpaperArea.bottom : undefined
        anchors.bottom: root.enableBanner ? parent.bottom : undefined
        anchors.verticalCenter: root.enableBanner ? undefined : parent.verticalCenter
        spacing: -4

        MatusText {
            Layout.fillWidth: true
            text: root.greetingText + " " + root.formattedUsername
            size: Theming.fontSizeNormal
            weight: MatusText.Weight.DemiBold
            elide: Text.ElideRight
        }

        MatusText {
            Layout.fillWidth: true
            text: "Up • " + MatusSystemService.uptimeString
            size: Theming.fontSizeSmall
            color: Theming.surfaceVariantOn
            elide: Text.ElideRight
        }
    }

    // Action Buttons Row (Cookie9Sided leap-morph buttons)
    RowLayout {
        id: actionButtonsRow

        anchors.right: parent.right
        anchors.rightMargin: Theming.spacingSm
        anchors.top: root.enableBanner ? wallpaperArea.bottom : undefined
        anchors.bottom: root.enableBanner ? parent.bottom : undefined
        anchors.verticalCenter: root.enableBanner ? undefined : parent.verticalCenter
        spacing: Math.round(3 * Theming.spacingMultiplier)

        MatusIconButton {
            iconName: "edit"
            active: root.editMode
            buttonSize: Theming.iconCircleSize
            iconSize: Theming.iconSizeSm
            restShape: MaterialShape.Shape.Cookie9Sided
            morphShape: MaterialShape.Shape.Cookie9Sided
            bgColor: active ? Theming.primary : Theming.primaryContainer
            iconColor: active ? Theming.primaryOn : Theming.primaryContainerOn
            hoverColor: Theming.primary
            hoverIconColor: Theming.primaryOn
            rippleColor: Theming.primaryOn
            onClicked: root.editModeToggled()
        }

        MatusIconButton {
            iconName: "settings"
            active: root.settingsOpen
            buttonSize: Theming.iconCircleSize
            iconSize: Theming.iconSizeSm
            restShape: MaterialShape.Shape.Cookie9Sided
            morphShape: MaterialShape.Shape.Cookie9Sided
            bgColor: Theming.primaryContainer
            iconColor: Theming.primaryContainerOn
            hoverColor: Theming.primary
            hoverIconColor: Theming.primaryOn
            rippleColor: Theming.primaryOn
            onClicked: root.dispatchAfterCloseRequested(() => MatusOverlays.requestOverlay("hub"))
        }

        MatusIconButton {
            iconName: "lock"
            buttonSize: Theming.iconCircleSize
            iconSize: Theming.iconSizeSm
            restShape: MaterialShape.Shape.Cookie9Sided
            morphShape: MaterialShape.Shape.Cookie9Sided
            bgColor: Theming.primaryContainer
            iconColor: Theming.primaryContainerOn
            hoverColor: Theming.primary
            hoverIconColor: Theming.primaryOn
            rippleColor: Theming.primaryOn
            onClicked: root.dispatchAfterCloseRequested(() => Hyprland.dispatch("hl.dsp.global('matushell:lock')"))
        }

        MatusIconButton {
            iconName: "power_settings_new"
            buttonSize: Theming.iconCircleSize
            iconSize: Theming.iconSizeSm
            restShape: MaterialShape.Shape.Cookie9Sided
            morphShape: MaterialShape.Shape.Cookie9Sided
            bgColor: Theming.primaryContainer
            iconColor: Theming.primaryContainerOn
            hoverColor: Theming.primary
            hoverIconColor: Theming.primaryOn
            rippleColor: Theming.primaryOn
            onClicked: root.dispatchAfterCloseRequested(() => MatusOverlays.togglePowerMenu())
        }
    }
}
