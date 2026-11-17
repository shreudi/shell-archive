pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Modules.Hub

// HubState — Navigation state machine, chapter tracking, search query owner, and change history.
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
    property var recentChanges: []

    // Legacy / stack navigation compatibility properties
    property int currentPageIdx: 0
    property list<int> subPageIdxStack
    property bool pageTransitioning: false

    signal subPageOpened(idx: int)
    signal subPageClosed
    signal subPagesReset

    // --- Functions ---
    function openHome(): void {
        viewMode = HubState.ViewMode.Home
        searchQuery = ""
        currentSubPageIdx = -1
    }

    function openChapter(chapterIdx: int, subPageIdx): void {
        const targetSubPageIdx = typeof subPageIdx === "number" ? subPageIdx : -1
        currentChapterIdx = chapterIdx
        currentSubPageIdx = targetSubPageIdx
        viewMode = HubState.ViewMode.Chapter
        searchQuery = ""

        resetSubPages()
        if (chapterIdx >= 0 && chapterIdx < HubChapters.chapters.length) {
            const ch = HubChapters.chapters[chapterIdx]
            if (targetSubPageIdx >= 0 && targetSubPageIdx < ch.subpages.length) {
                const sub = ch.subpages[targetSubPageIdx]
                const targetPage = sub.topPageIdx
                if (currentPageIdx !== targetPage) {
                    currentPageIdx = targetPage
                }
                if (sub.pageCompId > 0) {
                    openSubPage(sub.pageCompId)
                }
            } else {
                // Overview default topPageIdx: 0: Style, 1: Widgets, 2: Bar, 3: Dock, 4: Lockscreen, 5: Services
                const defaultPages = [0, 1, 2, 3, 4, 8]
                const targetPage = defaultPages[chapterIdx] ?? 0
                if (currentPageIdx !== targetPage) {
                    currentPageIdx = targetPage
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
        currentChapterIdx = 5
        currentSubPageIdx = -1
        resetSubPages()
        currentPageIdx = PageRegistry.userPageIdx
    }

    function recordChange(key: string, label: string, previousValue: var): void {
        const changeId = Date.now() + Math.floor(Math.random() * 1000)
        const next = recentChanges.slice()
        next.push({
            id: changeId,
            key: key,
            label: label,
            previousValue: previousValue
        })
        if (next.length > 10)
            next.shift()
        recentChanges = next
    }

    function undoChange(changeId: var): void {
        const next = []
        let found = null
        for (let i = 0; i < recentChanges.length; i++) {
            if (recentChanges[i].id === changeId) {
                found = recentChanges[i]
            } else {
                next.push(recentChanges[i])
            }
        }
        if (found) {
            recentChanges = next
            if (found.key && typeof found.previousValue !== "undefined") {
                const parts = found.key.split(".")
                let curr = MatusConfig
                for (let j = 0; j < parts.length - 1; j++) {
                    if (!curr)
                        break
                    curr = curr[parts[j]]
                }
                if (curr && parts.length > 0) {
                    curr[parts[parts.length - 1]] = found.previousValue
                }
            }
        }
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
        subPagesReset()
    }

    // --- Bindings ---
    onCurrentPageIdxChanged: subPageIdxStack.length = 0
}
