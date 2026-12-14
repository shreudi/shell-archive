pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Shapes
import qs.Modules.Background.BackgroundWidgets.Calendar as CalendarWidgets
import qs.Modules.Background.BackgroundWidgets.Clock as ClockWidgets
import qs.Modules.Background.BackgroundWidgets.CustomPersonal as CustomPersonalWidgets
import qs.Modules.Background.BackgroundWidgets.Media as MediaWidgets
import qs.Modules.Background.BackgroundWidgets.Productivity as ProductivityWidgets
import qs.Modules.Background.BackgroundWidgets.System as SystemWidgets
import qs.Modules.Background.BackgroundWidgets.Weather as WeatherWidgets

// Live-preview factory for the shared catalog; shortcut: previews force only exposed props.
Item {
    id: root

    readonly property Component cCookieClock: Component {
        ClockWidgets.CookieClock {
            style: "material"
            widgetScale: 1.0
        }
    }
    readonly property Component cPixelClock: Component {
        ClockWidgets.PixelClock {
            widgetScale: 1.0
        }
    }
    readonly property Component cStackedClock: Component {
        ClockWidgets.StackedClock {
            widgetScale: 1.0
        }
    }
    readonly property Component cSmoothClock: Component {
        ClockWidgets.SmoothClock {}
    }
    readonly property Component cWeatherPill: Component {
        WeatherWidgets.WeatherPill {
            widgetScale: 1.0
        }
    }
    readonly property Component cWeatherCard: Component {
        WeatherWidgets.WeatherCard {
            style: "material"
            widgetScale: 1.0
        }
    }
    readonly property Component cCalendar: Component {
        CalendarWidgets.CalendarWidget {
            style: "material"
            widgetScale: 1.0
        }
    }
    readonly property Component cMedia: Component {
        MediaWidgets.MediaWidget {
            style: "material"
            backgroundMode: "art"
            preview: true
            widgetScale: 1.0
        }
    }
    readonly property Component cVisualiser: Component {
        MediaWidgets.BackgroundVisualiser {
            preview: true
        }
    }
    readonly property Component cLyrics: Component {
        MediaWidgets.LyricsWidget {
            preview: true
            fontSize: 20
            size: "medium"
            showBackground: true
            backgroundType: "default"
            alignment: "center"
        }
    }
    readonly property Component cTodo: Component {
        ProductivityWidgets.TodoWidget {
            style: "material"
            widgetScale: 1.0
        }
    }
    readonly property Component cNotes: Component {
        ProductivityWidgets.NotesWidget {
            style: "material"
            widgetScale: 1.0
        }
    }
    readonly property Component cTimers: Component {
        ProductivityWidgets.TimersWidget {
            style: "material"
            vertical: false
            widgetScale: 1.0
        }
    }
    readonly property Component cResources: Component {
        SystemWidgets.ResourcesWidget {
            style: "material"
            vertical: false
            cardType: "cpu"
            widgetScale: 1.0
        }
    }
    readonly property Component cAtAGlance: Component {
        CustomPersonalWidgets.AtAGlance {}
    }
    readonly property Component cCustomText: Component {
        CustomPersonalWidgets.CustomTextWidget {
            widgetScale: 1.0
        }
    }
    readonly property Component cUserCard: Component {
        CustomPersonalWidgets.UserCardWidget {
            style: "material"
            preview: true
            widgetScale: 1.0
        }
    }
    readonly property Component cSticker: Component {
        CustomPersonalWidgets.StickerWidget {
            widgetSize: 200
            outlineWidth: 8
            glowColor: "white"
            editMode: false
            widgetScale: 1.0
        }
    }
    // Shape placeholders: primary-container silhouette with a watermark
    // slot where the pinned image would go
    readonly property Component cShape: Component {
        Item {
            id: shapePlaceholder

            property string shapeString: ""

            implicitWidth: 200
            implicitHeight: 200

            MaterialShape {
                anchors.fill: parent
                shapeString: shapePlaceholder.shapeString
                color: Theming.primaryContainer
            }

            MaterialWatermark {
                anchors.centerIn: parent
                color: Theming.withAlpha(Theming.primaryContainerOn, 0.35)
            }
        }
    }
    readonly property Component cRoundedShape: Component {
        Rectangle {
            implicitWidth: 200
            implicitHeight: 200
            radius: 24
            color: Theming.primaryContainer

            MaterialWatermark {
                anchors.centerIn: parent
                color: Theming.withAlpha(Theming.primaryContainerOn, 0.35)
            }
        }
    }
    // Home representative for Images: placeholder in a cookie shape
    readonly property Component cAvatarShape: Component {
        ClippingMaterialShape {
            implicitWidth: 200
            implicitHeight: 200
            shape: "Cookie12Sided"
            color: Theming.primaryContainer

            MaterialWatermark {
                anchors.centerIn: parent
                color: Theming.withAlpha(Theming.primaryContainerOn, 0.35)
            }
        }
    }

    function categoryIcon(category) {
        var icons = {
            "Clocks": "schedule",
            "Weather": "partly_cloudy_day",
            "Calendar": "calendar_month",
            "Media": "music_note",
            "Productivity": "checklist",
            "System": "memory",
            "Personal": "palette",
            "Images": "image"
        }
        return icons[category] || ""
    }

    // Home-card representative registry id per category (Images uses a shape silhouette)
    function representative(category) {
        var reps = {
            "Clocks": "clock.cookie",
            "Weather": "weather.card.1x1",
            "Calendar": "calendar.1x1",
            "Media": "media.2x2",
            "Productivity": "todo.1x1",
            "System": "resources",
            "Personal": "usercard.2x2"
        }
        return reps[category] || ""
    }

    function sizeLabel(entry) {
        if (!entry || !entry.id)
            return ""
        var parts = entry.id.split(".")
        var last = parts[parts.length - 1]
        return /^\d+x\d+$/.test(last) ? last.replace("x", "×") : ""
    }

    function _sizeMode(entry) {
        var parts = entry.id.split(".")
        var last = parts[parts.length - 1]
        return /^\d+x\d+$/.test(last) ? last : "1x1"
    }

    function buildShapePreview(shape, parent) {
        if (shape === "Rounded")
            return root.cRoundedShape.createObject(parent)
        return root.cShape.createObject(parent, {
            "shapeString": shape
        })
    }

    // Builds a bare preview widget for a registry entry; null = caller shows an icon fallback
    function buildPreview(entry, parent) {
        if (!entry)
            return null
        var id = entry.id
        if (id === "clock.cookie")
            return root.cCookieClock.createObject(parent)
        if (id === "clock.pixel")
            return root.cPixelClock.createObject(parent)
        if (id === "clock.stacked")
            return root.cStackedClock.createObject(parent)
        if (id === "clock.smooth")
            return root.cSmoothClock.createObject(parent)
        if (id === "weather.pill")
            return root.cWeatherPill.createObject(parent)
        if (id.indexOf("weather.card.") === 0)
            return root.cWeatherCard.createObject(parent, {
                "sizeMode": root._sizeMode(entry)
            })
        if (id.indexOf("calendar.") === 0)
            return root.cCalendar.createObject(parent, {
                "sizeMode": root._sizeMode(entry)
            })
        if (id.indexOf("media.") === 0)
            return root.cMedia.createObject(parent, {
                "sizeMode": root._sizeMode(entry)
            })
        if (id === "lyrics")
            return root.cLyrics.createObject(parent)
        if (id.indexOf("todo.") === 0)
            return root.cTodo.createObject(parent, {
                "sizeMode": root._sizeMode(entry)
            })
        if (id.indexOf("notes.") === 0)
            return root.cNotes.createObject(parent, {
                "sizeMode": root._sizeMode(entry)
            })
        if (id === "timers")
            return root.cTimers.createObject(parent)
        if (id === "resources")
            return root.cResources.createObject(parent)
        if (id === "atAGlance")
            return root.cAtAGlance.createObject(parent)
        if (id === "customText")
            return root.cCustomText.createObject(parent)
        if (id.indexOf("usercard.") === 0)
            return root.cUserCard.createObject(parent, {
                "sizeMode": root._sizeMode(entry)
            })
        if (id === "sticker")
            return root.cSticker.createObject(parent)
        if (id === "customImage")
            return root.cAvatarShape.createObject(parent)
        if (id === "visualiser")
            return root.cVisualiser.createObject(parent)
        return null
    }
}
