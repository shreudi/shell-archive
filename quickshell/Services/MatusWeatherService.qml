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
    property int lastFetchedAt: 0
    property bool initialStaleRefreshSent: false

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
        var loc = MatusConfig.bar.widgets.weather.location.trim();
        root.lastFetchedLocation = loc;
        MatusDaemonService.send("fetch_weather", {
            "location": loc,
            "force": true
        });
    }

    function syncWeather() {
        var loc = MatusConfig.bar.widgets.weather.location.trim();
        root.lastFetchedLocation = loc;
        if (MatusDaemonService.isConnected) {
            MatusDaemonService.send("get_weather", {
                "location": loc
            });
        }
    }

    Component.onCompleted: {
        if (testActive)
            MatusLogger.warn("Wx", "Test mode active — weather data is fake");
        root.syncWeather();
    }

    // --- Listeners & Timers ---
    Timer {
        id: staleCheckTimer

        interval: 300000
        repeat: true
        running: MatusDaemonService.isConnected
        onTriggered: {
            if (root.lastFetchedAt > 0) {
                var ageSec = Math.floor(Date.now() / 1000) - root.lastFetchedAt;
                if (ageSec >= 1800) {
                    MatusLogger.log("Wx", "Cached data is " + Math.round(ageSec / 60) + "m old, refreshing");
                    root.fetchWeather();
                }
            }
        }
    }

    Connections {
        function onWeatherReceived(data) {
            if (!data)
                return;

            // Fetch failed or no data yet: daemon will retry on poller
            if (!data.temperature || data.temperature === "" || data.temperature === "--") {
                root.loading = false;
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
            root.lastFetchedAt = data.fetchedAt || 0;
            root.loading = false;
            MatusLogger.log("Wx", "Updated: " + root.liveTemperature + " " + root.liveDescription + " @ " + root.liveLocation);

            // If initial data is stale (> 30m), ensure a fresh update is requested
            var ageSec = data.fetchedAt ? Math.floor(Date.now() / 1000) - data.fetchedAt : 0;
            if (ageSec >= 1800 && !root.initialStaleRefreshSent) {
                root.initialStaleRefreshSent = true;
                MatusLogger.log("Wx", "Cached data is " + Math.round(ageSec / 60) + "m old, requesting refresh");
                root.fetchWeather();
            } else if (ageSec < 1800) {
                root.initialStaleRefreshSent = false;
            }
        }

        function onIsConnectedChanged() {
            if (MatusDaemonService.isConnected)
                root.syncWeather();
        }

        target: MatusDaemonService
    }

    Connections {
        function onLocationChanged() {
            var loc = MatusConfig.bar.widgets.weather.location.trim();
            if (loc !== root.lastFetchedLocation) {
                MatusLogger.log("Wx", "Location config changed to: " + (loc || "(auto)"));
                root.fetchWeather();
            }
        }

        target: MatusConfig.bar.widgets.weather
    }

    Connections {
        function onConfigLoadedChanged() {
            if (MatusConfig.configLoaded) {
                var loc = MatusConfig.bar.widgets.weather.location.trim();
                if (loc !== root.lastFetchedLocation) {
                    MatusLogger.log("Wx", "Config loaded with location: " + (loc || "(auto)"));
                    root.fetchWeather();
                }
            }
        }

        target: MatusConfig
    }
}
