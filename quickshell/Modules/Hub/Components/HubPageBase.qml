pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import qs.Core
import qs.Components.Buttons
import qs.Components.Shapes
import qs.Components.Visual
import qs.Modules.Hub

// Nexus PageBase equivalent: the layout skeleton every Hub page builds on.
// Header card (back button when sub-page) + scrollable body card with
// top/bottom edge-fading. Content declared inside is injected into the
// body's scroll column via the default property.
ColumnLayout {
    id: root

    // --- Public API ---
    required property string title
    property string titleIconName: ""
    property bool isSubPage: false
    property bool useScrollView: true
    readonly property alias flickable: bodyFlickable
    property alias bodyChildren: bodyArea.data
    default property alias contentData: contentCol.data

    // Reach the enclosing Hub window (WindowInterface) for window controls.
    readonly property var hubWindow: QsWindow.window

    // Resolved from the window scope instead of push initial properties —
    // required properties on StackView-pushed components fail to apply.
    readonly property HubState hubState: hubWindow?.hubState ?? null
    readonly property bool revealActive: completed && root.visible && (hubWindow ? hubWindow.isOpen : false)

    // --- Local State ---
    property bool completed: false

    // --- Signals ---
    signal backClicked

    // --- Bindings ---
    Layout.fillWidth: true
    Layout.fillHeight: true
    spacing: Theming.spacingLg

    Component.onCompleted: {
        Qt.callLater(() => {
            completed = true
        })
    }

    // Header card
    Rectangle {
        id: headerBg

        Layout.fillWidth: true
        implicitHeight: headerRow.implicitHeight + Theming.spacingMd * 2
        radius: Theming.radius
        color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)

        // Title-bar drag: any drag on the header card moves the window.
        // DragHandler (not MouseArea) so the header buttons keep their clicks
        // and only activate the move once the drag threshold is exceeded.
        DragHandler {
            target: null
            grabPermissions: PointerHandler.CanTakeOverFromItems | PointerHandler.CanTakeOverFromHandlersOfDifferentType
            onActiveChanged: {
                if (active && root.hubWindow)
                    root.hubWindow.startSystemMove()
            }
        }

        RowLayout {
            id: headerRow

            anchors.fill: parent
            anchors.margins: Theming.spacingMd
            spacing: Theming.spacingSm

            RowLayout {
                spacing: Theming.spacingMd

                // Back button (sub-pages only)
                MatusIconButton {
                    visible: root.isSubPage
                    iconName: "arrow_back"
                    Layout.alignment: Qt.AlignVCenter
                    onClicked: {
                        root.backClicked()
                        root.hubState.closeSubPage()
                    }
                }

                // Icon + title with spinning morphing M3 shape
                MaterialShapeIcon {
                    visible: !root.isSubPage && root.titleIconName !== ""
                    iconName: root.titleIconName
                    iconSize: Theming.iconSizeMd
                    padding: Math.round(8 * Theming.paddingMultiplier)
                    restShape: MaterialShape.Shape.Cookie9Sided
                    morphShape: MaterialShape.Shape.Cookie12Sided
                    containerColor: Theming.withAlpha(Theming.primaryContainer, MatusConfig.appearance.baseTransparency)
                    iconColor: Theming.primary
                    iconFill: 1
                    leapOnHover: true
                    Layout.alignment: Qt.AlignVCenter
                }

                MatusText {
                    text: root.title
                    color: Theming.primary
                    size: Theming.fontSizeHuge
                    weight: MatusText.Weight.DemiBold
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                }
            }

            // Window controls (floating window only)
            MatusIconButton {
                visible: root.hubWindow !== null
                iconName: root.hubWindow?.isFloating ? "fullscreen" : "close_fullscreen"
                Layout.alignment: Qt.AlignVCenter
                onClicked: {
                    if (root.hubWindow)
                        Hyprland.dispatch("hl.dsp.window.float({ action = 'toggle' })")
                }
            }

            MatusIconButton {
                visible: root.hubWindow !== null
                iconName: "close"
                Layout.alignment: Qt.AlignVCenter
                onClicked: {
                    if (root.hubWindow)
                        root.hubWindow.closeRequested()
                }
            }
        }
    }

    // Body card
    Rectangle {
        id: bodyBg

        Layout.fillWidth: true
        Layout.fillHeight: true
        radius: Theming.radius
        color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)
        clip: true

        Item {
            id: bodyArea

            anchors.fill: parent
            anchors.margins: Theming.spacingMd

            // Scrollable content with top/bottom edge fading
            MatusFadeFlickable {
                id: bodyFlickable

                anchors.fill: parent
                visible: root.useScrollView
                contentWidth: width
                contentHeight: contentCol.implicitHeight

                // Focus-stealer: click on empty body area blurs active text inputs
                MouseArea {
                    width: contentCol.width
                    height: contentCol.implicitHeight
                    onClicked: bodyFlickable.forceActiveFocus()
                }

                ColumnLayout {
                    id: contentCol

                    width: parent.width
                    spacing: Math.round(2 * Theming.spacingMultiplier)
                }

                ScrollBar.vertical: MatusScrollBar {
                    flickable: bodyFlickable
                }
            }
        }
    }
}
