pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import qs.Core

Item {
    id: root

    property bool loading: true
    property string temperature: "--"
    property string location: ""
    property string condition: ""
    property string iconName: "cloud"
    property string humidity: ""
    property string windSpeed: ""
    property string feelsLike: ""
    property string description: ""
    property string lastFetchedLocation: ""
    property bool initialFetchPending: true

    function fetchWeather() {
        root.loading = true;
        var loc = MatusConfig.services.weather.location.trim();
        var url = loc.length > 0 ? "https://wttr.in/" + encodeURIComponent(loc) + "?format=j1" : "https://wttr.in/?format=j1";
        root.lastFetchedLocation = loc;
        weatherProc.command = ["sh", "-c", "curl -s '" + url + "' | python3 -c \"import sys,json; d=json.load(sys.stdin); c=d['current_condition'][0]; a=d['nearest_area'][0]; print(a['areaName'][0]['value']+'|'+c['temp_C']+'|'+c['weatherCode']+'|'+c['humidity']+'|'+c['windspeedKmph']+'|'+c['FeelsLikeC']+'|'+c['weatherDesc'][0]['value'])\""];
        weatherProc.running = true;
    }

    function getIcon(code) {
        var c = parseInt(code);
        if (c === 113)
            return "wb_sunny";
        if (c === 116)
            return "wb_cloudy";
        if (c === 119 || c === 122)
            return "cloud";
        if (c === 143 || c === 248 || c === 260)
            return "foggy";
        if (c === 176 || c === 263 || c === 266 || c === 293 || c === 296)
            return "water_drop";
        if (c === 200 || c === 386 || c === 389)
            return "flash_on";
        if (c === 227 || c === 230 || c === 320 || c === 323 || c === 326 || c === 329 || c === 332 || c === 335 || c === 338 || c === 350 || c === 362 || c === 365 || c === 368 || c === 371 || c === 374 || c === 377)
            return "ac_unit";
        if (c === 299 || c === 302 || c === 305 || c === 308 || c === 311 || c === 314 || c === 317 || c === 353 || c === 356 || c === 359)
            return "umbrella";
        return "cloud";
    }

    Component.onCompleted: initialFetchTimer.start()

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

    Process {
        id: weatherProc

        stdout: StdioCollector {
            onStreamFinished: {
                var raw = this.text.trim();
                if (raw.length === 0) {
                    root.loading = false;
                    return;
                }
                var parts = raw.split('|');
                if (parts.length >= 7) {
                    root.location = parts[0];
                    root.temperature = parts[1] + "°C";
                    root.iconName = root.getIcon(parts[2]);
                    root.humidity = parts[3] + "%";
                    root.windSpeed = parts[4] + " km/h";
                    root.feelsLike = parts[5] + "°C";
                    root.description = parts[6];
                    root.condition = parts[6];
                    MatusLogger.log("Wx", "Updated: " + root.temperature + " " + root.description + " @ " + root.location);
                }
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
