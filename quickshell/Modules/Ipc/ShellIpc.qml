pragma ComponentBehavior: Bound

import QtQuick

// Root container for all Quickshell IPC handlers.
// Instantiated once in shell.qml to register all targets into Quickshell's IPC registry.
Item {
    id: root

    CavaIpc {}
    DndIpc {}
    GamemodeIpc {}
    KeepAwakeIpc {}
    LockIpc {}
    NightlightIpc {}
    OverviewIpc {}
    RecordIpc {}
    ScreenshotIpc {}
    ThemeIpc {}
    WallpaperIpc {}
}
