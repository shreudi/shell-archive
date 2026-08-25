import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Components.Visual

MatusConnectedRect {
    id: root

    enum Mode {
        Compact,
        Title,
        TitleSubtitle
    }

    property string title: ""
    property string subtitle: ""
    property int mode: MatusSliderRow.Mode.TitleSubtitle
    property string iconName: ""
    property int value: 0
    property int minValue: 0
    property int maxValue: 100
    property bool sliderEnabled: true
    property bool active: true
    property bool revealActive: true
    property string unit: ""
    property var defaultValue: undefined
    property bool expandable: false
    property bool expanded: false
    property bool iconClickable: false
    property int sliderIconMode: MatusSlider.IconMode.None
    property string trackIcon: ""
    property int sliderVariant: MatusSlider.Variant.XS
    property int rowHeightOverride: 0
    property bool updateOnRelease: false
    property real innerContentHeight: 250
    property alias innerContent: contentLoader.sourceComponent
    // Expose the internal slider directly for advanced/direct layout logic
    property alias slider: slider
    readonly property bool hasTitle: root.mode !== MatusSliderRow.Mode.Compact && root.title !== ""
    readonly property bool hasSubtitle: root.mode === MatusSliderRow.Mode.TitleSubtitle && root.subtitle !== ""
    readonly property bool hideLeftIcon: root.sliderIconMode === MatusSlider.IconMode.Inset
    // Expand uses the spatial (overshoot) curve, collapse the effects curve.
    property bool expanding: false
    readonly property real compactHeight: {
        switch (root.sliderVariant) {
        case MatusSlider.Variant.XXS:
            return Math.round(40 * Theming.paddingMultiplier);
        case MatusSlider.Variant.XS:
            return Math.round(44 * Theming.paddingMultiplier);
        case MatusSlider.Variant.S:
            return Math.round(52 * Theming.paddingMultiplier);
        case MatusSlider.Variant.M:
            return Math.round(56 * Theming.paddingMultiplier);
        default:
            return Math.round(52 * Theming.paddingMultiplier);
        }
    }
    readonly property real headerHeight: root.rowHeightOverride > 0 ? root.rowHeightOverride : root.computedHeight
    readonly property real computedHeight: {
        switch (root.mode) {
        case MatusSliderRow.Mode.Compact:
            return root.compactHeight;
        case MatusSliderRow.Mode.TitleSubtitle:
            return Theming.rowHeightSliderXtall;
        default:
            return Theming.rowHeightSliderTall;
        }
    }

    signal sliderValueChanged(int newValue)
    signal iconClicked
    signal resetClicked
    signal expandClicked

    // Live width hint for ColumnLayout parents (no fallback-hint capture).
    implicitWidth: parent ? parent.width : 0
    height: layoutColumn.implicitHeight
    implicitHeight: height
    // Participates in group rounding only when part of a connected group.
    connected: root.first || root.last
    // Standardized row dimming; sliderEnabled additionally dims when only the
    // track is unusable (e.g. missing audio device).
    opacity: root.enabled && root.sliderEnabled ? 1 : Theming.opacityDisabled

    onExpandedChanged: root.expanding = root.expanded

    Column {
        id: layoutColumn

        width: parent.width
        spacing: 0

        // Header row containing the slider + value + controls.
        Item {
            id: headerItem

            width: parent.width
            height: root.headerHeight

            MatusRowLayout {
                title: root.hasTitle ? root.title : ""
                subtitle: root.hasSubtitle ? root.subtitle : ""
                iconName: root.iconName
                active: root.active
                showIcon: !root.hideLeftIcon && root.iconName !== ""
                iconClickable: root.iconClickable
                onIconClicked: {
                    if (root.iconClickable) {
                        MatusLogger.log("Sld", root.title + " icon clicked");
                        root.iconClicked();
                    }
                }
                rightChildren: [
                    Text {
                        id: maxValMeasure

                        visible: false
                        text: Math.round(root.maxValue) + root.unit
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeNormal
                        font.variableAxes: Theming.fontAxesDemiBold
                    },
                    Text {
                        id: minValMeasure

                        visible: false
                        text: Math.round(root.minValue) + root.unit
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeNormal
                        font.variableAxes: Theming.fontAxesDemiBold
                    },
                    Text {
                        id: valueText

                        Layout.alignment: Qt.AlignVCenter
                        text: Math.round(slider.value) + root.unit
                        color: Theming.surfaceVariantOn
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeNormal
                        font.variableAxes: Theming.fontAxesDemiBold
                        horizontalAlignment: Text.AlignRight
                        Layout.preferredWidth: Math.max(Math.round(44 * Theming.fontMultiplier), maxValMeasure.implicitWidth, minValMeasure.implicitWidth)
                        Layout.fillWidth: false
                    },
                    MatusResetButton {
                        id: resetBtn

                        Layout.alignment: Qt.AlignVCenter
                        isModified: root.defaultValue !== undefined && root.value !== root.defaultValue
                        onClicked: root.resetClicked()

                        // Override to prevent layout jump:
                        // Keep visible as long as reset exists for this row, but fade it/disable it.
                        visible: root.defaultValue !== undefined
                        opacity: isModified ? (hovered ? 1 : Theming.opacityHint) : 0
                        enabled: isModified && root.enabled
                    },
                    MatusIcon {
                        visible: root.expandable
                        text: "expand_more"
                        color: Theming.surfaceVariantOn
                        font.pixelSize: Theming.iconSizeSm
                        Layout.alignment: Qt.AlignVCenter
                        rotation: root.expanded ? 180 : 0

                        MouseArea {
                            anchors.fill: parent
                            visible: root.expandable
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                MatusLogger.log("Sld", root.title + " expand clicked");
                                root.expandClicked();
                            }
                        }

                        Behavior on rotation {
                            NumberAnimation {
                                duration: Theming.plainDurationShort3
                            }
                        }
                    }
                ]

                MatusSlider {
                    id: slider

                    Layout.fillWidth: true
                    variant: root.sliderVariant
                    revealActive: root.revealActive
                    from: root.minValue
                    to: root.maxValue
                    stepSize: 1
                    // Gate the inner slider on the row's own enabled state so
                    // dimmed rows (e.g. gated by a parent toggle) can't be
                    // scrubbed through the faded track.
                    enabled: root.sliderEnabled && root.enabled
                    active: root.active
                    icon: root.trackIcon
                    iconMode: root.sliderIconMode
                    iconClickable: root.iconClickable
                    onMoved: {
                        if (!root.updateOnRelease)
                            root.sliderValueChanged(Math.round(slider.value));
                    }
                    onPressedChanged: {
                        if (!slider.pressed && root.updateOnRelease)
                            root.sliderValueChanged(Math.round(slider.value));
                    }
                    onIconClicked: root.iconClicked()

                    Binding {
                        target: slider
                        property: "value"
                        value: root.value
                        when: !slider.pressed
                        delayed: true
                    }
                }
            }
        }

        // Expandable detail viewport: clip + height animation + lazy Loader.
        // The root Rectangle height tracks layoutColumn.implicitHeight, so the
        // single rounded card stretches seamlessly as the detail animates open.
        Item {
            id: contentWrapper

            width: parent.width
            height: root.expandable && root.expanded ? root.innerContentHeight : 0
            visible: (root.expandable && root.expanded) || height > 0.5
            clip: true

            Behavior on height {
                NumberAnimation {
                    duration: Theming.motionDurationFastSpatial
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: root.expanding ? Theming.motionCurveFastSpatial : Theming.motionCurveFastEffects
                }
            }

            Loader {
                id: contentLoader

                width: parent.width
                height: root.innerContentHeight
                active: (root.expandable && root.expanded) || contentWrapper.height > 0.5
            }
        }
    }
}
