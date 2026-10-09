pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs.Core
import qs.Components.Animations
import qs.Components.Buttons
import qs.Components.Shapes
import qs.Components.Visual

// Image converter widget, end4 ImageConverterWidget port: drop images to
// batch-convert them with ffmpeg (PDF via ImageMagick). Raw layout preserved.
Item {
    id: root

    // --- Local State ---
    readonly property var formatOptions: [
        {
            text: "PNG",
            value: "png"
        },
        {
            text: "JPG",
            value: "jpg"
        },
        {
            text: "WEBP",
            value: "webp"
        },
        {
            text: "AVIF",
            value: "avif"
        },
        {
            text: "BMP",
            value: "bmp"
        },
        {
            text: "TIFF",
            value: "tiff"
        },
        {
            text: "PDF",
            value: "pdf"
        }
    ]
    property string selectedFormat: "webp"
    property string dropStatus: "idle"
    property string statusMessage: ""
    readonly property var acceptedExtensions: ["png", "jpg", "jpeg", "webp", "avif", "bmp", "gif", "tiff", "tif"]
    property var fileQueue: []
    property int queueTotal: 0
    property int queueDone: 0
    property var batchPaths: []

    // --- Functions ---

    function formatIndex() {
        for (let i = 0; i < root.formatOptions.length; i++) {
            if (root.formatOptions[i].value === root.selectedFormat)
                return i;
        }
        return 2;
    }

    function processNext() {
        var next = root.fileQueue[0];
        root.fileQueue = root.fileQueue.slice(1);
        converter.inputPath = next;
        converter.outputPath = next.replace(/\.[^/.]+$/, "") + "_converted." + root.selectedFormat;
        converter.running = true;
    }

    function enqueueFiles(urls) {
        if (root.dropStatus === "converting")
            return;

        var valid = [];
        for (var i = 0; i < urls.length; i++) {
            var cleanPath = decodeURIComponent(urls[i].toString().replace(/^file:\/\//, ""));
            var ext = cleanPath.split(".").pop().toLowerCase();
            if (root.acceptedExtensions.indexOf(ext) !== -1)
                valid.push(cleanPath);
        }
        if (valid.length === 0) {
            root.dropStatus = "error";
            root.statusMessage = "No supported files dropped.";
            resetTimer.start();
            return;
        }

        root.dropStatus = "converting";

        if (root.selectedFormat === "pdf") {
            root.batchPaths = valid;
            root.statusMessage = valid.length === 1 ? "Converting to PDF..." : "Merging " + valid.length + " images into PDF...";
            var outPdf = valid[0].replace(/\.[^/.]+$/, "") + (valid.length > 1 ? "_merged" : "_converted") + ".pdf";
            pdfMaker.outputPath = outPdf;
            pdfMaker.command = ["convert"].concat(valid).concat([outPdf]);
            pdfMaker.running = true;
            return;
        }

        root.fileQueue = valid.slice(1);
        root.queueTotal = valid.length;
        root.queueDone = 0;
        root.statusMessage = valid.length > 1 ? "Converting 0 / " + valid.length + "..." : "Converting...";
        converter.inputPath = valid[0];
        converter.outputPath = valid[0].replace(/\.[^/.]+$/, "") + "_converted." + root.selectedFormat;
        converter.running = true;
    }

    // --- Layout & Geometry ---

    implicitWidth: Math.round(276 * Theming.paddingMultiplier)
    implicitHeight: Math.round(252 * Theming.paddingMultiplier)
    width: implicitWidth
    height: implicitHeight

    Process {
        id: converter

        property string inputPath: ""
        property string outputPath: ""

        command: ["ffmpeg", "-y", "-i", inputPath, outputPath]
        onExited: exitCode => {
            root.queueDone++;
            if (exitCode !== 0) {
                root.dropStatus = "error";
                root.statusMessage = "Failed: " + inputPath.replace(/.*\//, "");
                root.fileQueue = [];
                root.queueTotal = 0;
                root.queueDone = 0;
                resetTimer.start();
                return;
            }
            if (root.fileQueue.length > 0) {
                root.statusMessage = "Converting " + root.queueDone + " / " + root.queueTotal + "...";
                root.processNext();
            } else {
                root.dropStatus = "done";
                root.statusMessage = root.queueTotal === 1 ? "Saved: " + outputPath.replace(/.*\//, "") : root.queueTotal + " files converted";
                root.queueTotal = 0;
                root.queueDone = 0;
                resetTimer.start();
            }
        }
    }

    Process {
        id: pdfMaker

        property string outputPath: ""

        onExited: exitCode => {
            if (exitCode === 0) {
                root.dropStatus = "done";
                root.statusMessage = root.batchPaths.length === 1 ? "Saved: " + outputPath.replace(/.*\//, "") : root.batchPaths.length + " pages → " + outputPath.replace(/.*\//, "");
            } else {
                root.dropStatus = "error";
                root.statusMessage = "PDF failed.\nIs ImageMagick installed?";
            }
            root.batchPaths = [];
            resetTimer.start();
        }
    }

    Timer {
        id: resetTimer

        interval: 3500
        repeat: false
        onTriggered: root.dropStatus = "idle"
    }

    // Card body
    Rectangle {
        id: contentItem

        anchors.fill: parent
        radius: Math.round(30 * Theming.radiusMultiplier)
        color: Theming.primaryContainer

        ColumnLayout {
            id: columnLayout

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: Math.round(16 * Theming.paddingMultiplier)
            spacing: Math.round(12 * Theming.spacingMultiplier)

            MatusText {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                size: Theming.fontSizeSmaller
                color: Theming.primaryContainerOn
                opacity: 0.4
                text: "PNG · JPG · WEBP · AVIF · BMP · PDF · TIFF"
            }

            Rectangle {
                id: dropZone

                Layout.fillWidth: true
                implicitHeight: Math.round(144 * Theming.paddingMultiplier)
                radius: Math.round(20 * Theming.radiusMultiplier)
                color: {
                    switch (root.dropStatus) {
                    case "hover":
                        return Theming.primaryContainer;
                    case "converting":
                        return Theming.secondaryContainer;
                    case "done":
                        return Theming.tertiaryContainer;
                    case "error":
                        return Theming.withAlpha(Theming.error, 0.15);
                    default:
                        return Theming.withAlpha(Theming.surface, 0.2);
                    }
                }
                border.color: {
                    switch (root.dropStatus) {
                    case "hover":
                        return Theming.primary;
                    case "converting":
                        return Theming.secondary;
                    case "done":
                        return Theming.tertiary;
                    case "error":
                        return Theming.error;
                    default:
                        return Theming.primaryContainerOn;
                    }
                }
                border.width: root.dropStatus === "hover" ? 2 : 1

                Behavior on color {
                    MatusColorAnim {
                        type: MatusAnim.FastEffects
                    }
                }

                Behavior on border.color {
                    MatusColorAnim {
                        type: MatusAnim.FastEffects
                    }
                }

                MaterialLoadingIndicator {
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: -Math.round(14 * Theming.paddingMultiplier)
                    visible: root.dropStatus === "converting"
                    loading: root.dropStatus === "converting"
                    containerColor: Theming.primary
                    shapeColor: Theming.primaryOn
                    implicitSize: Math.round(48 * Theming.paddingMultiplier)
                }

                MatusIcon {
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: -Math.round(14 * Theming.paddingMultiplier)
                    visible: root.dropStatus !== "converting"
                    font.pixelSize: Math.round(32 * Theming.fontMultiplier)
                    fill: root.dropStatus === "done" ? 1 : 0
                    color: {
                        switch (root.dropStatus) {
                        case "hover":
                            return Theming.primary;
                        case "done":
                            return Theming.tertiary;
                        case "error":
                            return Theming.error;
                        default:
                            return Theming.primaryContainerOn;
                        }
                    }
                    text: {
                        switch (root.dropStatus) {
                        case "hover":
                            return "download";
                        case "done":
                            return "check_circle";
                        case "error":
                            return "error";
                        default:
                            return root.selectedFormat === "pdf" ? "picture_as_pdf" : "image";
                        }
                    }
                }

                MatusText {
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: Math.round(22 * Theming.paddingMultiplier)
                    horizontalAlignment: Text.AlignHCenter
                    size: Theming.fontSizeSmall
                    width: parent.width - Math.round(24 * Theming.paddingMultiplier)
                    wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                    color: {
                        switch (root.dropStatus) {
                        case "hover":
                            return Theming.primary;
                        case "done":
                            return Theming.tertiary;
                        case "error":
                            return Theming.error;
                        default:
                            return Theming.primaryContainerOn;
                        }
                    }
                    opacity: root.dropStatus === "idle" ? 0.6 : 1.0
                    text: {
                        switch (root.dropStatus) {
                        case "idle":
                            return "Drop image(s) here\nto convert to ." + root.selectedFormat.toUpperCase();
                        case "hover":
                            return "Release to convert to ." + root.selectedFormat.toUpperCase();
                        case "converting":
                            return root.statusMessage;
                        case "done":
                            return root.statusMessage;
                        case "error":
                            return root.statusMessage;
                        default:
                            return "";
                        }
                    }

                    Behavior on opacity {
                        MatusAnim {
                            type: MatusAnim.FastEffects
                        }
                    }
                }

                DropArea {
                    anchors.fill: parent
                    keys: ["text/uri-list"]
                    onEntered: drag => {
                        drag.accept(Qt.CopyAction);
                        root.dropStatus = "hover";
                    }
                    onExited: {
                        if (root.dropStatus === "hover")
                            root.dropStatus = "idle";
                    }
                    onDropped: drop => {
                        if (drop.hasUrls && drop.urls.length > 0)
                            root.enqueueFiles(drop.urls);
                        else {
                            root.dropStatus = "error";
                            root.statusMessage = "Could not read file path.";
                            resetTimer.start();
                        }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(8 * Theming.spacingMultiplier)

                MatusText {
                    Layout.leftMargin: Math.round(3 * Theming.paddingMultiplier)
                    text: "Convert to:"
                    size: Theming.fontSizeSmall
                    color: Theming.primaryContainerOn
                    opacity: 0.7
                    Layout.alignment: Qt.AlignVCenter
                }

                MatusSplitButton {
                    Layout.fillWidth: true
                    mode: MatusSplitButton.Mode.TextOnly
                    model: root.formatOptions
                    currentIndex: root.formatIndex()
                    onSelected: function (index) {
                        root.selectedFormat = root.formatOptions[index].value;
                    }
                }
            }
        }
    }
}
