pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.Core

// Instantiates the edit-mode chrome surface only while the mode is active or
// animating out; unmapped otherwise.
LazyLoader {
    active: MatusEditMode.presented

    EditModeChromeWindow {}
}
