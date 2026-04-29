import QtQuick
import Quickshell
import qs.Common
import qs.Modules.Bar

Item {
    id: root

    Variants {
        model: Quickshell.screens

        delegate: MatusBarWindow {
            modelData: item
            barPosition: Theme.barPosition
        }
    }
}
