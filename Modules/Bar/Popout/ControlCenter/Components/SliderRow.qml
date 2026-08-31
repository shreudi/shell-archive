import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Overlays
import qs.Components.Sliders
import qs.Components.Visual

// CC-local compact slider row: inset-icon slider + live value + optional
// expand chevron over a warm detail viewport. Sibling of ControlRow —
// deliberately slimmer than the Hub's global MatusSliderRow (no title
// modes, reset, or connected-group styling).
Rectangle {
    id: root

    // --- Public API ---
    property string trackIcon: ""
    property int value: 0
    property bool sliderEnabled: true
    property bool active: true
    property bool revealActive: true
    property bool expandable: false
    property bool expanded: false
    property real innerContentHeight: 250
    property alias innerContent: detailHost.sourceComponent
    // Open state of the hosting panel — forwarded to the warm detail host,
    // which flushes its content when the holder closes.
    property bool holderOpen: true

    // --- Signals ---
    signal sliderValueChanged(int newValue)
    signal iconClicked
    signal expandClicked

    // --- Layout & Geometry ---
    width: parent.width
    height: layoutColumn.implicitHeight
    implicitHeight: height
    radius: Theming.radius
    // Rows render inside the section card (MediaSection) — the row itself
    // stays transparent so only the section card shows behind the controls.
    color: "transparent"
    // Standardized row dimming; sliderEnabled additionally dims when only the
    // track is unusable (e.g. missing audio device).
    opacity: root.enabled && root.sliderEnabled ? 1 : Theming.opacityDisabled

    // Main layout container
    Column {
        id: layoutColumn

        width: parent.width
        spacing: 0

        // Header row containing the inset-icon slider + value + expand chevron
        Item {
            id: headerItem

            width: parent.width
            height: Math.round(56 * Theming.paddingMultiplier)

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Theming.spacingLg
                anchors.rightMargin: Theming.spacingLg
                spacing: Theming.spacingMd

                MatusSlider {
                    id: slider

                    Layout.fillWidth: true
                    variant: MatusSlider.Variant.M
                    revealActive: root.revealActive
                    from: 0
                    to: 100
                    stepSize: 1
                    // Gate the inner slider on the row's own enabled state so
                    // dimmed rows (e.g. gated by a parent toggle) can't be
                    // scrubbed through the faded track.
                    enabled: root.sliderEnabled && root.enabled
                    active: root.active
                    icon: root.trackIcon
                    iconMode: MatusSlider.IconMode.Inset
                    iconClickable: true
                    onMoved: {
                        MatusLogger.log("CC", "slider value " + Math.round(slider.value));
                        root.sliderValueChanged(Math.round(slider.value));
                    }
                    onIconClicked: {
                        MatusLogger.log("CC", "slider icon clicked");
                        root.iconClicked();
                    }

                    Binding {
                        target: slider
                        property: "value"
                        value: root.value
                        when: !slider.pressed
                        delayed: true
                    }
                }

                // Live value readout — CC values are always 0–100%, so a fixed
                // width scaled with the font can never clip
                Text {
                    Layout.alignment: Qt.AlignVCenter
                    text: Math.round(slider.value) + "%"
                    color: Theming.surfaceVariantOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeNormal
                    font.variableAxes: Theming.fontAxesDemiBold
                    horizontalAlignment: Text.AlignRight
                    Layout.preferredWidth: Math.round(44 * Theming.fontMultiplier)
                }

                MatusIcon {
                    visible: root.expandable
                    text: "expand_more"
                    color: Theming.surfaceVariantOn
                    font.pixelSize: Theming.iconSizeSm
                    Layout.alignment: Qt.AlignVCenter
                    rotation: root.expanded ? 180 : 0

                    Behavior on rotation {
                        NumberAnimation {
                            duration: Theming.plainDurationShort3
                        }
                    }
                }
            }

            // Expand hit area covering the whole header except the slider,
            // which handles its own events on top of this z: -1 area. Hidden
            // entirely when not expandable so the row shows no pointer.
            MouseArea {
                anchors.fill: parent
                z: -1
                visible: root.expandable
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    MatusLogger.log("CC", "slider expand clicked");
                    root.expandClicked();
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
