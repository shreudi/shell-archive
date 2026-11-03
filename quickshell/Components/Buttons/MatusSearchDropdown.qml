pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Components.Animations
import qs.Components.Inputs
import qs.Components.Visual

// Searchable dropdown
Item {
    id: root

    // --- Public API ---
    property var entries: [] // [{label, value}] — value defaults to label when omitted
    property var selectedValue: null
    property string promptText: "Select"
    property bool expanded: false
    property bool enabled: true
    property real customWidth: 0
    property real buttonHeight: Theming.rowHeightSlim
    property real menuWidth: 0
    property int listHeight: Math.round(240 * Theming.paddingMultiplier)
    property int maxResults: 60
    property string placeholderText: "Search..."

    // --- Local State ---
    readonly property var currentEntry: entries.find(e => (e.value ?? e.label) === selectedValue) ?? null
    readonly property string currentText: currentEntry ? currentEntry.label : promptText

    signal entrySelected(var entry)

    implicitHeight: buttonHeight
    implicitWidth: button.implicitWidth
    width: customWidth > 0 ? customWidth : implicitWidth

    // ── Pill trigger ──
    Rectangle {
        id: button

        readonly property bool hovered: root.enabled && buttonArea.containsMouse
        readonly property bool pressed: root.enabled && buttonArea.containsPress

        anchors.left: root.customWidth > 0 ? parent.left : undefined
        anchors.right: root.customWidth > 0 ? parent.right : undefined
        anchors.centerIn: root.customWidth > 0 ? undefined : parent
        height: root.buttonHeight
        implicitWidth: buttonRow.implicitWidth + Theming.spacingLg * 2
        radius: height / 2
        color: Theming.primaryContainer

        // M3 state layer — hover/press scrim over the pill
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: Theming.withAlpha(Theming.surfaceOn, button.pressed ? Theming.opacityPress : button.hovered ? Theming.opacityHover : 0)

            Behavior on color {
                MatusColorAnim {
                    type: MatusAnim.FastEffects
                }
            }
        }

        RowLayout {
            id: buttonRow

            anchors.fill: parent
            anchors.leftMargin: Theming.spacingLg
            anchors.rightMargin: Theming.spacingLg
            spacing: Theming.spacingSm

            MatusText {
                Layout.fillWidth: true
                text: root.currentText
                color: Theming.primaryContainerOn
                size: Theming.fontSizeNormal
                weight: MatusText.Weight.Medium
                elide: Text.ElideRight
            }

            MatusIcon {
                text: "keyboard_arrow_down"
                color: Theming.withAlpha(Theming.primaryContainerOn, Theming.opacitySecondary)
                font.pixelSize: Theming.iconSizeMd

                rotation: root.expanded ? 180 : 0

                Behavior on rotation {
                    MatusAnim {
                        type: MatusAnim.DefaultSpatial
                    }
                }
            }
        }

        MouseArea {
            id: buttonArea

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            enabled: root.enabled
            onClicked: root.expanded = !root.expanded
        }
    }

    // ── Flyout card ──
    // Gated by a Loader so the parent binding (button.QsWindow.contentItem)
    // never fires during window-less construction
    Loader {
        active: root.expanded
        visible: active

        sourceComponent: Component {
            Item {
                id: menuLayer

                parent: button.QsWindow.contentItem
                anchors.fill: parent
                z: 9999

                // Tracks geometry changes along the item chain (button → window
                // contentItem) so the card follows the button during scroll,
                // layout reflow, and window resize.
                TransformWatcher {
                    id: watcher

                    a: button.QsWindow.contentItem
                    b: button
                }

                // Full-screen dismiss handler
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                    onClicked: root.expanded = false
                }

                // Card
                Item {
                    id: menuCard

                    // Defaults to the trigger's width so menu and button align
                    readonly property real effectiveWidth: root.menuWidth > 0 ? root.menuWidth : Math.max(root.width, Math.round(280 * Theming.paddingMultiplier))

                    // Auto-flips above when the card would overflow the window bottom
                    readonly property bool opensUp: {
                        const _transform = watcher.transform
                        // force binding re-eval on transform change
                        var ci = button.QsWindow.contentItem
                        if (!ci)
                            return false
                        return button.mapToItem(ci, 0, button.height).y + Theming.spacingSm + height > ci.height
                    }

                    focus: true
                    Keys.onEscapePressed: function (event) {
                        root.expanded = false
                        event.accepted = true
                    }

                    x: {
                        const _transform = watcher.transform
                        // force binding re-eval on transform change
                        var ci = button.QsWindow.contentItem
                        if (!ci)
                            return 0

                        var pos = button.mapToItem(ci, 0, 0)
                        return Math.max(Theming.spacingSm, Math.min(pos.x, ci.width - width - Theming.spacingSm))
                    }
                    y: {
                        const _transform = watcher.transform
                        // force binding re-eval on transform change
                        var ci = button.QsWindow.contentItem
                        if (!ci)
                            return 0

                        if (menuCard.opensUp)
                            return button.mapToItem(ci, 0, 0).y - height - Theming.spacingSm
                        return button.mapToItem(ci, 0, button.height).y + Theming.spacingSm
                    }
                    width: menuCard.effectiveWidth
                    height: searchList.implicitHeight + Theming.spacingMd * 2
                    opacity: 0
                    transform: Scale {
                        id: menuScale

                        origin.y: menuCard.opensUp ? menuCard.height : 0
                        yScale: 0.1

                        Behavior on yScale {
                            MatusAnim {
                                type: MatusAnim.FastSpatial
                            }
                        }
                    }
                    Component.onCompleted: {
                        menuCard.opacity = 1
                        menuScale.yScale = 1
                        searchList.forceActiveFocus()
                    }

                    // Intercept clicks on card padding so they do not dismiss the menu
                    MouseArea {
                        anchors.fill: parent
                    }

                    Rectangle {
                        anchors.fill: parent
                        radius: Theming.radiusLg
                        color: Theming.surfaceContainer
                        layer.enabled: MatusConfig.appearance.shadowsEnabled
                        layer.smooth: true

                        layer.effect: MultiEffect {
                            shadowEnabled: true
                            shadowColor: Theming.modalShadowColor
                            shadowOpacity: Theming.modalShadowOpacity
                            shadowBlur: Theming.modalShadowBlur
                            shadowVerticalOffset: Theming.modalShadowOffsetY
                            shadowHorizontalOffset: Theming.modalShadowOffsetX
                        }
                    }

                    MatusSearchList {
                        id: searchList

                        anchors.fill: parent
                        anchors.margins: Theming.spacingMd
                        entries: root.entries
                        selectedValue: root.selectedValue
                        listHeight: root.listHeight
                        maxResults: root.maxResults
                        placeholderText: root.placeholderText

                        onEntrySelected: entry => {
                            root.entrySelected(entry)
                            root.expanded = false
                        }
                    }
                }

                Behavior on opacity {
                    MatusAnim {
                        type: MatusAnim.FastEffects
                    }
                }
            }
        }
    }
}
