import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components

Rectangle {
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
    readonly property bool _hasTitle: root.mode !== MatusSliderRow.Mode.Compact && root.title !== ""
    readonly property bool _hasSubtitle: root.mode === MatusSliderRow.Mode.TitleSubtitle && root.subtitle !== ""
    readonly property bool _hideLeftIcon: root.sliderIconMode === MatusSlider.IconMode.Inset
    readonly property real _compactHeight: {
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
    readonly property real _computedHeight: {
        switch (root.mode) {
        case MatusSliderRow.Mode.Compact:
            return root._compactHeight;
        case MatusSliderRow.Mode.TitleSubtitle:
            return Theming.rowHeightSliderXtall;
        default:
            return Theming.rowHeightSliderTall;
        }
    }

    signal sliderValueChanged(int newValue)
    signal iconClicked()
    signal resetClicked()
    signal expandClicked()

    height: root.rowHeightOverride > 0 ? root.rowHeightOverride : root._computedHeight
    implicitHeight: height
    radius: Theming.radius
    color: Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.layerTransparency)
    opacity: root.sliderEnabled ? 1 : Theming.opacityDisabled

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Theming.spacingLg
        anchors.rightMargin: Theming.spacingLg
        spacing: Theming.spacingMd

        Rectangle {
            Layout.alignment: Qt.AlignVCenter
            width: root._hideLeftIcon ? 0 : Theming.iconCircleSize
            height: root._hideLeftIcon ? 0 : Theming.iconCircleSize
            visible: !root._hideLeftIcon
            radius: Theming.iconCircleSize / 2
            color: root.active ? Theming.primaryContainer : Theming.surfaceContainerHighest

            Text {
                width: parent.width
                height: parent.height
                text: root.iconName
                color: root.active ? Theming.primaryContainerOn : Theming.surfaceVariantOn
                font.family: Theming.fontFamilyIcon
                font.pixelSize: Theming.iconSizeSm
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: root.iconClickable ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: {
                    if (root.iconClickable) {
                        MatusLogger.log("Sld", root.title + " icon clicked");
                        root.iconClicked();
                    }
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: false
            Layout.preferredHeight: implicitHeight
            Layout.minimumHeight: implicitHeight
            Layout.alignment: Qt.AlignVCenter
            spacing: (_hasTitle || _hasSubtitle) ? 2 : 0

            Text {
                visible: _hasTitle
                text: root.title
                color: Theming.surfaceOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeNormal
                font.weight: Theming.fontWeightDemiBold
                Layout.fillWidth: true
                elide: Text.ElideRight
            }

            Text {
                visible: _hasSubtitle
                text: root.subtitle
                color: Theming.surfaceVariantOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSmallie
                Layout.fillWidth: true
                elide: Text.ElideRight
            }

            MatusSlider {
                id: slider

                Layout.fillWidth: true
                variant: root.sliderVariant
                from: root.minValue
                to: root.maxValue
                stepSize: 1
                enabled: root.sliderEnabled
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

        Text {
            Layout.alignment: Qt.AlignVCenter
            text: Math.round(slider.value) + root.unit
            color: Theming.surfaceVariantOn
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSizeNormal
            font.weight: Theming.fontWeightDemiBold
            horizontalAlignment: Text.AlignRight
            Layout.minimumWidth: Theming.spacingMd * 3
        }

        MatusResetButton {
            Layout.alignment: Qt.AlignVCenter
            isModified: root.defaultValue !== undefined && root.value !== root.defaultValue
            onClicked: root.resetClicked()
        }

        Text {
            visible: root.expandable
            text: "expand_more"
            color: Theming.surfaceVariantOn
            font.family: Theming.fontFamilyIcon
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
    }
}
