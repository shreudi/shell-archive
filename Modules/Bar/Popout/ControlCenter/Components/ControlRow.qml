import QtQuick
import qs.Core
import qs.Components.Buttons
import qs.Components.Overlays
import qs.Components.Rows
import qs.Components.Visual

Rectangle {
    id: root

    property string title: ""
    property string subtitle: ""
    property string iconName: ""
    property bool active: false
    property bool expandable: false
    property bool expanded: false
    property real innerContentHeight: 300
    property alias innerContent: detailHost.sourceComponent
    // Open state of the hosting panel — forwarded to the warm detail host,
    // which flushes its content when the holder closes.
    property bool holderOpen: true

    signal toggleClicked
    signal expandClicked
    signal mainClicked
    signal iconClicked

    height: layoutColumn.implicitHeight
    implicitHeight: height
    radius: Theming.radius
    color: Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.layerTransparency)

    Column {
        id: layoutColumn

        width: parent.width
        spacing: 0

        // Header row — clicking anywhere here toggles expand or fires mainClicked.
        Item {
            id: headerItem

            width: parent.width
            height: Theming.rowHeightTall

            MatusRowLayout {
                title: root.title
                subtitle: root.subtitle
                iconName: root.iconName
                active: root.active
                iconClickable: true
                onIconClicked: {
                    MatusLogger.log("Row", root.title + " icon clicked");
                    root.iconClicked();
                }
                rightChildren: [
                    MatusIcon {
                        visible: root.expandable
                        text: "expand_more"
                        color: Theming.surfaceVariantOn
                        font.pixelSize: Theming.iconSizeSm
                        rotation: root.expanded ? 180 : 0

                        MouseArea {
                            anchors.fill: parent
                            visible: root.expandable
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                MatusLogger.log("Row", root.title + " expand clicked");
                                root.expandClicked();
                            }
                        }

                        Behavior on rotation {
                            NumberAnimation {
                                duration: Theming.plainDurationShort3
                            }
                        }
                    },
                    MatusToggleSwitch {
                        checked: root.active
                        onToggled: {
                            MatusLogger.log("Row", root.title + " toggle clicked");
                            root.toggleClicked();
                        }
                    }
                ]
            }

            MouseArea {
                anchors.fill: parent
                z: -1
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
