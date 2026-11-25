pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Modules.Hub

// HubState — Navigation state machine, chapter tracking, and search query owner.
// Manages Hub view modes (Home, Chapter, Search) and per-chapter subpage stack navigation.
QtObject {
    id: root

    // --- Enums ---
    enum ViewMode {
        Home,
        Chapter,
        Search,
        WallpaperPicker
    }

    // --- Public API ---
    property int viewMode: HubState.ViewMode.Home
    property int previousViewMode: HubState.ViewMode.Home
    property int currentChapterIdx: 0
    property alias currentPageIdx: root.currentChapterIdx
    property int currentSubPageIdx: -1 // -1 is Overview
    property string searchQuery: ""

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

    function openWallpaperPicker(): void {
        const wpMode = HubState.ViewMode.WallpaperPicker ?? 3
        previousViewMode = viewMode === wpMode ? HubState.ViewMode.Home : viewMode
        viewMode = wpMode
        searchQuery = ""
    }

    function closeWallpaperPicker(): void {
        if (previousViewMode === HubState.ViewMode.Chapter) {
            viewMode = HubState.ViewMode.Chapter
        } else {
            openHome()
        }
    }

    function openChapter(chapterIdx: int, subPageIdx): void {
        const targetSubPageIdx = typeof subPageIdx === "number" ? subPageIdx : -1
        if (chapterIdx === 0 && targetSubPageIdx === 0) {
            openWallpaperPicker()
            return
        }
        const isChapterChange = currentChapterIdx !== chapterIdx
        currentChapterIdx = chapterIdx
        currentSubPageIdx = targetSubPageIdx
        viewMode = HubState.ViewMode.Chapter
        searchQuery = ""

        if (chapterIdx >= 0 && chapterIdx < HubChapters.chapters.length) {
            const ch = HubChapters.chapters[chapterIdx]
            if (targetSubPageIdx >= 0 && ch.subpages && targetSubPageIdx < ch.subpages.length) {
                const sub = ch.subpages[targetSubPageIdx]
                const compId = sub.pageCompId ?? 0
                if (isChapterChange) {
                    subPageIdxStack.length = 0
                    if (compId > 0) {
                        subPageIdxStack.push(compId)
                    }
                } else if (compId > 0) {
                    if (subPageIdxStack.length === 1 && subPageIdxStack[0] === compId) {
                        return
                    }
                    subPageIdxStack.length = 0
                    subPageIdxStack.push(compId)
                    subPageOpened(compId)
                } else {
                    subPageIdxStack.length = 0
                    subPagesReset()
                }
            } else {
                // Overview: clear subpage stack to show pages[0]
                if (subPageIdxStack.length > 0) {
                    subPageIdxStack.length = 0
                    subPagesReset()
                }
            }
        }
    }

    function openSearch(query): void {
        searchQuery = typeof query === "string" ? query : ""
        viewMode = HubState.ViewMode.Search
    }

    function openUserAccount(): void {
        // User account is subpage 1 of Chapter 8 (About & Updates)
        openChapter(8, 1)
    }

    // Stack Navigation API
    function openSubPage(idx: int): void {
        if (currentChapterIdx === 0 && idx === 1) {
            openWallpaperPicker()
            return
        }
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
