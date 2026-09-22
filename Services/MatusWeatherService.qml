pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Services

// Open-Meteo weather service: backed by the Go daemon (matus) over Unix socket.
// Handles current metrics, hourly forecast (next 24h), and 7-day daily forecast.
Item {
    id: root

    // --- Test Mode ---
    enum TestMode {
        Off,
        ClearDay,
        ClearNight,
        Clouds,
        Rain,
        Snow,
        Thunderstorm,
        Fog
    }
    property int testMode: MatusWeatherService.TestMode.Off

    readonly property bool testActive: testMode !== MatusWeatherService.TestMode.Off

    // Per-mode fixtures; `night: null` falls through to the live value.
    readonly property var testFixtures: [null,
        {
            temp: "26°C",
            feels: "28°C",
            icon: "clear_day",
            desc: "Clear",
            night: false
        },
        {
            temp: "17°C",
            feels: "16°C",
            icon: "clear_night",
            desc: "Clear",
            night: true
        },
        {
            temp: "20°C",
            feels: "19°C",
            icon: "cloud",
            desc: "Overcast",
            night: null
        },
        {
            temp: "16°C",
            feels: "15°C",
            icon: "rainy",
            desc: "Rainy",
            night: null
        },
        {
            temp: "-2°C",
            feels: "-5°C",
            icon: "cloudy_snowing",
            desc: "Snowing",
            night: null
        },
        {
            temp: "19°C",
            feels: "18°C",
            icon: "thunderstorm",
            desc: "Thunderstorm",
            night: null
        },
        {
            temp: "14°C",
            feels: "13°C",
            icon: "foggy",
            desc: "Foggy",
            night: null
        }
    ]
    readonly property var testFixture: testActive ? testFixtures[testMode] : null

    // --- Public API ---
    property bool loading: true
    property string temperature: testFixture ? testFixture.temp : liveTemperature
    property string location: testActive ? "Tokyo" : liveLocation
    property string condition: testFixture ? testFixture.desc : liveCondition
    property string iconName: testFixture ? testFixture.icon : liveIconName
    property string humidity: testActive ? "62%" : liveHumidity
    property string windSpeed: testActive ? "14 km/h" : liveWindSpeed
    property string feelsLike: testFixture ? testFixture.feels : liveFeelsLike
    property string precipitation: testActive ? "1.2 mm" : livePrecipitation
    property string cloudCover: testActive ? "64%" : liveCloudCover
    property string pressure: testActive ? "1013 hPa" : livePressure
    property string sunrise: ""
    property string sunset: ""

    // Day/night: the clear-sky fixtures force it, the rest fall through live
    property bool isDay: {
        if (testFixture && testFixture.night !== null)
            return !testFixture.night;
        return liveIsDay;
    }
    property string description: testFixture ? testFixture.desc : liveDescription
    property string lastFetchedLocation: ""

    // --- Live Storage ---
    property string liveTemperature: "--"
    property string liveLocation: ""
    property string liveCondition: ""
    property string liveIconName: "cloud"
    property string liveHumidity: ""
    property string liveWindSpeed: ""
    property string liveFeelsLike: ""
    property string livePrecipitation: ""
    property string liveCloudCover: ""
    property string livePressure: ""
    property bool liveIsDay: true
    property string liveDescription: ""

    // hourlyForecast: array of { time, temp, weatherCode, icon, isDay, precipProb }
    property var hourlyForecast: []
    // dailyForecast: array of { date, label, high, low, weatherCode, icon, precipProb }
    property var dailyForecast: []

    // Coarse condition class driving themed artwork
    readonly property string weatherEffect: {
        const icon = (iconName || "").toLowerCase();
        const desc = (description || "").toLowerCase();
        if (icon.includes("thunder") || desc.includes("thunder"))
            return "thunderstorm";
        if (icon.includes("snow") || desc.includes("snow"))
            return "snow";
        if (icon.includes("rain") || desc.includes("rain") || desc.includes("drizzle"))
            return "rain";
        if (icon.includes("fog") || desc.includes("fog"))
            return "fog";
        if (icon.includes("cloud") || desc.includes("overcast"))
            return "clouds";
        return "clear";
    }

    // --- Public Functions ---
    function fetchWeather() {
        root.loading = true;
        var loc = MatusConfig.services.weather.location.trim();
        root.lastFetchedLocation = loc;
        MatusDaemonService.send("fetch_weather", {
            "location": loc,
            "force": true
        });
    }

    Component.onCompleted: {
        if (testActive)
            MatusLogger.warn("Wx", "Test mode active — weather data is fake");
        if (MatusDaemonService.isConnected) {
            var loc = MatusConfig.services.weather.location.trim();
            MatusDaemonService.send("get_weather", {
                "location": loc
            });
            if (root.liveTemperature === "--" || root.liveTemperature === "")
                root.fetchWeather();
        }
    }

    // --- Listeners ---
    Connections {
        function onWeatherReceived(data) {
            if (!data)
                return;

            if (!data.temperature || data.temperature === "" || data.temperature === "--") {
                if (MatusDaemonService.isConnected && !root.testActive)
                    root.fetchWeather();
                return;
            }

            root.liveTemperature = data.temperature || "--";
            root.liveLocation = data.location || "";
            root.liveCondition = data.condition || "";
            root.liveDescription = data.description || "";
            root.liveIconName = data.iconName || "cloud";
            root.liveHumidity = data.humidity || "";
            root.liveWindSpeed = data.windSpeed || "";
            root.liveFeelsLike = data.feelsLike || "";
            root.livePrecipitation = data.precipitation || "";
            root.liveCloudCover = data.cloudCover || "";
            root.livePressure = data.pressure || "";
            root.sunrise = data.sunrise || "";
            root.sunset = data.sunset || "";
            root.liveIsDay = data.isDay ?? true;
            root.hourlyForecast = data.hourlyForecast || [];
            root.dailyForecast = data.dailyForecast || [];
            root.loading = false;
            MatusLogger.log("Wx", "Updated: " + root.liveTemperature + " " + root.liveDescription + " @ " + root.liveLocation);
        }

        function onIsConnectedChanged() {
            if (MatusDaemonService.isConnected) {
                var loc = MatusConfig.services.weather.location.trim();
                MatusDaemonService.send("get_weather", {
                    "location": loc
                });
                if (root.liveTemperature === "--" || root.liveTemperature === "")
                    root.fetchWeather();
            }
        }

        target: MatusDaemonService
    }

    Connections {
        function onLocationChanged() {
            var loc = MatusConfig.services.weather.location.trim();
            if (loc !== root.lastFetchedLocation) {
                MatusLogger.log("Wx", "Location config changed to: " + (loc || "(auto)"));
                root.fetchWeather();
            }
        }

        target: MatusConfig.services.weather
    }
}
