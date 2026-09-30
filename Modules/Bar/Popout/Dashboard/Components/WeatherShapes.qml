pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import qs.Services
import qs.Components.Shapes

// Single source of truth mapping the live weather condition (and day/night)
// to the M3 Expressive shape preset. Shared by the Home weather card and the
// Weather hero badge so both always resolve the identical shape.
QtObject {
    function heroPreset(): int {
        switch (MatusWeatherService.weatherEffect) {
        case "clear":
            return MatusWeatherService.isDay ? MaterialShape.Shape.Sunny : MaterialShape.Shape.Cookie9Sided;
        case "clouds":
            return MaterialShape.Shape.Puffy;
        case "rain":
            return MaterialShape.Shape.Pentagon;
        case "snow":
            return MaterialShape.Shape.Cookie6Sided;
        case "thunderstorm":
            return MaterialShape.Shape.Boom;
        case "fog":
            return MaterialShape.Shape.Puffy;
        default:
            return MaterialShape.Shape.Cookie9Sided;
        }
    }
}
