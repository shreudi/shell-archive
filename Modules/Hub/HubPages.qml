pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Modules.Hub

// Nexus Pages equivalent: hosts exactly one incubated top-level Hub page.
// Switching fades out, destroys the old page, and incubates the new one
// asynchronously via PageCompRegistry.
Item {
    id: root

    // --- Public API ---
    required property HubState hubState
    readonly property alias currentItem: root.currentPage

    // --- Local State ---
    property Item currentPage: null
    property int lastPageIdx: 0

    // --- Functions ---
    function loadPage(idx: int): void {
        if (root.currentPage) {
            root.currentPage.destroy();
            root.currentPage = null;
        }

        const comp = PageCompRegistry.pageComps[idx] ?? null;
        if (!comp) {
            MatusLogger.warn("Hub", "HubPages: no component for index " + idx);
            return;
        }

        const incubator = comp.incubateObject(container, { hubState: root.hubState });
        const attach = () => {
            incubator.object.anchors.fill = container;
            root.currentPage = incubator.object;
        };

        if (incubator.status === Component.Ready) {
            attach();
        } else {
            incubator.onStatusChanged = status => {
                if (status === Component.Ready)
                    attach();
            };
        }
    }

    // --- Child Objects ---
    Component.onCompleted: root.loadPage(root.hubState.currentPageIdx)

    // Container that fades during page transitions
    Item {
        id: container

        anchors.fill: parent
    }

    // Crossfade animation on top-level page switch
    SequentialAnimation {
        id: switchAnim

        NumberAnimation {
            target: container
            property: "opacity"
            to: 0
            duration: Theming.motionDurationFastEffects
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveFastEffects
        }

        ScriptAction {
            script: root.loadPage(root.hubState.currentPageIdx)
        }

        NumberAnimation {
            target: container
            property: "opacity"
            to: 1
            duration: Theming.motionDurationFastEffects
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveFastEffects
        }
    }

    Connections {
        function onCurrentPageIdxChanged() {
            switchAnim.restart();
        }

        target: root.hubState
    }
}
