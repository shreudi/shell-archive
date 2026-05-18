import QtQuick
import qs.Core

Item {
    id: root

    property string section: ""
    property string expandedSection: ""
    property real detailHeight: 300
    property alias source: detailLoader.source
    property alias item: detailLoader.item
    property string _retainedSection: ""
    readonly property bool _isActive: section !== "" && expandedSection === section

    function _retainActiveDetail() {
        if (_isActive && section !== "")
            _retainedSection = section;

    }

    width: parent ? parent.width : 0
    height: _isActive ? detailHeight : 0
    clip: true
    visible: _isActive || height > 0.5
    on_IsActiveChanged: _retainActiveDetail()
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
            duration: root._isActive ? Theming.animDurationDetail : Math.round(Theming.animDurationDetail * 1.2)
            easing.bezierCurve: root._isActive ? Theming.panelOpenEasing : Theming.panelCloseEasing
        }

    }

}
