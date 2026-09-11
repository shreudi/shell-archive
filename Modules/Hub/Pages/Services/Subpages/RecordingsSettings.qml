import QtQuick
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Modules.Hub.Components

HubPageBase {
    id: root

    // --- Local State ---
    // Fps values offered by the split button; config stores 0 for "match display".
    readonly property var fpsOptions: [30, 60, 90, 120]
    // Maps gpu-screen-recorder quality levels to segmented-button indices.
    readonly property var qualityLevels: ["medium", "high", "very_high", "ultra"]

    title: "Recording Settings"
    isSubPage: true

    MatusConnectedRow {
        first: true
        last: false
        interactive: false
        active: true
        iconName: "animation"
        title: "Framerate"
        subtitle: "Frames per second of new recordings"

        rightChildren: [
            MatusSplitButton {
                mode: MatusSplitButton.Mode.TextOnly
                customWidth: Math.round(170 * Theming.paddingMultiplier)
                model: ["30 fps", "60 fps", "90 fps", "120 fps", "Match Display"]
                currentIndex: {
                    const fps = MatusConfig.services.recording.fps;
                    return fps > 0 ? root.fpsOptions.indexOf(fps) : root.fpsOptions.length;
                }
                onSelected: function (index) {
                    MatusConfig.services.recording.fps = index < root.fpsOptions.length ? root.fpsOptions[index] : 0;
                    MatusLogger.log("Set", "Recording fps: " + (MatusConfig.services.recording.fps > 0 ? MatusConfig.services.recording.fps : "match display"));
                }
            }
        ]
    }

    MatusConnectedRow {
        first: false
        last: false
        interactive: false
        active: true
        iconName: "high_quality"
        title: "Quality"
        subtitle: "Constant-quality preset, ignored when a bitrate is set"

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Medium", "High", "Very High", "Ultra"]
                currentIndex: root.qualityLevels.indexOf(MatusConfig.services.recording.quality)
                onSelected: function (index) {
                    MatusConfig.services.recording.quality = root.qualityLevels[index];
                    MatusLogger.log("Set", "Recording quality: " + root.qualityLevels[index]);
                }
            }
        ]
    }

    MatusStepperRow {
        first: false
        last: false
        iconName: "speed"
        title: "Bitrate"
        subtitle: MatusConfig.services.recording.bitrate > 0 ? "Custom constant bitrate (overrides quality)" : "Auto — follows the quality preset"
        value: MatusConfig.services.recording.bitrate
        from: 0
        to: 200
        stepSize: 10
        suffix: " Mbps"
        onValueModified: function (v) {
            MatusConfig.services.recording.bitrate = v;
            MatusLogger.log("Set", "Recording bitrate: " + v + " Mbps");
        }
    }

    MatusConnectedRow {
        first: false
        last: true
        interactive: false
        active: true
        iconName: "tune"
        title: "Encoder preset"
        subtitle: "Performance encodes faster, Quality compresses better"

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Performance", "Quality"]
                currentIndex: MatusConfig.services.recording.tune === "performance" ? 0 : 1
                onSelected: function (index) {
                    MatusConfig.services.recording.tune = index === 0 ? "performance" : "quality";
                    MatusLogger.log("Set", "Recording preset: " + MatusConfig.services.recording.tune);
                }
            }
        ]
    }
}
