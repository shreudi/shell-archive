import QtQuick
import qs.Core

Item {
    id: root

    property string section: ""
    property string expandedSection: ""
    property real detailHeight: 300
    property alias source: detailLoader.source
    // Prefer source: (URL) over sourceComponent: to avoid Quickshell Loader
    // scoping issues with Repeater delegates — see docs/components.md.
    property alias item: detailLoader.item
    property string _retainedSection: ""
    readonly property bool _isActive: section !== "" && expandedSection === section
    property bool _expanding: false

    function _retainActiveDetail() {
        if (_isActive && section !== "")
            _retainedSection = section;

    }

    width: parent ? parent.width : 0
    height: _isActive ? detailHeight : 0
    clip: true
    visible: _isActive || height > 0.5
    on_IsActiveChanged: {
        _expanding = _isActive;
        _retainActiveDetail();
    }
    onExpandedSectionChanged: _retainActiveDetail()
    onSectionChanged: _retainActiveDetail()
    onHeightChanged: {
        if (!_isActive && height <= 0.5)
            _retainedSection = "";

    }

    Loader {
        id: detailLoader

        width: parent.width
        height: parent.height
        active: root._retainedSection !== "" || root._isActive
    }

    Behavior on height {
        NumberAnimation {
            duration: root._expanding ? Theming.motionDurationFastSpatial : Theming.motionDurationDefaultEffects
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root._expanding ? Theming.motionCurveFastSpatial : Theming.motionCurveFastEffects
        }

    }

}
