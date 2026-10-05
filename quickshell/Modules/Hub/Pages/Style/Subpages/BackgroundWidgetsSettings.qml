pragma ComponentBehavior: Bound

import qs.Modules.Hub.Components

// "Background widget" settings sub-page — wrapper hosting the per-widget
// section files inline (they are headers + rows, not sub-pages). Shared
// models/functions live here and are injected into the sections that use them.
HubPageBase {
    id: root

    // --- Shared section inputs ---
    // Alignment options + model lookup used by the digital clock and
    // At a Glance sections
    readonly property var stackedAlignModel: [
        {
            "text": "Left",
            "value": "left"
        },
        {
            "text": "Center",
            "value": "center"
        },
        {
            "text": "Right",
            "value": "right"
        }
    ]

    function keyIndex(model, key) {
        for (let i = 0; i < model.length; i++) {
            if (model[i].value === key)
                return i;
        }
        return 0;
    }

    // --- Bindings ---

    title: "Background Widget Settings"
    isSubPage: true

    // --- Sections ---
    AnalogClockSettings {}

    DigitalClockSettings {
        alignModel: root.stackedAlignModel
        keyIndex: root.keyIndex
    }

    AtAGlanceSettings {
        alignModel: root.stackedAlignModel
        keyIndex: root.keyIndex
    }

    BackgroundWeatherSettings {}

    CustomTextSettings {
        alignModel: root.stackedAlignModel
        keyIndex: root.keyIndex
    }

    CalendarSettings {}

    TodoSettings {}

    NotesSettings {}

    TimersSettings {}

    ResourcesSettings {}

    UserCardSettings {}

    MediaSettings {}

    ImagesSettings {}

    VisualiserSettings {}
}
