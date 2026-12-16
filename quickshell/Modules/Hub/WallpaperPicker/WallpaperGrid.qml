pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import qs.Core
import qs.Components.Visual

// Shared responsive wallpaper thumbnail grid with edge fade and themed scrollbar.
GridView {
    id: root

    readonly property int itemWidth: Math.max(0, cellWidth - Theming.spacingMd)
    readonly property int itemHeight: Math.max(0, cellHeight - Theming.spacingMd)
    readonly property int _desktopBreakpoint: Math.round(900 * Theming.paddingMultiplier)
    property real _cascadeProgress: 0.0
    property bool _cascadeSnapping: false
    readonly property int _cascadeCount: Math.min(20, Math.max(1, root.count))
    readonly property int _cascadeTotalMs: MatusMotion.cascadeTotalMs(root._cascadeCount)

    function cascadeTFor(index: int): real {
        return MatusMotion.cascadeT(root._cascadeProgress, index, root._cascadeCount)
    }

    function resetCascade(): void {
        root._cascadeSnapping = true
        root._cascadeProgress = 0.0
        root._cascadeSnapping = false
    }

    function restartCascade(): void {
        root.resetCascade()
        root._cascadeProgress = 1.0
    }

    clip: true
    flickableDirection: Flickable.VerticalFlick
    reuseItems: true
    leftMargin: Theming.spacingLg
    topMargin: Theming.spacingLg
    // Accounts for grid cell trailing spacingMd so right inset matches leftMargin
    rightMargin: Math.round(4 * Theming.spacingMultiplier)
    bottomMargin: Math.round(68 * Theming.paddingMultiplier)
    cellWidth: Math.max(1, Math.floor((width - leftMargin * 2 + Theming.spacingMd) / (width > _desktopBreakpoint ? 4 : 3)))
    cellHeight: Math.max(1, Math.floor(cellWidth * 0.58))
    layer.enabled: root.visible && root.contentHeight > root.height && root.visibleArea.yPosition > 0.001

    layer.effect: MatusFadeEffect {
        view: root
        fadeBottom: false
    }

    Component.onCompleted: {
        if (visible)
            Qt.callLater(root.restartCascade)
    }

    onVisibleChanged: {
        if (visible)
            root.restartCascade()
        else
            root.resetCascade()
    }

    // Linear scalar; per-tile slices carry MatusMotion.easeSpatial (EditModeDrawer pattern)
    Behavior on _cascadeProgress {
        enabled: !root._cascadeSnapping

        NumberAnimation {
            duration: root._cascadeTotalMs
            alwaysRunToEnd: true
        }
    }

    ScrollBar.vertical: MatusScrollBar {
        thickness: Math.round(6 * Theming.paddingMultiplier)
        rightPadding: Math.round(5 * Theming.paddingMultiplier)
        implicitWidth: thickness + rightPadding
        topPadding: Math.round(28 * Theming.paddingMultiplier)
        bottomPadding: Math.round(12 * Theming.paddingMultiplier)
        z: 10
        flickable: root
    }
}
