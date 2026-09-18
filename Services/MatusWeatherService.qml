pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import qs.Core

// Open-Meteo weather service: configured city names are
// geocoded via the Open-Meteo geocoding API, raw "lat,lon" passes through,
// and an empty location auto-detects via ip-api.com. Fetches current +
// hourly (next 24 h) + daily (7 days) blocks for the full weather dashboard.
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
    // Index 0 (Off) is null — no fixtures.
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
    property bool initialFetchPending: true

    // --- Live Storage ---
    // Parser targets; the public properties above serve fixtures over them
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
    // for the next ~24 hours; icon accounts for day/night via hourly is_day
    property var hourlyForecast: []
    // dailyForecast: array of { date, label, high, low, weatherCode, icon }
    // for the next 7 days
    property var dailyForecast: []
    // Coarse condition class driving themed artwork: "clear", "clouds",
    // "rain", "snow", "thunderstorm", or "fog" (icon/description keywords)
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
        if (icon.includes("cloud") || desc.includes("cloud") || desc.includes("overcast"))
            return "clouds";
        return "clear";
    }

    // --- Functions ---
    // WMO weather code → Material Symbol (caelestia Icons.weatherIcons)
    function getIcon(code) {
        const icons = {
            "0": "clear_day",
            "1": "clear_day",
            "2": "partly_cloudy_day",
            "3": "cloud",
            "45": "foggy",
            "48": "foggy",
            "51": "rainy",
            "53": "rainy",
            "55": "rainy",
            "56": "rainy",
            "57": "rainy",
            "61": "rainy",
            "63": "rainy",
            "65": "rainy",
            "66": "rainy",
            "67": "rainy",
            "71": "cloudy_snowing",
            "73": "cloudy_snowing",
            "75": "snowing_heavy",
            "77": "cloudy_snowing",
            "80": "rainy",
            "81": "rainy",
            "82": "rainy",
            "85": "cloudy_snowing",
            "86": "snowing_heavy",
            "95": "thunderstorm",
            "96": "thunderstorm",
            "99": "thunderstorm"
        };
        return icons[code] ?? "air";
    }

    // WMO weather code → condition text (caelestia getWeatherCondition)
    function getCondition(code) {
        const conditions = {
            "0": "Clear",
            "1": "Clear",
            "2": "Partly cloudy",
            "3": "Overcast",
            "45": "Fog",
            "48": "Fog",
            "51": "Drizzle",
            "53": "Drizzle",
            "55": "Drizzle",
            "56": "Freezing drizzle",
            "57": "Freezing drizzle",
            "61": "Light rain",
            "63": "Rain",
            "65": "Heavy rain",
            "66": "Light rain",
            "67": "Heavy rain",
            "71": "Light snow",
            "73": "Snow",
            "75": "Heavy snow",
            "77": "Snow",
            "80": "Light rain",
            "81": "Rain",
            "82": "Heavy rain",
            "85": "Light snow showers",
            "86": "Heavy snow showers",
            "95": "Thunderstorm",
            "96": "Thunderstorm with hail",
            "99": "Thunderstorm with hail"
        };
        return conditions[code] || "Unknown";
    }

    function fetchWeather() {
        root.loading = true;
        var loc = MatusConfig.services.weather.location.trim();
        root.lastFetchedLocation = loc;
        // Raw "lat,lon" config skips geocoding (caelestia coords shortcut)
        var comma = loc.indexOf(",");
        if (comma > 0 && !isNaN(parseFloat(loc.substring(0, comma)))) {
            root.liveLocation = loc;
            root.fetchForecast(loc);
            return;
        }
        if (loc.length > 0) {
            geocodeProc.command = ["curl", "-s", "--max-time", "15", "-G", "https://geocoding-api.open-meteo.com/v1/search", "--data-urlencode", "name=" + loc, "--data-urlencode", "count=1", "--data-urlencode", "format=json"];
            geocodeProc.running = true;
            return;
        }
        root.startIpDetect();
    }

    // Open-Meteo ISO timestamp → "HH:mm"
    function isoTime(iso) {
        return iso && iso.length >= 16 ? iso.substring(11, 16) : "--";
    }

    function fetchForecast(coords) {
        var parts = coords.split(",");
        weatherProc.command = ["curl", "-s", "--max-time", "15", "https://api.open-meteo.com/v1/forecast" + "?latitude=" + encodeURIComponent(parts[0].trim()) + "&longitude=" + encodeURIComponent(parts[1].trim()) + "&current=temperature_2m,relative_humidity_2m,apparent_temperature,weather_code,wind_speed_10m,is_day,precipitation,cloud_cover,surface_pressure" + "&hourly=temperature_2m,weather_code,precipitation_probability,is_day&forecast_hours=24" + "&daily=weather_code,temperature_2m_max,temperature_2m_min,sunrise,sunset,precipitation_probability_max&forecast_days=7&timezone=auto"];
        weatherProc.running = true;
    }

    function startIpDetect() {
        ipProc.command = ["curl", "-s", "--max-time", "15", "http://ip-api.com/json?fields=status,message,city,lat,lon"];
        ipProc.running = true;
    }

    Component.onCompleted: {
        initialFetchTimer.start();
        // Startup warning so a test mode left on is obvious
        if (testActive)
            MatusLogger.warn("Wx", "Test mode active — weather data is fake");
    }

    Connections {
        function onLocationChanged() {
            var loc = MatusConfig.services.weather.location.trim();
            if (root.initialFetchPending) {
                root.initialFetchPending = false;
                initialFetchTimer.stop();
                MatusLogger.log("Wx", "Location config changed to: " + (loc || "(auto)"));
                root.fetchWeather();
                return;
            }
            if (loc !== root.lastFetchedLocation) {
                MatusLogger.log("Wx", "Location config changed to: " + (loc || "(auto)"));
                root.fetchWeather();
            }
        }

        target: MatusConfig.services.weather
    }

    Timer {
        id: initialFetchTimer

        interval: 500
        repeat: false
        onTriggered: {
            root.initialFetchPending = false;
            root.fetchWeather();
        }
    }

    // City name → "lat,lon" via Open-Meteo geocoding
    Process {
        id: geocodeProc

        stdout: StdioCollector {
            onStreamFinished: {
                var result = null;
                try {
                    var json = JSON.parse(this.text.trim());
                    result = json.results && json.results.length > 0 ? json.results[0] : null;
                } catch (e) {
                    MatusLogger.error("Wx", "Geocoding parse failed: " + e);
                }
                if (!result) {
                    // Unknown city name — fall through to IP auto-detect (caelestia behavior)
                    MatusLogger.warn("Wx", "No geocoding result, falling back to IP detect");
                    root.startIpDetect();
                    return;
                }
                root.liveLocation = result.name;
                root.fetchForecast(result.latitude + "," + result.longitude);
            }
        }
    }

    // Empty config location → IP-based auto-detect (caelestia fallback)
    Process {
        id: ipProc

        stdout: StdioCollector {
            onStreamFinished: {
                var r = null;
                try {
                    r = JSON.parse(this.text.trim());
                } catch (e) {
                    MatusLogger.error("Wx", "IP detect parse failed: " + e);
                }
                if (!r || r.status !== "success" || isNaN(parseFloat(r.lat)) || isNaN(parseFloat(r.lon))) {
                    MatusLogger.warn("Wx", "IP auto-detect failed");
                    root.loading = false;
                    return;
                }
                // Config changed while the request was in flight — drop the stale response
                if (MatusConfig.services.weather.location.trim() !== "")
                    return;
                root.liveLocation = r.city || "";
                root.fetchForecast(r.lat + "," + r.lon);
            }
        }
    }

    Process {
        id: weatherProc

        stdout: StdioCollector {
            onStreamFinished: {
                var json = null;
                var current = null;
                try {
                    json = JSON.parse(this.text.trim());
                    current = json.current;
                } catch (e) {
                    MatusLogger.error("Wx", "Weather parse failed: " + e);
                }
                if (!current) {
                    MatusLogger.warn("Wx", "Weather fetch failed");
                    root.loading = false;
                    return;
                }
                root.liveTemperature = Math.round(current.temperature_2m) + "°C";
                // Day/night glyph variants (end4-style clear_day/clear_night split)
                root.liveIsDay = current.is_day === 1;
                var icon = root.getIcon(current.weather_code);
                if (!root.liveIsDay) {
                    if (icon === "clear_day")
                        icon = "clear_night";
                    else if (icon === "partly_cloudy_day")
                        icon = "partly_cloudy_night";
                }
                root.liveIconName = icon;
                root.liveHumidity = current.relative_humidity_2m + "%";
                root.liveWindSpeed = Math.round(current.wind_speed_10m) + " km/h";
                root.liveFeelsLike = Math.round(current.apparent_temperature) + "°C";
                root.livePrecipitation = (current.precipitation ?? 0).toFixed(1) + " mm";
                root.liveCloudCover = Math.round(current.cloud_cover ?? 0) + "%";
                root.livePressure = Math.round(current.surface_pressure ?? 0) + " hPa";
                root.sunrise = root.isoTime(json.daily && json.daily.sunrise ? json.daily.sunrise[0] : "");
                root.sunset = root.isoTime(json.daily && json.daily.sunset ? json.daily.sunset[0] : "");
                root.liveDescription = root.getCondition(current.weather_code);
                root.liveCondition = root.liveDescription;
                // Parse hourly forecast (next 24 h)
                var hourly = [];
                if (json.hourly && Array.isArray(json.hourly.time)) {
                    var nowIso = json.current && json.current.time ? json.current.time.substring(0, 13) : "";
                    var startIdx = 0;
                    for (var hi = 0; hi < json.hourly.time.length; hi++) {
                        if (json.hourly.time[hi].substring(0, 13) >= nowIso) {
                            startIdx = hi;
                            break;
                        }
                    }
                    var limit = Math.min(startIdx + 24, json.hourly.time.length);
                    for (var hi2 = startIdx; hi2 < limit; hi2++) {
                        var hCode = json.hourly.weather_code ? (json.hourly.weather_code[hi2] ?? 0) : 0;
                        var hIsDay = json.hourly.is_day ? json.hourly.is_day[hi2] === 1 : true;
                        var hIcon = root.getIcon(hCode);
                        // Day/night icon variants per hour
                        if (!hIsDay) {
                            if (hIcon === "clear_day")
                                hIcon = "clear_night";
                            else if (hIcon === "partly_cloudy_day")
                                hIcon = "partly_cloudy_night";
                        }
                        var hTemp = json.hourly.temperature_2m ? (json.hourly.temperature_2m[hi2] ?? 0) : 0;
                        hourly.push({
                            time: root.isoTime(json.hourly.time[hi2]),
                            temp: Math.round(hTemp) + "°",
                            weatherCode: hCode,
                            icon: hIcon,
                            isDay: hIsDay,
                            precipProb: (json.hourly.precipitation_probability ? (json.hourly.precipitation_probability[hi2] ?? 0) : 0) + "%"
                        });
                    }
                }
                root.hourlyForecast = hourly;
                // Parse 7-day daily forecast
                var daily = [];
                if (json.daily && Array.isArray(json.daily.time)) {
                    for (var di = 0; di < json.daily.time.length; di++) {
                        var dCode = json.daily.weather_code ? (json.daily.weather_code[di] ?? 0) : 0;
                        var dMax = json.daily.temperature_2m_max ? (json.daily.temperature_2m_max[di] ?? 0) : 0;
                        var dMin = json.daily.temperature_2m_min ? (json.daily.temperature_2m_min[di] ?? 0) : 0;
                        var d = new Date(json.daily.time[di] + "T12:00:00");
                        daily.push({
                            date: json.daily.time[di],
                            label: di === 0 ? "Today" : Qt.formatDate(d, "ddd"),
                            high: Math.round(dMax) + "°",
                            low: Math.round(dMin) + "°",
                            weatherCode: dCode,
                            icon: root.getIcon(dCode),
                            precipProb: (json.daily.precipitation_probability_max ? (json.daily.precipitation_probability_max[di] ?? 0) : 0) + "%"
                        });
                    }
                }
                root.dailyForecast = daily;
                MatusLogger.log("Wx", "Updated: " + root.liveTemperature + " " + root.liveDescription + " @ " + root.liveLocation);
                root.loading = false;
            }
        }
    }

    Timer {
        interval: 600000
        running: true
        repeat: true
        onTriggered: root.fetchWeather()
    }
}
