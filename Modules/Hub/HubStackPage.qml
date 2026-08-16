pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import qs.Core
import qs.Modules.Hub

// Nexus StackPage: a StackView driven by HubState signals. The sub-page index
// stack in HubState survives page destruction, so Component.onCompleted
// replays the full navigation depth (without animation) when this StackPage
// is re-created after a top-level tab switch.
StackView {
    id: root

    // --- Public API ---
    required property HubState hubState
    default property list<Component> pages

    // --- Functions ---
    function openSubPage(idx: int, immediate: bool): void {
        const page = root.pages[idx];
        if (!page) {
            MatusLogger.warn("Hub", "HubStackPage: invalid sub-page index " + idx);
            root.hubState.closeSubPage();
            return;
        }
        push(page, { hubState: root.hubState }, immediate ? StackView.Immediate : StackView.PushTransition);
    }

    // --- Bindings ---
    clip: busy

    pushEnter: Transition {
        ParallelAnimation {
            NumberAnimation {
                property: "opacity"
                from: 0
                to: 1
                duration: Theming.motionDurationFastEffects
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theming.motionCurveFastEffects
            }

            NumberAnimation {
                property: "x"
                from: Theming.spacingXl * 2
                to: 0
                duration: Theming.motionDurationDefaultSpatial
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theming.motionCurveDefaultSpatial
            }
        }
    }

    pushExit: Transition {
        NumberAnimation {
            property: "opacity"
            from: 1
            to: 0
            duration: Theming.motionDurationFastEffects
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveFastEffects
        }
    }

    popEnter: Transition {
        ParallelAnimation {
            NumberAnimation {
                property: "opacity"
                from: 0
                to: 1
                duration: Theming.motionDurationFastEffects
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theming.motionCurveFastEffects
            }

            NumberAnimation {
                property: "x"
                from: -(Theming.spacingXl * 2)
                to: 0
                duration: Theming.motionDurationDefaultSpatial
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theming.motionCurveDefaultSpatial
            }
        }
    }

    popExit: Transition {
        NumberAnimation {
            property: "opacity"
            from: 1
            to: 0
            duration: Theming.motionDurationFastEffects
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveFastEffects
        }
    }

    // --- Child Objects ---
    Component.onCompleted: {
        // Push index 0 (the home view) immediately, then replay any sub-pages
        // from the state stack — restoring depth after a tab switch recreation.
        openSubPage(0, true);
        for (const idx of root.hubState.subPageIdxStack) {
            openSubPage(idx, true);
        }
    }

    Connections {
        function onSubPageOpened(idx: int) {
            root.openSubPage(idx, false);
        }

        function onSubPageClosed() {
            if (root.depth > 1)
                root.pop();
        }

        target: root.hubState
    }
}
