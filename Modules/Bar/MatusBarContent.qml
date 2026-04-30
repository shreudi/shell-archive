import QtQuick
import qs.Common
import qs.Widgets
import qs.Modules.Bar

Item {
    id: root

    anchors.fill: parent

    Item {
        id: horizontalLayout
        anchors.fill: parent
        visible: !barWindow.isVertical

        Item {
            id: leftSection
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            height: Theme.widgetHeight

            Row {
                id: leftRow
                spacing: SettingsData.widgetSpacing
                anchors.verticalCenter: parent.verticalCenter

                Repeater {
                    model: SettingsData.barWidgets.left ?? []

                    MatusWidgetHost {
                        widgetId: modelData
                        parentScreen: barWindow.modelData
                        panelWindow: barWindow
                        section: "left"
                        anchors.verticalCenter: parent ? parent.verticalCenter : undefined
                    }
                }
            }
        }

        Item {
            id: centerSection
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: parent.width

            property var centerWidgets: []
            property int totalWidgets: 0
            property real totalSize: 0
            readonly property real widgetSpacing: SettingsData.widgetSpacing

            function updateLayout() {
                if (width <= 0 || !visible) return
                if (SettingsData.centeringMode === "geometric") {
                    applyGeometricLayout()
                } else {
                    applyIndexLayout()
                }
            }

            function applyGeometricLayout() {
                centerWidgets = []
                totalWidgets = 0
                totalSize = 0

                for (var i = 0; i < centerRepeater.count; i++) {
                    const loader = centerRepeater.itemAt(i)
                    if (loader && loader.active && loader.item) {
                        centerWidgets.push(loader.item)
                        totalWidgets++
                        totalSize += loader.item.implicitWidth
                    }
                }

                if (totalWidgets === 0) return
                if (totalWidgets > 1)
                    totalSize += widgetSpacing * (totalWidgets - 1)

                const parentCenter = width / 2
                let currentPos = parentCenter - (totalSize / 2)

                centerWidgets.forEach(function(widget) {
                    widget.x = currentPos
                    currentPos += widget.implicitWidth + widgetSpacing
                })
            }

            function applyIndexLayout() {
                centerWidgets = []
                totalWidgets = 0
                totalSize = 0

                let configuredMiddleWidget = null
                let configuredLeftWidget = null
                let configuredRightWidget = null

                const configuredWidgets = centerRepeater.count
                const isOddConfigured = configuredWidgets % 2 === 1
                const configuredMiddlePos = Math.floor(configuredWidgets / 2)
                const configuredLeftPos = isOddConfigured ? -1 : ((configuredWidgets / 2) - 1)
                const configuredRightPos = isOddConfigured ? -1 : (configuredWidgets / 2)

                for (var i = 0; i < centerRepeater.count; i++) {
                    const wrapper = centerRepeater.itemAt(i)
                    if (!wrapper) continue

                    if (isOddConfigured && i === configuredMiddlePos && wrapper.active && wrapper.item)
                        configuredMiddleWidget = wrapper.item
                    if (!isOddConfigured && i === configuredLeftPos && wrapper.active && wrapper.item)
                        configuredLeftWidget = wrapper.item
                    if (!isOddConfigured && i === configuredRightPos && wrapper.active && wrapper.item)
                        configuredRightWidget = wrapper.item

                    if (wrapper.active && wrapper.item) {
                        centerWidgets.push(wrapper.item)
                        totalWidgets++
                        totalSize += wrapper.item.implicitWidth
                    }
                }

                if (totalWidgets === 0) return
                if (totalWidgets > 1)
                    totalSize += widgetSpacing * (totalWidgets - 1)

                positionWidgetsByIndex(configuredWidgets, configuredMiddleWidget, configuredLeftWidget, configuredRightWidget)
            }

            function positionWidgetsByIndex(configuredWidgets, configuredMiddleWidget, configuredLeftWidget, configuredRightWidget) {
                const parentCenter = width / 2
                const isOddConfigured = configuredWidgets % 2 === 1

                if (isOddConfigured && configuredMiddleWidget) {
                    const middleIndex = centerWidgets.indexOf(configuredMiddleWidget)
                    configuredMiddleWidget.x = parentCenter - (configuredMiddleWidget.implicitWidth / 2)

                    let currentPos = configuredMiddleWidget.x
                    for (var i = middleIndex - 1; i >= 0; i--) {
                        currentPos -= (widgetSpacing + centerWidgets[i].implicitWidth)
                        centerWidgets[i].x = currentPos
                    }

                    currentPos = configuredMiddleWidget.x + configuredMiddleWidget.implicitWidth
                    for (var i = middleIndex + 1; i < totalWidgets; i++) {
                        currentPos += widgetSpacing
                        centerWidgets[i].x = currentPos
                        currentPos += centerWidgets[i].implicitWidth
                    }
                    return
                }

                if (totalWidgets === 1) {
                    centerWidgets[0].x = parentCenter - (centerWidgets[0].implicitWidth / 2)
                    return
                }

                if (!configuredLeftWidget || !configuredRightWidget) {
                    if (totalWidgets % 2 === 1) {
                        const middleIndex = Math.floor(totalWidgets / 2)
                        const middleWidget = centerWidgets[middleIndex]
                        if (!middleWidget) return
                        middleWidget.x = parentCenter - (middleWidget.implicitWidth / 2)

                        let currentPos = middleWidget.x
                        for (var i = middleIndex - 1; i >= 0; i--) {
                            currentPos -= (widgetSpacing + centerWidgets[i].implicitWidth)
                            centerWidgets[i].x = currentPos
                        }

                        currentPos = middleWidget.x + middleWidget.implicitWidth
                        for (var i = middleIndex + 1; i < totalWidgets; i++) {
                            currentPos += widgetSpacing
                            centerWidgets[i].x = currentPos
                            currentPos += centerWidgets[i].implicitWidth
                        }
                    } else {
                        const leftIndex = (totalWidgets / 2) - 1
                        const rightIndex = totalWidgets / 2
                        const fallbackLeft = centerWidgets[leftIndex]
                        const fallbackRight = centerWidgets[rightIndex]
                        if (!fallbackLeft || !fallbackRight) return

                        const halfSpacing = widgetSpacing / 2
                        fallbackLeft.x = parentCenter - halfSpacing - fallbackLeft.implicitWidth
                        fallbackRight.x = parentCenter + halfSpacing

                        let currentPos = fallbackLeft.x
                        for (var i = leftIndex - 1; i >= 0; i--) {
                            currentPos -= (widgetSpacing + centerWidgets[i].implicitWidth)
                            centerWidgets[i].x = currentPos
                        }

                        currentPos = fallbackRight.x + fallbackRight.implicitWidth
                        for (var i = rightIndex + 1; i < totalWidgets; i++) {
                            currentPos += widgetSpacing
                            centerWidgets[i].x = currentPos
                            currentPos += centerWidgets[i].implicitWidth
                        }
                    }
                    return
                }

                const leftIndex = centerWidgets.indexOf(configuredLeftWidget)
                const rightIndex = centerWidgets.indexOf(configuredRightWidget)
                const halfSpacing = widgetSpacing / 2

                configuredLeftWidget.x = parentCenter - halfSpacing - configuredLeftWidget.implicitWidth
                configuredRightWidget.x = parentCenter + halfSpacing

                let currentPos = configuredLeftWidget.x
                for (var i = leftIndex - 1; i >= 0; i--) {
                    currentPos -= (widgetSpacing + centerWidgets[i].implicitWidth)
                    centerWidgets[i].x = currentPos
                }

                currentPos = configuredRightWidget.x + configuredRightWidget.implicitWidth
                for (var i = rightIndex + 1; i < totalWidgets; i++) {
                    currentPos += widgetSpacing
                    centerWidgets[i].x = currentPos
                    currentPos += centerWidgets[i].implicitWidth
                }
            }

            Timer {
                id: centerLayoutTimer
                interval: 0
                repeat: false
                onTriggered: centerSection.updateLayout()
            }

            Component.onCompleted: centerLayoutTimer.restart()

            onWidthChanged: {
                if (width > 0) centerLayoutTimer.restart()
            }

            Repeater {
                id: centerRepeater
                model: SettingsData.barWidgets.center ?? []

                Item {
                    id: centerWrapper
                    property string widgetId: modelData
                    width: centerLoader.item ? centerLoader.item.implicitWidth : 0
                    height: centerLoader.item ? centerLoader.item.implicitHeight : 0

                    readonly property bool active: centerLoader.active
                    readonly property var item: centerLoader.item

                    MatusWidgetHost {
                        id: centerLoader
                        widgetId: centerWrapper.widgetId
                        parentScreen: barWindow.modelData
                        panelWindow: barWindow
                        section: "center"
                        anchors.verticalCenter: parent.verticalCenter

                        onContentItemReady: function(item) {
                            item.implicitWidthChanged.connect(function() { centerLayoutTimer.restart() })
                            centerLayoutTimer.restart()
                        }
                    }

                    onActiveChanged: centerLayoutTimer.restart()
                }
            }

            Connections {
                target: SettingsData
                function onCenteringModeChanged() { centerLayoutTimer.restart() }
                function onBarWidgetsChanged() { centerLayoutTimer.restart() }
            }
        }

        Item {
            id: rightSection
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            height: Theme.widgetHeight
            width: rightRow.implicitWidth

            Row {
                id: rightRow
                spacing: SettingsData.widgetSpacing
                anchors.verticalCenter: parent.verticalCenter

                Repeater {
                    model: SettingsData.barWidgets.right ?? []

                    MatusWidgetHost {
                        widgetId: modelData
                        parentScreen: barWindow.modelData
                        panelWindow: barWindow
                        section: "right"
                        anchors.verticalCenter: parent ? parent.verticalCenter : undefined
                    }
                }
            }
        }
    }

    Item {
        id: verticalLayout
        anchors.fill: parent
        visible: barWindow.isVertical

        Column {
            id: verticalTop
            anchors.top: parent.top
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: SettingsData.widgetSpacing

            Repeater {
                model: SettingsData.barWidgets.left ?? []

                MatusWidgetHost {
                    widgetId: modelData
                    parentScreen: barWindow.modelData
                    panelWindow: barWindow
                    section: "left"
                    anchors.horizontalCenter: parent ? parent.horizontalCenter : undefined
                }
            }
        }

        Item {
            id: verticalCenter
            anchors.fill: parent
            visible: barWindow.isVertical

            property var centerWidgets: []
            property int totalWidgets: 0
            property real totalSize: 0
            readonly property real widgetSpacing: SettingsData.widgetSpacing

            function updateLayout() {
                if (height <= 0 || !visible) return
                if (SettingsData.centeringMode === "geometric") {
                    applyGeometricLayoutVertical()
                } else {
                    applyIndexLayoutVertical()
                }
            }

            function applyGeometricLayoutVertical() {
                centerWidgets = []
                totalWidgets = 0
                totalSize = 0

                for (var i = 0; i < vCenterRepeater.count; i++) {
                    const loader = vCenterRepeater.itemAt(i)
                    if (loader && loader.active && loader.item) {
                        centerWidgets.push(loader.item)
                        totalWidgets++
                        totalSize += loader.item.implicitHeight
                    }
                }

                if (totalWidgets === 0) return
                if (totalWidgets > 1)
                    totalSize += widgetSpacing * (totalWidgets - 1)

                const parentCenter = height / 2
                let currentPos = parentCenter - (totalSize / 2)

                centerWidgets.forEach(function(widget) {
                    widget.y = currentPos
                    currentPos += widget.implicitHeight + widgetSpacing
                })
            }

            function applyIndexLayoutVertical() {
                centerWidgets = []
                totalWidgets = 0

                for (var i = 0; i < vCenterRepeater.count; i++) {
                    const loader = vCenterRepeater.itemAt(i)
                    if (loader && loader.active && loader.item) {
                        centerWidgets.push(loader.item)
                        totalWidgets++
                    }
                }

                if (totalWidgets === 0) return

                const parentCenter = height / 2
                const middleIndex = Math.floor(totalWidgets / 2)

                if (totalWidgets % 2 === 1) {
                    const middleWidget = centerWidgets[middleIndex]
                    if (!middleWidget) return
                    middleWidget.y = parentCenter - (middleWidget.implicitHeight / 2)

                    let currentPos = middleWidget.y
                    for (var i = middleIndex - 1; i >= 0; i--) {
                        currentPos -= (widgetSpacing + centerWidgets[i].implicitHeight)
                        centerWidgets[i].y = currentPos
                    }

                    currentPos = middleWidget.y + middleWidget.implicitHeight
                    for (var i = middleIndex + 1; i < totalWidgets; i++) {
                        currentPos += widgetSpacing
                        centerWidgets[i].y = currentPos
                        currentPos += centerWidgets[i].implicitHeight
                    }
                } else {
                    const leftIndex = (totalWidgets / 2) - 1
                    const rightIndex = totalWidgets / 2
                    const fallbackLeft = centerWidgets[leftIndex]
                    const fallbackRight = centerWidgets[rightIndex]
                    if (!fallbackLeft || !fallbackRight) return

                    const halfSpacing = widgetSpacing / 2
                    fallbackLeft.y = parentCenter - halfSpacing - fallbackLeft.implicitHeight
                    fallbackRight.y = parentCenter + halfSpacing

                    let currentPos = fallbackLeft.y
                    for (var i = leftIndex - 1; i >= 0; i--) {
                        currentPos -= (widgetSpacing + centerWidgets[i].implicitHeight)
                        centerWidgets[i].y = currentPos
                    }

                    currentPos = fallbackRight.y + fallbackRight.implicitHeight
                    for (var i = rightIndex + 1; i < totalWidgets; i++) {
                        currentPos += widgetSpacing
                        centerWidgets[i].y = currentPos
                        currentPos += centerWidgets[i].implicitHeight
                    }
                }
            }

            Timer {
                id: vCenterLayoutTimer
                interval: 0
                repeat: false
                onTriggered: verticalCenter.updateLayout()
            }

            Component.onCompleted: vCenterLayoutTimer.restart()

            onHeightChanged: {
                if (height > 0) vCenterLayoutTimer.restart()
            }

            Repeater {
                id: vCenterRepeater
                model: SettingsData.barWidgets.center ?? []

                Item {
                    id: vCenterWrapper
                    property string widgetId: modelData
                    width: parent ? parent.width : 0
                    height: vCenterLoader.item ? vCenterLoader.item.implicitHeight : 0

                    readonly property bool active: vCenterLoader.active
                    readonly property var item: vCenterLoader.item

                    MatusWidgetHost {
                        id: vCenterLoader
                        widgetId: vCenterWrapper.widgetId
                        parentScreen: barWindow.modelData
                        panelWindow: barWindow
                        section: "center"
                        anchors.horizontalCenter: parent.horizontalCenter

                        onContentItemReady: function(item) {
                            item.implicitHeightChanged.connect(function() { vCenterLayoutTimer.restart() })
                            vCenterLayoutTimer.restart()
                        }
                    }

                    onActiveChanged: vCenterLayoutTimer.restart()
                }
            }

            Connections {
                target: SettingsData
                function onCenteringModeChanged() { vCenterLayoutTimer.restart() }
                function onBarWidgetsChanged() { vCenterLayoutTimer.restart() }
            }
        }

        Column {
            id: verticalBottom
            anchors.bottom: parent.bottom
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: SettingsData.widgetSpacing

            Repeater {
                model: SettingsData.barWidgets.right ?? []

                MatusWidgetHost {
                    widgetId: modelData
                    parentScreen: barWindow.modelData
                    panelWindow: barWindow
                    section: "right"
                    anchors.horizontalCenter: parent ? parent.horizontalCenter : undefined
                }
            }
        }
    }
}
