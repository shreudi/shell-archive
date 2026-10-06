import QtQuick
import qs.Core
import qs.Modules.Bar.Components

// Bar icon widget that opens the dashboard on the notes + checklist view.
MatusBarIconWidget {
    id: root

    widgetId: "notes"
    iconName: "edit_note"
    onClicked: MatusOverlays.toggleDashboard("notes", root)
}
