pragma ComponentBehavior: Bound

import QtQuick

// Nexus-style navigation state. One instance lives on the Hub window, resolved
// by HubPageBase/HubStackPage via the window scope (QsWindow.window.hubState)
// — never a singleton. The subPageIdxStack outlives top-level page destruction
// so HubStackPage can replay the exact navigation depth when a page is
// re-created after a tab switch.
QtObject {
    id: root

    // --- Public API ---
    property int currentPageIdx: 0

    // Mirrors the HubStackPage depth past the home view (depth = stack.length + 1).
    property list<int> subPageIdxStack

    // True while HubPages swaps the top-level page — sub-page navigation
    // signals must not reach the outgoing (dying) page during the fade-out.
    property bool pageTransitioning: false

    signal subPageOpened(idx: int)
    signal subPageClosed
    signal subPagesReset

    // --- Functions ---
    function openSubPage(idx: int): void {
        subPageIdxStack.push(idx);
        subPageOpened(idx);
    }

    // Queue a sub-page for the replay path only — no subPageOpened broadcast.
    // For deep links that swap the top-level page: the broadcast would reach
    // the outgoing page (which rejects foreign indices and pops the stack)
    // instead of the incoming page, which replays the stack on creation.
    function queueSubPage(idx: int): void {
        subPageIdxStack.push(idx);
    }

    function closeSubPage(): void {
        subPageClosed();
        subPageIdxStack.pop();
    }

    // Pop every sub-page back to the home view — for deep links that replace
    // the current navigation instead of pushing on top of it.
    function resetSubPages(): void {
        subPageIdxStack.length = 0;
        subPagesReset();
    }

    // --- Bindings ---
    // Clear sub-page stack whenever the top-level page changes so a freshly
    // incubated StackPage starts from the home view (depth 1).
    onCurrentPageIdxChanged: subPageIdxStack.length = 0
}
