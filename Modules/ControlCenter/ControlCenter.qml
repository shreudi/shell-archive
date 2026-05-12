import "../../Services" as MatusServices
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.Components
import qs.Core

Item {
    id: root

    property var barWindow: null
    property var settingsRef: null
    property bool isOpen: false
    readonly property int popupWidth: 340
    readonly property int popupPadding: 14
    readonly property int popupMaxMargin: 80
    property real computedHeight: 400
    property string expandedSection: ""
    property bool networkExpanded: false
    property bool bluetoothExpanded: false
    // Only auto-scan wifi on the first time the user expands the network detail.
    // The service's addRef() scan fires too early during startup (wifiEnabled
    // is still false) and gets silently skipped, so the list stays empty.
    // This ensures we scan once the user actually opens the panel for the
    // first time, when wifi state is guaranteed to be resolved.
    property bool _networkFirstScanned: false
    property int _layoutAnimations: 0
    property bool _pendingRecalc: false
    property bool _suppressRecalc: false
    property bool _freezeWindowSize: false

    function _toggleExpand(section) {
        root._suppressRecalc = true;
        if (MatusConfig.ccSimultaneousExpand) {
            if (section === "network") {
                networkExpanded = !networkExpanded;
                MatusLogger.log("CC", "Network detail " + (networkExpanded ? "expanded" : "collapsed"));
                // First-open auto-scan: see _networkFirstScanned comment above
                if (networkExpanded && !root._networkFirstScanned) {
                    root._networkFirstScanned = true;
                    MatusServices.MatusNetworkService.scanWifi();
                }
            } else if (section === "bluetooth") {
                bluetoothExpanded = !bluetoothExpanded;
                MatusLogger.log("CC", "Bluetooth detail " + (bluetoothExpanded ? "expanded" : "collapsed"));
            }
        } else {
            if (expandedSection === section) {
                expandedSection = "";
                MatusLogger.log("CC", section + " detail collapsed");
            } else {
                expandedSection = section;
                MatusLogger.log("CC", section + " detail expanded");
                // First-open auto-scan: see _networkFirstScanned comment above
                if (section === "network" && !root._networkFirstScanned) {
                    root._networkFirstScanned = true;
                    MatusServices.MatusNetworkService.scanWifi();
                }
            }
        }
    }

    function open() {
        if (!barWindow)
            return ;

        const screen = barWindow.screen;
        if (!screen)
            return ;

        MatusLogger.log("CC", "Opening control center");
        contentWindow.screen = screen;
        bgWindow.screen = screen;
        bgWindow.visible = true;
        contentWindow.visible = true;
        isOpen = true;
        Qt.callLater(function() {
            scheduleRecalc();
        });
    }

    function recalcSize() {
        if (!barWindow || !barWindow.screen)
            return ;

        const screen = barWindow.screen;
        const barH = barWindow.implicitHeight + Theming.barPadding;
        const maxH = Math.max(300, screen.height - popupMaxMargin);
        const contentH = contentLoader.item ? contentLoader.item.implicitHeight + popupPadding * 2 : 400;
        const pH = Math.min(maxH, contentH);
        const pX = screen.width - popupWidth - Theming.barPadding;
        const pY = barH + Theming.barPadding;
        contentWindow.WlrLayershell.margins.left = pX;
        contentWindow.WlrLayershell.margins.top = pY;
        contentWindow.implicitWidth = popupWidth;
        contentWindow.implicitHeight = pH;
        computedHeight = pH;
    }

    function scheduleRecalc() {
        if (!root.isOpen)
            return ;

        if (root._layoutAnimations > 0) {
            root._pendingRecalc = true;
            return ;
        }
        recalcTimer.restart();
    }

    function handleLayoutAnimation(running) {
        if (running) {
            root._layoutAnimations++;
            return ;
        }
        root._layoutAnimations = Math.max(0, root._layoutAnimations - 1);
        if (root._layoutAnimations === 0 && root._pendingRecalc) {
            root._pendingRecalc = false;
            recalcTimer.restart();
        }
        if (root._layoutAnimations === 0)
            root._suppressRecalc = false;

    }

    function close() {
        MatusLogger.log("CC", "Closing control center");
        isOpen = false;
        expandedSection = "";
        networkExpanded = false;
        bluetoothExpanded = false;
    }

    function toggle() {
        isOpen ? close() : open();
    }

    Component.onCompleted: {
        bgWindow.visible = true;
        contentWindow.visible = true;
        Qt.callLater(function() {
            bgWindow.visible = false;
            contentWindow.visible = false;
        });
    }

    Timer {
        id: recalcTimer

        interval: 50
        repeat: false
        onTriggered: {
            if (root._layoutAnimations > 0) {
                root._pendingRecalc = true;
                return ;
            }
            root.recalcSize();
        }
    }

    MatusPanelAnimation {
        id: panelAnim

        isOpen: root.isOpen
        onCloseFinished: {
            contentWindow.visible = false;
            bgWindow.visible = false;
        }
    }

    PanelWindow {
        id: bgWindow

        visible: false
        color: "transparent"
        WlrLayershell.namespace: "matushell:cc:bg"
        WlrLayershell.layer: WlrLayershell.Top
        WlrLayershell.exclusiveZone: -1
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        anchors {
            top: true
            left: true
            right: true
            bottom: true
        }

        MouseArea {
            anchors.fill: parent
            onClicked: root.close()
        }

    }

    PanelWindow {
        id: contentWindow

        visible: false
        color: "transparent"
        WlrLayershell.namespace: "matushell:cc"
        WlrLayershell.layer: WlrLayershell.Overlay
        WlrLayershell.exclusiveZone: -1
        WlrLayershell.keyboardFocus: contentWindow.visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

        anchors {
            left: true
            top: true
        }

        Loader {
            id: contentLoader

            active: true

            sourceComponent: Rectangle {
                id: contentRect

                property alias scrollContentHeight: contentFlickable.contentHeight

                implicitHeight: contentFlickable.contentHeight + root.popupPadding * 2
                implicitWidth: root.popupWidth
                radius: Theming.radiusLg
                color: Theming.surfaceContainer
                border.color: Theming.outlineVariant
                border.width: 1
                clip: true
                opacity: panelAnim.panelOpacity
                scale: panelAnim.panelScale
                transformOrigin: Item.TopRight
                y: panelAnim.panelOffsetY
                Keys.onPressed: function(event) {
                    if (event.key === Qt.Key_Escape) {
                        if (root.expandedSection !== "")
                            root.expandedSection = "";
                        else if (root.networkExpanded)
                            root.networkExpanded = false;
                        else if (root.bluetoothExpanded)
                            root.bluetoothExpanded = false;
                        else
                            root.close();
                        event.accepted = true;
                    }
                }

                Flickable {
                    id: contentFlickable

                    anchors.fill: parent
                    anchors.margins: root.popupPadding
                    contentWidth: width
                    contentHeight: contentInner.implicitHeight
                    clip: true

                    Column {
                        id: contentInner

                        width: parent.width
                        spacing: Theming.spacingMd

                        Column {
                            width: parent.width
                            spacing: Theming.spacingSm

                            Text {
                                text: "Control Center"
                                color: Theming.surfaceOn
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSizeLg
                                font.bold: true
                            }

                            Rectangle {
                                width: parent.width
                                height: 1
                                color: Theming.outlineVariant
                            }

                        }

                        Column {
                            width: parent.width
                            spacing: Theming.spacingSm

                            MatusControlRow {
                                width: parent.width
                                title: "Network"
                                subtitle: MatusServices.MatusNetworkService.ethernetConnected === true ? "Connected (Ethernet)" : (MatusServices.MatusNetworkService.wifiConnected === true ? (MatusServices.MatusNetworkService.currentWifiSSID || "Connected") : "Disconnected")
                                iconName: MatusServices.MatusNetworkService.ethernetConnected === true ? "lan" : (MatusServices.MatusNetworkService.wifiConnected === true ? "network_wifi" : "signal_wifi_off")
                                active: MatusServices.MatusNetworkService.wifiEnabled === true
                                expandable: true
                                expanded: MatusConfig.ccSimultaneousExpand ? root.networkExpanded : root.expandedSection === "network"
                                onToggleClicked: MatusServices.MatusNetworkService.toggleWifi()
                                onExpandClicked: root._toggleExpand("network")
                            }

                            Loader {
                                id: networkLoader

                                property bool _shouldShow: MatusConfig.ccSimultaneousExpand ? root.networkExpanded : root.expandedSection === "network"
                                property real _netFadeOpacity: _shouldShow ? 1 : 0

                                width: parent.width
                                active: true
                                source: "Widgets/MatusNetworkDetail.qml"
                                clip: true
                                visible: _shouldShow || _netFadeOpacity > 0.01
                                height: item ? item.implicitHeight : 0
                                opacity: _netFadeOpacity
                                onLoaded: {
                                    if (item)
                                        item.barWindow = root.barWindow;

                                }

                                Binding {
                                    target: networkLoader.item
                                    property: "barWindow"
                                    value: root.barWindow
                                    when: networkLoader.item !== null
                                }

                                Behavior on height {
                                    SmoothedAnimation {
                                        id: networkHeightAnim

                                        duration: 150
                                        onRunningChanged: root.handleLayoutAnimation(running)
                                    }

                                }

                                Behavior on _netFadeOpacity {
                                    NumberAnimation {
                                        duration: 150
                                    }

                                }

                            }

                            MatusControlRow {
                                width: parent.width
                                title: "Bluetooth"
                                subtitle: MatusServices.MatusBluetoothService.connected === true ? "Connected" : (MatusServices.MatusBluetoothService.btEnabled === true ? "On" : "Off")
                                iconName: "bluetooth"
                                active: MatusServices.MatusBluetoothService.btEnabled === true
                                expandable: true
                                expanded: MatusConfig.ccSimultaneousExpand ? root.bluetoothExpanded : root.expandedSection === "bluetooth"
                                onToggleClicked: MatusServices.MatusBluetoothService.toggle()
                                onExpandClicked: root._toggleExpand("bluetooth")
                            }

                            Loader {
                                id: bluetoothLoader

                                property bool _shouldShow: MatusConfig.ccSimultaneousExpand ? root.bluetoothExpanded : root.expandedSection === "bluetooth"
                                property real _btFadeOpacity: _shouldShow ? 1 : 0
                                property real _cachedHeight: 0
                                property bool _isCollapsing: false

                                width: parent.width
                                active: true
                                source: "Widgets/MatusBluetoothDetail.qml"
                                clip: true
                                visible: _shouldShow || _btFadeOpacity > 0.01
                                height: _shouldShow ? (item ? item.implicitHeight : 0) : (_isCollapsing ? _cachedHeight : 0)
                                opacity: _btFadeOpacity
                                onItemChanged: {
                                    if (_shouldShow && item)
                                        _cachedHeight = item.implicitHeight;

                                }
                                on_ShouldShowChanged: {
                                    if (_shouldShow) {
                                        _isCollapsing = false;
                                        if (item)
                                            _cachedHeight = item.implicitHeight;

                                        return ;
                                    }
                                    _cachedHeight = item ? item.implicitHeight : _cachedHeight;
                                    _isCollapsing = true;
                                    root._freezeWindowSize = true;
                                    root._suppressRecalc = true;
                                }

                                Connections {
                                    function onImplicitHeightChanged() {
                                        if (bluetoothLoader._shouldShow && bluetoothLoader.item)
                                            bluetoothLoader._cachedHeight = bluetoothLoader.item.implicitHeight;

                                    }

                                    target: bluetoothLoader.item
                                    ignoreUnknownSignals: true
                                }

                                Behavior on height {
                                    SmoothedAnimation {
                                        id: bluetoothHeightAnim

                                        duration: 150
                                        onRunningChanged: {
                                            root.handleLayoutAnimation(running);
                                            if (!running && !bluetoothLoader._shouldShow) {
                                                bluetoothLoader._isCollapsing = false;
                                                root._suppressRecalc = false;
                                                root.recalcSize();
                                                root._freezeWindowSize = false;
                                            }
                                        }
                                    }

                                }

                                Behavior on _btFadeOpacity {
                                    NumberAnimation {
                                        duration: 150
                                    }

                                }

                            }

                            Rectangle {
                                width: parent.width
                                height: 1
                                color: Theming.outlineVariant
                            }

                            MatusSliderRow {
                                width: parent.width
                                title: "Volume"
                                iconName: MatusServices.MatusAudioService.outputMuted === true ? "volume_off" : "volume_up"
                                value: MatusServices.MatusAudioService.outputVolume || 0
                                sliderEnabled: MatusServices.MatusAudioService.hasOutput === true
                                active: MatusServices.MatusAudioService.hasOutput === true && !MatusServices.MatusAudioService.outputMuted && MatusServices.MatusAudioService.outputVolume > 0
                                unit: "%"
                                onSliderValueChanged: function(v) {
                                    MatusServices.MatusAudioService.setOutputVolume(v);
                                }
                                onIconClicked: MatusServices.MatusAudioService.toggleOutputMute()
                            }

                            MatusSliderRow {
                                width: parent.width
                                title: "Microphone"
                                iconName: MatusServices.MatusAudioService.inputMuted === true ? "mic_off" : "mic"
                                value: MatusServices.MatusAudioService.inputVolume || 0
                                sliderEnabled: MatusServices.MatusAudioService.hasInput === true
                                active: MatusServices.MatusAudioService.hasInput === true && !MatusServices.MatusAudioService.inputMuted && MatusServices.MatusAudioService.inputVolume > 0
                                unit: "%"
                                onSliderValueChanged: function(v) {
                                    MatusServices.MatusAudioService.setInputVolume(v);
                                }
                                onIconClicked: MatusServices.MatusAudioService.toggleInputMute()
                            }

                            MatusSliderRow {
                                width: parent.width
                                title: "Brightness"
                                iconName: "brightness_6"
                                value: MatusServices.MatusDisplayService.brightness || 0
                                sliderEnabled: MatusServices.MatusDisplayService.available === true
                                active: MatusServices.MatusDisplayService.available === true && MatusServices.MatusDisplayService.brightness > 0
                                unit: "%"
                                onSliderValueChanged: function(v) {
                                    MatusServices.MatusDisplayService.setBrightness(v);
                                }
                            }

                        }

                        Rectangle {
                            width: parent.width
                            height: 1
                            color: Theming.outlineVariant
                        }

                        Rectangle {
                            width: parent.width
                            height: 40
                            radius: Theming.radius
                            color: Theming.surfaceContainerHigh
                            border.color: Theming.outlineVariant
                            border.width: 1

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: Theming.spacingMd
                                anchors.rightMargin: Theming.spacingMd
                                spacing: Theming.spacingMd

                                Text {
                                    text: "settings"
                                    color: Theming.surfaceVariantOn
                                    font.family: Theming.fontFamilyIcon
                                    font.pixelSize: 16
                                    Layout.alignment: Qt.AlignVCenter
                                }

                                Text {
                                    text: "Settings"
                                    color: Theming.surfaceOn
                                    font.family: Theming.fontFamily
                                    font.pixelSize: Theming.fontSize
                                    font.bold: true
                                    Layout.fillWidth: true
                                }

                                Text {
                                    text: "chevron_right"
                                    color: Theming.surfaceVariantOn
                                    font.family: Theming.fontFamilyIcon
                                    font.pixelSize: 16
                                    Layout.alignment: Qt.AlignVCenter
                                }

                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    root.close();
                                    if (root.settingsRef)
                                        root.settingsRef.toggle();

                                }
                            }

                        }

                    }

                }

            }

        }

        Connections {
            function onImplicitHeightChanged() {
                if (root.isOpen && !root._suppressRecalc)
                    root.scheduleRecalc();

            }

            target: contentLoader.item
            ignoreUnknownSignals: true
        }

        Behavior on implicitHeight {
            enabled: !root._freezeWindowSize

            SmoothedAnimation {
                duration: 150
                onRunningChanged: root.handleLayoutAnimation(running)
            }

        }

    }

}
