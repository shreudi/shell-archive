pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import qs.Core

// GPU usage and temperature for the system monitor,
// with multi-GPU enumeration so the Hub can pick which GPU to monitor.
Item {
    id: root

    // --- Public API ---
    property int gpuUsage: 0
    property int gpuTemp: 0

    // "detecting" until the boot probe resolves, then "nvidia", "generic" or "none".
    property string gpuType: "detecting"
    readonly property bool gpuAvailable: gpuType === "nvidia" || gpuType === "generic"

    // Detected GPUs: [{ key, name, slot }] — key is the vendor query handle
    // (nvidia-smi index or DRM card name), slot the PCI address (generic only).
    property var gpuList: []
    readonly property int gpuCount: gpuList.length

    // Selection persists in MatusConfig and is clamped against the list, so a
    // stale index (GPU removed) falls back to the last entry.
    readonly property int selectedIndex: gpuCount > 0 ? Math.min(MatusConfig.bar.widgets.monitors.gpuSelection, gpuCount - 1) : 0
    readonly property var selectedGpu: gpuCount > 0 ? gpuList[selectedIndex] : null
    readonly property string gpuName: selectedGpu ? selectedGpu.name : ""

    // Rolling histories (0-100 samples) for future graph consumers.
    readonly property int historySize: 60
    property var gpuUsageHistory: []
    property var gpuTempHistory: []

    // --- Query Commands ---
    // Periodic samplers follow the resolved vendor and the selected GPU's key.
    readonly property var nvidiaQuery: ["sh", "-c", "nvidia-smi --id=" + (selectedGpu ? selectedGpu.key : "0") + " --query-gpu=utilization.gpu,temperature.gpu --format=csv,noheader,nounits 2>/dev/null"]

    // Generic path: the selected card's busy percent, then a --- marker, then
    // the full sensors dump for the GPU temperature label scan.
    readonly property var genericQuery: ["sh", "-c", "cat /sys/class/drm/" + (selectedGpu ? selectedGpu.key : "card0") + "/device/gpu_busy_percent 2>/dev/null; echo '---'; sensors 2>/dev/null"]
    readonly property var lspciQuery: ["sh", "-c", "lspci 2>/dev/null"]

    // --- Local State ---
    readonly property bool isPopoutOpen: MatusOverlays.activeOverlay !== null && MatusOverlays.activeOverlay.toggleWidgetId === "systemMonitor"
    readonly property bool screenIsOff: MatusIdleService.screenIsOff
    property bool staggered: false

    // Generic entries between the enumeration pass and the lspci name pass.
    property var pendingGeneric: []

    // Strip marketing noise from GPU names ("(R)", "(TM)", "Graphics").
    function cleanName(raw) {
        return raw.replace(/\(R\)|\(TM\)|Graphics/gi, "").replace(/\s+/g, " ").trim();
    }

    // Ring-buffer push: newest sample last, capped at historySize.
    function pushHistory(array, value) {
        var next = array.slice();
        next.push(value);
        if (next.length > root.historySize)
            next.shift();
        return next;
    }

    // Commit one sample; NaN arguments keep the previous value.
    function commitSample(usage, temp) {
        if (!isNaN(usage)) {
            root.gpuUsage = Math.max(0, Math.min(100, usage));
            root.gpuUsageHistory = root.pushHistory(root.gpuUsageHistory, root.gpuUsage);
        }
        if (!isNaN(temp)) {
            root.gpuTemp = temp;
            root.gpuTempHistory = root.pushHistory(root.gpuTempHistory, root.gpuTemp);
        }
    }

    // "0000:03:00.0" → "03:00.0" (lspci lines carry no PCI domain).
    function slotShort(slot) {
        var parts = slot.split(":");
        return parts.length === 3 ? parts[1] + ":" + parts[2] : slot;
    }

    // "0000:03:00.0" → "0300" — the bus+device suffix libsensors embeds in
    // PCI chip headers (e.g. "amdgpu-pci-0300").
    function slotToChipSuffix(slot) {
        var parts = slot.split(":");
        var bus = parts.length === 3 ? parts[1] : parts[0];
        var dev = (parts.length === 3 ? parts[2] : parts[1]).split(".")[0];
        return (bus + dev).toLowerCase();
    }

    // Average GPU temperature across PCI chips whose header matches the
    // suffix, using label semantics: primary labels are temp<N>
    // (nouveau), "GPU core" (i915) and "edge" (amdgpu); junction/mem are
    // fallbacks. NaN when no reading matched. Empty suffix scans every PCI chip.
    function scanSensorsTemp(out, chipSuffix) {
        var lines = out.split("\n");
        var inPciChip = false;
        var chipMatches = false;
        var primarySum = 0;
        var primaryCount = 0;
        var fallbackSum = 0;
        var fallbackCount = 0;
        for (var i = 0; i < lines.length; i++) {
            var trimmed = lines[i].trim();

            // Chip headers are single tokens (e.g. "amdgpu-pci-0300",
            // "i915-pci-0000:03:00.0"); feature lines always have spaces.
            if (trimmed.length > 0 && trimmed.indexOf(" ") < 0) {
                var lower = trimmed.toLowerCase();
                inPciChip = lower.indexOf("pci") >= 0;
                chipMatches = chipSuffix !== "" && lower.indexOf("-pci-" + chipSuffix) >= 0;
                continue;
            }
            var colon = trimmed.indexOf(":");
            if (colon < 0 || !inPciChip || (chipSuffix !== "" && !chipMatches))
                continue;
            var label = trimmed.substring(0, colon).trim();
            var match = /[+-]?\d+(\.\d+)?/.exec(trimmed.substring(colon + 1));
            if (!match)
                continue;
            var value = parseFloat(match[0]);
            if (/^temp\d/.test(label) || label === "GPU core" || label === "edge") {
                primarySum += value;
                primaryCount++;
            } else if (label === "junction" || label === "mem") {
                fallbackSum += value;
                fallbackCount++;
            }
        }
        if (primaryCount > 0)
            return primarySum / primaryCount;
        if (fallbackCount > 0)
            return fallbackSum / fallbackCount;
        return NaN;
    }

    // GPU temp from a sensors dump scoped to the selected card's PCI slot;
    // falls back to the all-PCI average when the slot has no chip.
    function gpuTempFromSensors(out, chipSuffix) {
        if (chipSuffix !== "") {
            var scoped = scanSensorsTemp(out, chipSuffix);
            if (!isNaN(scoped))
                return Math.round(scoped);
        }
        var all = scanSensorsTemp(out, "");
        return isNaN(all) ? 0 : Math.round(all);
    }

    // Name for one PCI slot from an lspci dump: prefer the last [bracket]
    // marketing name, else the text after the class separator.
    function lspciNameForSlot(out, slot) {
        var short = slotShort(slot);
        var lines = out.split("\n");
        for (var i = 0; i < lines.length; i++) {
            if (lines[i].indexOf(short) !== 0)
                continue;
            var bracket = /\[([^\]]+)\][^\[]*$/.exec(lines[i]);
            if (bracket)
                return cleanName(bracket[1]);
            var colon = /:\s+(.+)$/.exec(lines[i]);
            return colon ? cleanName(colon[1]) : "";
        }
        return "";
    }

    // Kick off the poll cycle: one immediate sample after the half-interval
    // stagger, then the repeating 5s timer.
    function beginPolling() {
        root.staggered = false;
        staggerTimer.restart();
    }

    // Re-entrancy guard: skip the tick when the previous query is still in flight
    function poll() {
        if (gpuProc.running)
            return;
        gpuProc.running = true;
    }

    // --- Bindings ---
    onIsPopoutOpenChanged: {
        if (isPopoutOpen)
            root.poll();
    }
    onScreenIsOffChanged: {
        if (!screenIsOff && gpuAvailable)
            beginPolling();
    }

    Component.onCompleted: nvidiaProbe.running = true

    // NVIDIA probe: one line per GPU ("0, NVIDIA GeForce RTX 3070"); a
    // non-empty answer also confirms the vendor.
    Process {
        id: nvidiaProbe

        command: ["sh", "-c", "nvidia-smi --query-gpu=index,name --format=csv,noheader 2>/dev/null"]

        stdout: StdioCollector {
            onStreamFinished: {
                var entries = [];
                var lines = this.text.split("\n");
                for (var i = 0; i < lines.length; i++) {
                    var line = lines[i].trim();
                    var comma = line.indexOf(",");
                    if (comma < 0)
                        continue;
                    var key = line.substring(0, comma).trim();
                    var name = root.cleanName(line.substring(comma + 1));
                    if (key.length > 0 && name.length > 0)
                        entries.push({
                            key: key,
                            name: name,
                            slot: ""
                        });
                }
                if (entries.length > 0) {
                    root.gpuList = entries;
                    root.gpuType = "nvidia";
                    root.beginPolling();
                    MatusLogger.log("Gpu", "NVIDIA GPU(s) detected: " + entries.length + " — monitoring " + root.gpuName);
                } else {
                    genericProbe.running = true;
                }
            }
        }
    }

    // Generic enumeration: one "cardN pciSlot" line per DRM card exposing
    // gpu_busy_percent (the shell avoids quoted variables — sysfs paths have
    // no spaces, and the [ -e ] guard drops the unexpanded glob).
    Process {
        id: genericProbe

        command: ["sh", "-c", "for b in /sys/class/drm/card*/device/gpu_busy_percent; do [ -e $b ] || continue; d=$(dirname $b); echo $(basename $d) $(basename $(readlink -f $d)); done"]

        stdout: StdioCollector {
            onStreamFinished: {
                var entries = [];
                var lines = this.text.split("\n");
                for (var i = 0; i < lines.length; i++) {
                    var fields = lines[i].trim().split(/\s+/);
                    if (fields.length >= 2 && fields[0].indexOf("card") === 0)
                        entries.push({
                            key: fields[0],
                            name: fields[0],
                            slot: fields[1]
                        });
                }
                if (entries.length > 0) {
                    root.pendingGeneric = entries;
                    nameProc.running = true;
                } else {
                    root.gpuType = "none";
                    MatusLogger.warn("Gpu", "No supported GPU backend found (tried nvidia-smi and sysfs)");
                }
            }
        }
    }

    // Name pass for the generic path: resolves each card's PCI slot to an
    // lspci bracket name, falling back to the raw card key.
    Process {
        id: nameProc

        command: root.lspciQuery

        stdout: StdioCollector {
            onStreamFinished: {
                var entries = root.pendingGeneric;
                for (var i = 0; i < entries.length; i++) {
                    var name = root.lspciNameForSlot(this.text, entries[i].slot);
                    if (name.length > 0)
                        entries[i].name = name;
                }
                root.gpuList = entries;
                root.gpuType = "generic";
                root.beginPolling();
                MatusLogger.log("Gpu", "Generic GPU(s) detected: " + entries.length + " — monitoring " + root.gpuName);
            }
        }
    }

    // The periodic sampler — command follows the resolved vendor + selection.
    Process {
        id: gpuProc

        command: root.gpuType === "generic" ? root.genericQuery : root.nvidiaQuery

        stdout: StdioCollector {
            onStreamFinished: {
                var raw = this.text.trim();
                if (root.gpuType === "nvidia") {
                    var parts = raw.split(",");
                    if (parts.length >= 2)
                        root.commitSample(parseInt(parts[0]), parseInt(parts[1]));
                } else if (root.gpuType === "generic") {
                    var sections = raw.split("---");
                    var suffix = root.selectedGpu && root.selectedGpu.slot !== "" ? root.slotToChipSuffix(root.selectedGpu.slot) : "";
                    var temp = root.gpuTempFromSensors(sections.length > 1 ? sections[1] : "", suffix);
                    root.commitSample(parseInt(sections[0]), temp > 0 ? temp : NaN);
                }
            }
        }
    }

    // Half-interval delay keeps this 5s spawn cycle off MatusResourceService's
    // slow-path phase (performance.md §3 timer convergence).
    // Gated via reactive root.staggered property to preserve screenIsOff/gpuAvailable binding.
    Timer {
        id: staggerTimer

        interval: 2500
        onTriggered: {
            root.staggered = true;
            root.poll();
        }
    }

    Timer {
        id: pollTimer

        interval: root.isPopoutOpen ? 3000 : 10000
        repeat: true
        running: !root.screenIsOff && root.gpuAvailable && root.staggered
        onTriggered: root.poll()
    }

    // A GPU switch flushes the other card's samples so histories and rings
    // only ever describe the monitored GPU.
    Connections {
        function onGpuSelectionChanged() {
            if (root.gpuCount < 2)
                return;
            root.gpuUsage = 0;
            root.gpuTemp = 0;
            root.gpuUsageHistory = [];
            root.gpuTempHistory = [];
            root.poll();
            MatusLogger.log("Gpu", "Monitored GPU switched to: " + root.gpuName);
        }

        target: MatusConfig.bar.widgets.monitors
    }
}
