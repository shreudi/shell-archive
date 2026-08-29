import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Visual
import qs.Modules.Bar.Popout.SystemMonitor.Components

Rectangle {
    id: networkCard

    // --- Local State ---
    // Dynamic axis: floored at 1 KB/s, growing to the larger
    // direction peak; smoothMax eases toward the target.
    property real targetMax: 1024
    property real smoothMax: targetMax
    property real cardHeight: Math.round(148 * Theming.paddingMultiplier)

    function retargetAxis() {
        var peak = 1024;
        var down = MatusNetworkUsageService.downHistory;
        for (var i = 0; i < down.length; i++)
            peak = Math.max(peak, down[i]);
        var up = MatusNetworkUsageService.upHistory;
        for (var j = 0; j < up.length; j++)
            peak = Math.max(peak, up[j]);
        targetMax = peak;
    }

    width: parent ? parent.width : 200
    height: cardHeight
    radius: Theming.radius
    color: Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.layerTransparency)

    Connections {
        function onDownHistoryChanged() {
            networkCard.retargetAxis();
            slideAnim.restart();
        }

        target: MatusNetworkUsageService
    }

    Behavior on smoothMax {
        NumberAnimation {
            duration: Theming.motionDurationDefaultEffects
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveDefaultEffects
        }
    }

    // Scrolls the graph left by one sample step per tick,
    // exactly synced to the service's poll interval.
    NumberAnimation {
        id: slideAnim

        target: netGraph
        property: "slideProgress"
        from: 0
        to: 1
        duration: MatusNetworkUsageService.pollIntervalMs
        easing.type: Easing.Linear
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Theming.spacingMd
        spacing: Theming.spacing

        // Header: title left, session totals right
        RowLayout {
            Layout.fillWidth: true
            spacing: Theming.spacingSm

            MatusIcon {
                text: "swap_vert"
                color: Theming.primary
                font.pixelSize: Theming.iconSizeSm
            }

            Text {
                Layout.fillWidth: true
                text: "Network"
                color: Theming.surfaceOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSmaller
                font.variableAxes: Theming.fontAxesMedium
            }

            MatusIcon {
                text: "download"
                color: Theming.withAlpha(Theming.surfaceVariantOn, Theming.opacityHint)
                font.pixelSize: Theming.fontSizeSmaller
            }

            Text {
                text: MatusNetworkUsageService.formatBytes(MatusNetworkUsageService.downloadTotal)
                color: Theming.withAlpha(Theming.surfaceVariantOn, Theming.opacityHint)
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSmallest
            }

            MatusIcon {
                text: "upload"
                color: Theming.withAlpha(Theming.surfaceVariantOn, Theming.opacityHint)
                font.pixelSize: Theming.fontSizeSmaller
            }

            Text {
                text: MatusNetworkUsageService.formatBytes(MatusNetworkUsageService.uploadTotal)
                color: Theming.withAlpha(Theming.surfaceVariantOn, Theming.opacityHint)
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSmallest
            }
        }

        // Graph area with the collecting-data placeholder
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            NetworkGraph {
                id: netGraph

                anchors.fill: parent
                upHistory: MatusNetworkUsageService.upHistory
                downHistory: MatusNetworkUsageService.downHistory
                historyLength: MatusNetworkUsageService.historySize
                maxValue: networkCard.smoothMax
            }

            Text {
                anchors.centerIn: parent
                visible: MatusNetworkUsageService.downHistory.length < 2
                text: "Collecting data..."
                color: Theming.withAlpha(Theming.surfaceVariantOn, Theming.opacityHint)
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSmallest
            }
        }

        // Download row: live rate
        RowLayout {
            Layout.fillWidth: true
            spacing: Theming.spacingSm

            MatusIcon {
                text: "download"
                color: Theming.tertiary
                font.pixelSize: Theming.iconSizeSm
            }

            Text {
                Layout.fillWidth: true
                text: "Download"
                color: Theming.withAlpha(Theming.surfaceVariantOn, Theming.opacityHint)
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSmaller
            }

            Text {
                text: MatusNetworkUsageService.formatBytesRate(MatusNetworkUsageService.downloadSpeed)
                color: Theming.tertiary
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSmaller
                font.variableAxes: Theming.fontAxesDemiBold
            }
        }

        // Upload row: live rate
        RowLayout {
            Layout.fillWidth: true
            spacing: Theming.spacingSm

            MatusIcon {
                text: "upload"
                color: Theming.secondary
                font.pixelSize: Theming.iconSizeSm
            }

            Text {
                Layout.fillWidth: true
                text: "Upload"
                color: Theming.withAlpha(Theming.surfaceVariantOn, Theming.opacityHint)
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSmaller
            }

            Text {
                text: MatusNetworkUsageService.formatBytesRate(MatusNetworkUsageService.uploadSpeed)
                color: Theming.secondary
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSmaller
                font.variableAxes: Theming.fontAxesDemiBold
            }
        }
    }
}
