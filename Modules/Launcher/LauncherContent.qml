pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import qs.Core

Column {
    id: root

    property list<DesktopEntry> foundEntries: DesktopEntries.applications.values
    property int maxResultsHeight: 460

    signal closeRequested()

    function updateFoundEntries() {
        var query = searchField.text.toLowerCase().trim();
        if (query.length === 0) {
            foundEntries = DesktopEntries.applications.values;
        } else {
            foundEntries = DesktopEntries.applications.values.filter(function(e) {
                var name = e.name.toLowerCase();
                var genericName = (e.genericName || "").toLowerCase();
                var keywords = (e.keywords || []).join(" ").toLowerCase();
                return name.indexOf(query) !== -1 || genericName.indexOf(query) !== -1 || keywords.indexOf(query) !== -1;
            });
        }
        entriesList.currentIndex = foundEntries.length > 0 ? 0 : -1;
        entriesList.positionViewAtIndex(0, ListView.Beginning);
    }

    function launchCurrent() {
        if (entriesList.currentIndex >= 0 && entriesList.currentIndex < entriesList.count) {
            var entry = entriesList.model[entriesList.currentIndex];
            if (entry) {
                entry.execute();
                MatusLogger.log("Launcher", "Launched: " + entry.name);
                root.closeRequested();
            }
        }
    }

    Keys.onDownPressed: function(event) {
        if (entriesList.count > 0) {
            entriesList.incrementCurrentIndex();
            entriesList.positionViewAtIndex(entriesList.currentIndex, ListView.Contain);
        }
        event.accepted = true;
    }

    Keys.onUpPressed: function(event) {
        if (entriesList.count > 0) {
            entriesList.decrementCurrentIndex();
            entriesList.positionViewAtIndex(entriesList.currentIndex, ListView.Contain);
        }
        event.accepted = true;
    }

    Keys.onEnterPressed: function(event) {
        launchCurrent();
        event.accepted = true;
    }

    Keys.onReturnPressed: function(event) {
        launchCurrent();
        event.accepted = true;
    }

    TextField {
        id: searchField

        width: parent.width
        height: Theming.rowHeight
        placeholderText: "Search applications..."
        placeholderTextColor: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
        color: Theming.surfaceOn
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSize
        verticalAlignment: Text.AlignVCenter
        leftPadding: Theming.spacingMd
        rightPadding: Theming.spacingMd
        selectedTextColor: Theming.primaryOn
        selectionColor: Theming.primary
        background: Rectangle {
            radius: Theming.radius
            color: Theming.surfaceContainerHigh
            border.color: searchField.activeFocus ? Theming.primary : Theming.outlineVariant
            border.width: searchField.activeFocus ? 2 : 1

            Behavior on border.color {
                ColorAnimation {
                    duration: Theming.plainDurationShort3
                }
            }

            Behavior on border.width {
                NumberAnimation {
                    duration: Theming.plainDurationShort2
                }
            }
        }
        onTextChanged: root.updateFoundEntries()
        onAccepted: root.launchCurrent()

        Component.onCompleted: {
            searchField.forceActiveFocus();
        }
    }

    Rectangle {
        width: parent.width
        height: Math.min(root.maxResultsHeight, entriesList.contentHeight)
        visible: root.foundEntries.length > 0
        radius: Theming.radius
        color: "transparent"
        clip: true

        Behavior on height {
            NumberAnimation {
                duration: Theming.plainDurationMedium1
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theming.motionCurveFastSpatial
            }
        }

        ListView {
            id: entriesList

            anchors.fill: parent
            model: root.foundEntries
            currentIndex: -1
            clip: true
            spacing: 0
            highlightMoveDuration: Theming.plainDurationShort2
            highlightMoveVelocity: -1

            delegate: Item {
                id: entryDelegate

                required property int index
                required property DesktopEntry modelData

                width: ListView.view.width
                height: Theming.rowHeight

                Rectangle {
                    id: entryBg

                    anchors.fill: parent
                    anchors.margins: 1
                    radius: Theming.radiusSm
                    color: {
                        if (entryMouseArea.pressed)
                            return Theming.withAlpha(Theming.surfaceOn, Theming.opacityPress);

                        if (entryDelegate.index === entriesList.currentIndex)
                            return Theming.withAlpha(Theming.primary, Theming.opacityHover);

                        if (entryMouseArea.containsMouse)
                            return Theming.withAlpha(Theming.surfaceOn, Theming.opacityHover);

                        return "transparent";
                    }

                    Behavior on color {
                        ColorAnimation {
                            duration: Theming.plainDurationShort2
                        }
                    }
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Theming.spacing
                    anchors.rightMargin: Theming.spacing
                    spacing: Theming.spacing

                    Image {
                        source: Quickshell.iconPath(entryDelegate.modelData.icon, true)
                        sourceSize.width: Theming.iconSizeLg
                        sourceSize.height: Theming.iconSizeLg
                        visible: source !== ""
                        Layout.alignment: Qt.AlignVCenter
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        spacing: 0

                        Text {
                            text: entryDelegate.modelData.name
                            color: Theming.surfaceOn
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSize
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }

                        Text {
                            text: entryDelegate.modelData.genericName || ""
                            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeSm
                            elide: Text.ElideRight
                            visible: text.length > 0
                            Layout.fillWidth: true
                        }

                    }

                }

                MouseArea {
                    id: entryMouseArea

                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: {
                        entriesList.currentIndex = entryDelegate.index;
                        root.launchCurrent();
                    }
                    onEntered: {
                        entriesList.currentIndex = entryDelegate.index;
                    }
                }

            }

        }

    }

    Text {
        width: parent.width
        height: Theming.rowHeight
        visible: root.foundEntries.length === 0 && searchField.text.length > 0
        text: "No applications found"
        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSize
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }

}
