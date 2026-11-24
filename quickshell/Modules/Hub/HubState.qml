pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Modules.Hub

// HubState — Navigation state machine, chapter tracking, and search query owner.
// Replaces the legacy 12-tab single index with a 3-mode state machine (Home, Chapter, Search)
// while preserving subPageIdxStack replay for deep links and legacy subpage compatibility.
QtObject {
    id: root

    // --- Enums ---
    enum ViewMode {
        Home,
        Chapter,
        Search
    }

    // --- Public API ---
    property int viewMode: HubState.ViewMode.Home
    property int currentChapterIdx: 0
    property int currentSubPageIdx: -1 // -1 is Overview
    property string searchQuery: ""

    // Legacy / stack navigation compatibility properties
    property int currentPageIdx: 0
    property list<int> subPageIdxStack
    property bool pageTransitioning: false

    signal subPageOpened(idx: int)
    signal subPageClosed
    signal subPagesReset
    signal homeRequested

    // --- Functions ---
    function openHome(): void {
        viewMode = HubState.ViewMode.Home
        searchQuery = ""
        currentSubPageIdx = -1
        resetSubPages()
        homeRequested()
    }

    function openChapter(chapterIdx: int, subPageIdx): void {
        const targetSubPageIdx = typeof subPageIdx === "number" ? subPageIdx : -1
        currentChapterIdx = chapterIdx
        currentSubPageIdx = targetSubPageIdx
        viewMode = HubState.ViewMode.Chapter
        searchQuery = ""

        if (chapterIdx >= 0 && chapterIdx < HubChapters.chapters.length) {
            const ch = HubChapters.chapters[chapterIdx]
            if (targetSubPageIdx >= 0 && targetSubPageIdx < ch.subpages.length) {
                const sub = ch.subpages[targetSubPageIdx]
                const targetPage = sub.topPageIdx
                if (currentPageIdx !== targetPage) {
                    subPageIdxStack.length = 0
                    if (sub.pageCompId > 0) {
                        subPageIdxStack.push(sub.pageCompId)
                    }
                    currentPageIdx = targetPage
                } else if (sub.pageCompId > 0) {
                    if (subPageIdxStack.length === 1 && subPageIdxStack[0] === sub.pageCompId) {
                        return
                    }
                    subPageIdxStack.length = 0
                    subPageIdxStack.push(sub.pageCompId)
                    subPageOpened(sub.pageCompId)
                }
            } else {
                // Overview default topPageIdx: 0: Style, 1: Widgets, 2: Bar, 3: Dock, 4: Lockscreen, 5: Services, 6: System & Devices, 7: Plugins, 8: About & Updates
                const defaultPages = [0, 1, 2, 3, 4, 8, 12, 9, 10]
                const targetPage = defaultPages[chapterIdx] ?? 0
                if (currentPageIdx !== targetPage) {
                    subPageIdxStack.length = 0
                    currentPageIdx = targetPage
                } else {
                    if (subPageIdxStack.length > 0) {
                        subPageIdxStack.length = 0
                        subPagesReset()
                    }
                }
            }
        }
    }

    function openSearch(query): void {
        searchQuery = typeof query === "string" ? query : ""
        viewMode = HubState.ViewMode.Search
    }

    function openUserAccount(): void {
        viewMode = HubState.ViewMode.Chapter
        currentChapterIdx = 8
        currentSubPageIdx = -1
        resetSubPages()
        currentPageIdx = PageRegistry.userPageIdx
    }

    // Legacy Stack Navigation API
    function openSubPage(idx: int): void {
        subPageIdxStack.push(idx)
        if (viewMode === HubState.ViewMode.Chapter) {
            const ch = HubChapters.chapters[currentChapterIdx]
            if (ch && ch.subpages) {
                for (let i = 0; i < ch.subpages.length; i++) {
                    if (ch.subpages[i].pageCompId === idx) {
                        currentSubPageIdx = i
                        break
                    }
                }
            }
        }
        subPageOpened(idx)
    }

    function queueSubPage(idx: int): void {
        subPageIdxStack.push(idx)
    }

    function closeSubPage(): void {
        subPageClosed()
        subPageIdxStack.pop()
        if (viewMode === HubState.ViewMode.Chapter) {
            if (subPageIdxStack.length === 0) {
                currentSubPageIdx = -1
            } else {
                const topIdx = subPageIdxStack[subPageIdxStack.length - 1]
                const ch = HubChapters.chapters[currentChapterIdx]
                if (ch && ch.subpages) {
                    for (let i = 0; i < ch.subpages.length; i++) {
                        if (ch.subpages[i].pageCompId === topIdx) {
                            currentSubPageIdx = i
                            break
                        }
                    }
                }
            }
        }
    }

    function resetSubPages(): void {
        subPageIdxStack.length = 0
        currentSubPageIdx = -1
        subPagesReset()
    }
}
