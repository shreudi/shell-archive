pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import Quickshell
import qs.Core
import qs.Components.Animations
import qs.Modules.Hub

// Nexus StackPage: a StackView driven by HubState signals. The sub-page index
// stack in HubState survives page destruction, so Component.onCompleted
// replays the full navigation depth (without animation) when this StackPage
// is re-created after a top-level tab switch.
//
// hubState is resolved from the Hub window scope instead of being passed via
// incubateObject/push initial properties — required properties on dynamically
// incubated components fail to apply and warn at runtime.
StackView {
    id: root

    // --- Public API ---
    default property list<Component> pages
    // Registry index of this category in PageRegistry (matches hubState.currentPageIdx).
    // Prevents an outgoing or incubating StackPage from reacting to subpage signals
    // or replaying stack state intended for another category.
    property int pageIdx: -1

    // --- Local State ---
    readonly property HubState hubState: QsWindow.window?.hubState ?? null

    // --- Functions ---
    function openSubPage(idx: int, immediate: bool): void {
        if (root.pageIdx >= 0 && root.hubState && root.hubState.currentPageIdx !== root.pageIdx)
            return;

        const page = root.pages[idx];
        if (!page) {
            MatusLogger.warn("Hub", "HubStackPage: invalid sub-page index " + idx);
            root.hubState?.closeSubPage();
            return;
        }
        push(page, immediate ? StackView.Immediate : StackView.PushTransition);
    }

    function replayFromState(): void {
        if (root.depth > 1 || !root.hubState)
            return;
        if (root.pageIdx >= 0 && root.hubState.currentPageIdx !== root.pageIdx)
            return;

        // Push index 0 (the home view) immediately, then replay any sub-pages
        // from the state stack — restoring depth after a tab switch recreation.
        root.openSubPage(0, true);
        for (const idx of root.hubState.subPageIdxStack) {
            root.openSubPage(idx, true);
        }
    }

    // --- Bindings ---
    clip: busy

    // Forward/backward navigation: horizontal slide + fade on the Emphasized
    // spline — it is non-overshooting, so a sliding page never overshoots
    pushEnter: Transition {
        ParallelAnimation {
            MatusAnim {
                property: "opacity"
                from: 0
                to: 1
                type: MatusAnim.Emphasized
            }

            MatusAnim {
                property: "x"
                from: Theming.spacingXl * 2
                to: 0
                type: MatusAnim.Emphasized
            }
        }
    }

    pushExit: Transition {
        MatusAnim {
            property: "opacity"
            from: 1
            to: 0
            type: MatusAnim.Emphasized
        }
    }

    popEnter: Transition {
        ParallelAnimation {
            MatusAnim {
                property: "opacity"
                from: 0
                to: 1
                type: MatusAnim.Emphasized
            }

            MatusAnim {
                property: "x"
                from: -(Theming.spacingXl * 2)
                to: 0
                type: MatusAnim.Emphasized
            }
        }
    }

    popExit: Transition {
        MatusAnim {
            property: "opacity"
            from: 1
            to: 0
            type: MatusAnim.Emphasized
        }
    }

    // --- Child Objects ---
    Component.onCompleted: root.replayFromState()

    // Window scope can resolve after completion — replay once it does.
    onHubStateChanged: root.replayFromState()

    Connections {
        function onSubPageOpened(idx: int) {
            root.openSubPage(idx, false);
        }

        function onSubPageClosed() {
            if (root.depth > 1)
                root.pop();
        }

        function onSubPagesReset() {
            if (root.depth > 1)
                root.pop(null, StackView.Immediate);
        }

        // Ignore navigation while a top-level page swap is in flight — the
        // outgoing page must not react before it is destroyed. Null-safe:
        // hubState resolves from the window scope, which may not exist yet
        // during incubation (enabled stays true; target is null anyway).
        enabled: !root.hubState?.pageTransitioning && (root.pageIdx < 0 || !root.hubState || root.hubState.currentPageIdx === root.pageIdx)
        target: root.hubState
    }
}
