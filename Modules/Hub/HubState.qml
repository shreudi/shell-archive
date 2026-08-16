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

    signal subPageOpened(idx: int)
    signal subPageClosed

    // --- Functions ---
    function openSubPage(idx: int): void {
        subPageIdxStack.push(idx);
        subPageOpened(idx);
    }

    function closeSubPage(): void {
        subPageClosed();
        subPageIdxStack.pop();
    }

    // --- Bindings ---
    // Clear sub-page stack whenever the top-level page changes so a freshly
    // incubated StackPage starts from the home view (depth 1).
    onCurrentPageIdxChanged: subPageIdxStack.length = 0
}
