import QtQuick
import qs.Core

Rectangle {
    id: root

    property string iconName: ""
    property string iconActiveName: ""
    property string title: ""
    property string subtitle: ""
    property bool active: false
    property bool showIconCircle: true
    property bool first: false
    property bool last: false
    property bool connected: first || last
    default property alias contentChildren: rowLayout.rightChildren

    readonly property real _effectiveRadius: {
        if (root.first && root.last) {
            return root.height / 2;
        }
        return Theming.radiusLg;
    }

    // Implicit mirrors keep ColumnLayout-managed instances sized from live
    // bindings — without them the layout captures a one-shot fallback hint
    // that silently collapses after StackView hide/show cycles.
    width: parent.width
    implicitWidth: parent ? parent.width : 0
    height: Theming.rowHeightTall
    implicitHeight: Theming.rowHeightTall
    topLeftRadius: root.connected ? (root.first ? root._effectiveRadius : Theming.radiusTrack) : Theming.radius
    topRightRadius: root.connected ? (root.first ? root._effectiveRadius : Theming.radiusTrack) : Theming.radius
    bottomLeftRadius: root.connected ? (root.last ? root._effectiveRadius : Theming.radiusTrack) : Theming.radius
    bottomRightRadius: root.connected ? (root.last ? root._effectiveRadius : Theming.radiusTrack) : Theming.radius
    color: Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.layerTransparency)
    opacity: root.enabled ? 1.0 : Theming.opacityDisabled

    Behavior on topLeftRadius {
        NumberAnimation {
            duration: Theming.motionDurationFastSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveFastSpatial
        }
    }

    Behavior on topRightRadius {
        NumberAnimation {
            duration: Theming.motionDurationFastSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveFastSpatial
        }
    }

    Behavior on bottomLeftRadius {
        NumberAnimation {
            duration: Theming.motionDurationFastSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveFastSpatial
        }
    }

    Behavior on bottomRightRadius {
        NumberAnimation {
            duration: Theming.motionDurationFastSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveFastSpatial
        }
    }

    MatusRowLayout {
        id: rowLayout

        title: root.title
        subtitle: root.subtitle
        iconName: root.iconName
        iconActiveName: root.iconActiveName
        active: root.active
        showIconCircle: root.showIconCircle
    }
}
