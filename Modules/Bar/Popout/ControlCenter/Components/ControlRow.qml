import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Animations
import qs.Components.Buttons
import qs.Components.Overlays
import qs.Components.Shapes
import qs.Components.Visual

Rectangle {
    id: root

    // --- Public API ---
    property string title: ""
    property string subtitle: ""
    property string iconName: ""
    property bool active: false
    property bool expandable: false
    property bool expanded: false
    property real innerContentHeight: 300
    property alias innerContent: detailHost.sourceComponent
    // Open state of the hosting panel — forwarded to the warm detail host,
    // which flushes its content when the holder closes, and used to replay
    // the text entrance on every open.
    property bool holderOpen: true

    // --- Signals ---
    signal toggleClicked
    signal expandClicked
    signal mainClicked
    signal iconClicked

    // --- Functions ---
    // Reset the row texts to their pre-entrance state — the warm loader
    // keeps this popout alive between opens, so each open must restart cleanly
    function resetEntrance() {
        titleAnim.reset();
        subtitleAnim.reset();
    }

    function startEntrance() {
        titleAnim.start();
        subtitleAnim.start();
    }

    onHolderOpenChanged: {
        if (!holderOpen)
            return;
        resetEntrance();
        Qt.callLater(startEntrance);
    }

    // Safety net in case construction happens while already open
    Component.onCompleted: {
        if (holderOpen)
            Qt.callLater(startEntrance);
    }

    height: layoutColumn.implicitHeight
    implicitHeight: height
    radius: Theming.radius
    color: Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.layerTransparency)

    Column {
        id: layoutColumn

        width: parent.width
        spacing: 0

        // Header row — clicking anywhere here toggles expand or fires
        // mainClicked. The header is deconstructed from MatusRowLayout so
        // the title/subtitle Texts are owned here and can carry entrance
        // anims (the shared row primitive stays animation-free).
        Item {
            id: headerItem

            width: parent.width
            height: Theming.rowHeightTall

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Theming.spacingLg
                anchors.rightMargin: Theming.spacingLg
                spacing: Theming.spacingMd

                // State icon circle — click toggles the row's main state
                MatusIconButton {
                    id: iconCircle

                    Layout.preferredWidth: Theming.iconCircleSize
                    Layout.preferredHeight: Theming.iconCircleSize

                    restShape: MaterialShape.Shape.Circle
                    morphShape: MaterialShape.Shape.Cookie6Sided
                    iconName: root.iconName
                    active: root.active
                    iconColor: root.active ? Theming.primaryOn : Theming.surfaceVariantOn
                    onClicked: {
                        MatusLogger.log("Row", root.title + " icon clicked");
                        root.iconClicked();
                    }
                }

                // Title & subtitle details with entrance anims
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    Text {
                        id: titleText

                        Layout.fillWidth: true
                        visible: root.title !== ""
                        text: root.title
                        color: Theming.surfaceOn
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeNormal
                        font.variableAxes: Theming.fontAxesDemiBold
                        elide: Text.ElideRight

                        transform: Translate {
                            id: titleTranslate

                            x: Math.round(-10 * Theming.fontMultiplier)
                        }

                        SlideAnim {
                            id: titleAnim

                            target: titleText
                            slide: titleTranslate
                            offset: Math.round(-10 * Theming.fontMultiplier)
                            delayBase: 120
                        }
                    }

                    Text {
                        id: subtitleText

                        Layout.fillWidth: true
                        visible: root.subtitle !== ""
                        text: root.subtitle
                        color: Theming.surfaceVariantOn
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeSmall
                        elide: Text.ElideRight

                        FadeAnim {
                            id: subtitleAnim

                            target: subtitleText
                            delayBase: 180
                        }
                    }
                }

                // Expand chevron + state toggle
                RowLayout {
                    Layout.alignment: Qt.AlignVCenter
                    spacing: Theming.spacingSm

                    MatusIcon {
                        visible: root.expandable
                        text: "expand_more"
                        color: Theming.surfaceVariantOn
                        font.pixelSize: Theming.iconSizeSm
                        rotation: root.expanded ? 180 : 0

                        Behavior on rotation {
                            NumberAnimation {
                                duration: Theming.plainDurationShort3
                            }
                        }
                    }

                    MatusToggleSwitch {
                        checked: root.active
                        onToggled: {
                            MatusLogger.log("Row", root.title + " toggle clicked");
                            root.toggleClicked();
                        }
                    }
                }
            }

            // Whole-header hit area — the z: -1 stacking keeps the icon
            // circle and toggle switch receiving their own events on top.
            MouseArea {
                anchors.fill: parent
                z: -1
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (root.expandable) {
                        MatusLogger.log("Row", root.title + " expand clicked");
                        root.expandClicked();
                        return;
                    }
                    MatusLogger.log("Row", root.title + " main clicked");
                    root.mainClicked();
                }
            }
        }

        // Warm detail viewport: expand/collapse animation and content
        // retention are owned by MatusDetailHost. The root height tracks
        // layoutColumn.implicitHeight, so the single rounded card stretches
        // seamlessly as the detail animates open.
        MatusDetailHost {
            id: detailHost

            expanded: root.expandable && root.expanded
            detailHeight: root.innerContentHeight
            holderOpen: root.holderOpen
        }
    }
}
