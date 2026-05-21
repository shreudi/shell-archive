pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import qs.Core

Item {
    id: root

    property list<DesktopEntry> foundEntries: DesktopEntries.applications.values
    property int maxVisibleItems: 8

    signal closeRequested()

    // Delays repopulating the results list so the height expand animation
    // plays after the panel has partially slid into view (30% of open duration)
    Timer {
        id: repopulateTimer

        interval: Theming.motionDurationFastSpatial * 0.3
        onTriggered: root.foundEntries = DesktopEntries.applications.values
    }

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

    function reset() {
        searchField.text = "";
        entriesList.currentIndex = -1;
        // Clear immediately, then repopulate after the panel open animation
        // finishes so the resultsRect height Behavior triggers smoothly
        // this is a design choice making the content animate on open too
        foundEntries = [];
        repopulateTimer.start();
    }

    function forceSearchFocus() {
        searchField.forceActiveFocus();
    }

    implicitHeight: {
        if (root.foundEntries.length > 0) {
            return resultsRect.height + Theming.spacingMd + searchField.height;
        } else if (searchField.text.length > 0) {
            return noResultsText.height + Theming.spacingMd + searchField.height;
        } else {
            return searchField.height;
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

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: Theming.rowHeight
        placeholderText: "Search applications..."
        placeholderTextColor: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
        color: Theming.surfaceOn
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeMd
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
    }

    Rectangle {
        id: resultsRect

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: searchField.top
        anchors.bottomMargin: Theming.spacingMd
        height: Math.min(root.maxVisibleItems * Theming.rowHeight, entriesList.contentHeight)
        visible: resultsRect.height > 0
        radius: Theming.radius
        color: "transparent"
        clip: true

        Behavior on height {
            NumberAnimation {
                duration: Theming.motionDurationFastSpatial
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
                            font.pixelSize: Theming.fontSizeMd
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
        id: noResultsText

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: searchField.top
        anchors.bottomMargin: Theming.spacingMd
        height: Theming.rowHeight
        visible: root.foundEntries.length === 0 && searchField.text.length > 0
        text: "No applications found"
        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeMd
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }

}
