pragma ComponentBehavior: Bound

import QtQuick
import qs.Core

// Instantiates the edit-mode chrome surface only while the mode is active or
// animating out; unmapped otherwise.
Loader {
    active: MatusEditMode.active || MatusEditMode.progress > 0.001

    sourceComponent: EditModeChromeWindow {}
}
