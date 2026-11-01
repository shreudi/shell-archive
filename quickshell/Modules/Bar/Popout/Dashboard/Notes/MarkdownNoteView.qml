pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import M3Shapes as M3
import qs.Core
import qs.Components.Animations
import qs.Components.Buttons
import qs.Components.Shapes
import qs.Components.Visual
import qs.Modules.Bar.Popout.Dashboard.Notes

// Formatted Markdown viewer for dashboard notes:
// Renders headings (H1/H2/H3), blockquotes, code blocks with quick-copy,
// numbered lists, expressive M3-shape bullet lists, horizontal dividers,
// and inline markdown styling with link handling. Double-clicking any block
// or empty space signals the parent to open the raw editor at that location.
Item {
    id: root

    // --- Public API ---
    property string rawText: ""
    property color accentColor: Theming.primary
    property bool hasCustomColor: false

    // --- Shape Pool & Mappings ---
    readonly property list<int> shapePool: [M3.MaterialShape.Shape.Circle, M3.MaterialShape.Shape.Cookie4Sided, M3.MaterialShape.Shape.Cookie6Sided, M3.MaterialShape.Shape.Cookie7Sided, M3.MaterialShape.Shape.Cookie9Sided, M3.MaterialShape.Shape.Cookie12Sided, M3.MaterialShape.Shape.SoftBurst, M3.MaterialShape.Shape.Sunny, M3.MaterialShape.Shape.VerySunny, M3.MaterialShape.Shape.Pentagon, M3.MaterialShape.Shape.Gem, M3.MaterialShape.Shape.Arch, M3.MaterialShape.Shape.Fan, M3.MaterialShape.Shape.Oval, M3.MaterialShape.Shape.Ghostish, M3.MaterialShape.Shape.Slanted, M3.MaterialShape.Shape.Triangle, M3.MaterialShape.Shape.Diamond, M3.MaterialShape.Shape.ClamShell]
    readonly property var blocks: parseMarkdown(root.rawText)

    signal editRequested(int charIndex)
    signal doubleClicked

    function getShapeForText(key) {
        let hash = 0;
        for (let i = 0; i < key.length; i++) {
            hash = ((hash << 5) - hash) + key.charCodeAt(i);
            hash |= 0;
        }
        return shapePool[Math.abs(hash) % shapePool.length];
    }

    // --- Markdown Parser ---
    function parseMarkdown(text) {
        if (!text || text.trim().length === 0)
            return [];

        const lines = text.split("\n");
        const blocks = [];

        let inCodeBlock = false;
        let codeLines = [];
        let codeStartIdx = 0;
        let codeCharOffset = 0;
        let currentOffset = 0;

        for (let i = 0; i < lines.length; i++) {
            const line = lines[i];
            const trimmed = line.trim();

            if (inCodeBlock) {
                if (trimmed.startsWith("```")) {
                    inCodeBlock = false;
                    blocks.push({
                        type: "code",
                        content: codeLines.join("\n"),
                        key: "code_" + codeStartIdx,
                        charOffset: codeCharOffset,
                        lineIndex: codeStartIdx
                    });
                    codeLines = [];
                } else {
                    codeLines.push(line);
                }
                currentOffset += line.length + 1;
                continue;
            }

            if (trimmed.startsWith("```")) {
                inCodeBlock = true;
                codeLines = [];
                codeStartIdx = i;
                codeCharOffset = currentOffset;
                currentOffset += line.length + 1;
                continue;
            }

            if (trimmed.length === 0) {
                blocks.push({
                    type: "spacer",
                    content: "",
                    key: "sp_" + i,
                    charOffset: currentOffset,
                    lineIndex: i
                });
                currentOffset += line.length + 1;
                continue;
            }

            if (trimmed.startsWith("### ")) {
                blocks.push({
                    type: "h3",
                    content: trimmed.substring(4),
                    key: "h3_" + i,
                    charOffset: currentOffset,
                    lineIndex: i
                });
            } else if (trimmed.startsWith("## ")) {
                blocks.push({
                    type: "h2",
                    content: trimmed.substring(3),
                    key: "h2_" + i,
                    charOffset: currentOffset,
                    lineIndex: i
                });
            } else if (trimmed.startsWith("# ")) {
                blocks.push({
                    type: "h1",
                    content: trimmed.substring(2),
                    key: "h1_" + i,
                    charOffset: currentOffset,
                    lineIndex: i
                });
            } else if (trimmed === "---" || trimmed === "***" || trimmed === "___") {
                blocks.push({
                    type: "hr",
                    content: "",
                    key: "hr_" + i,
                    charOffset: currentOffset,
                    lineIndex: i
                });
            } else if (/^\d+[\.\)]\s+/.test(trimmed)) {
                const match = trimmed.match(/^(\d+)[\.\)]\s+(.*)/);
                const num = match ? match[1] : "1";
                const itemText = match ? match[2] : trimmed;
                blocks.push({
                    type: "ordered_item",
                    number: num,
                    content: itemText,
                    key: "o_" + i,
                    charOffset: currentOffset,
                    lineIndex: i
                });
            } else if (/^[\*\-\+]\s+/.test(trimmed)) {
                const itemText = trimmed.replace(/^[\*\-\+]\s+/, "");
                blocks.push({
                    type: "unordered_item",
                    content: itemText,
                    key: "u_" + i,
                    shape: root.getShapeForText(itemText),
                    charOffset: currentOffset,
                    lineIndex: i
                });
            } else if (trimmed.startsWith("> ") || trimmed === ">") {
                blocks.push({
                    type: "quote",
                    content: trimmed.length > 2 ? trimmed.substring(2) : "",
                    key: "q_" + i,
                    charOffset: currentOffset,
                    lineIndex: i
                });
            } else {
                blocks.push({
                    type: "p",
                    content: line,
                    key: "p_" + i,
                    charOffset: currentOffset,
                    lineIndex: i
                });
            }
            currentOffset += line.length + 1;
        }

        if (inCodeBlock && codeLines.length > 0) {
            blocks.push({
                type: "code",
                content: codeLines.join("\n"),
                key: "code_" + codeStartIdx,
                charOffset: codeCharOffset,
                lineIndex: codeStartIdx
            });
        }

        return blocks;
    }

    function requestEdit(charIndex) {
        root.editRequested(charIndex !== undefined ? charIndex : 0);
        root.doubleClicked();
    }

    Flickable {
        id: markdownFlickable

        anchors.fill: parent
        clip: true
        layer.enabled: true
        layer.effect: MatusFadeEffect {
            view: markdownFlickable
        }
        contentWidth: width
        contentHeight: blockColumn.implicitHeight

        MouseArea {
            anchors.fill: parent
            z: -1
            cursorShape: Qt.PointingHandCursor
            onDoubleClicked: root.requestEdit(root.rawText.length)
        }

        ColumnLayout {
            id: blockColumn

            width: markdownFlickable.width
            spacing: Theming.spacingSm

            // Empty state placeholder
            Item {
                Layout.fillWidth: true
                implicitHeight: Math.round(140 * Theming.paddingMultiplier)
                visible: root.blocks.length === 0

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.requestEdit(0)
                    onDoubleClicked: root.requestEdit(0)
                }

                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: Theming.spacingSm

                    MatusIcon {
                        Layout.alignment: Qt.AlignHCenter
                        text: "edit_note"
                        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                        font.pixelSize: Theming.iconSizeLg
                    }

                    MatusText {
                        Layout.alignment: Qt.AlignHCenter
                        text: "Double-click to start writing in Markdown…"
                        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                        size: Theming.fontSizeNormal
                    }
                }
            }

            // Blocks Repeater
            Repeater {
                model: root.blocks

                delegate: Item {
                    id: blockDelegate

                    required property var modelData
                    required property int index

                    Layout.fillWidth: true
                    implicitHeight: blockContent.implicitHeight

                    MouseArea {
                        anchors.fill: parent
                        onDoubleClicked: root.requestEdit(blockDelegate.modelData.charOffset || 0)
                    }

                    ColumnLayout {
                        id: blockContent

                        width: parent.width
                        spacing: 2

                        // H1
                        MatusText {
                            visible: blockDelegate.modelData.type === "h1"
                            Layout.fillWidth: true
                            text: blockDelegate.modelData.content || ""
                            size: Theming.fontSizeLarge
                            weight: MatusText.Weight.Bold
                            wrapMode: Text.Wrap
                            textFormat: Text.MarkdownText
                            linkColor: root.accentColor
                            onLinkActivated: url => Qt.openUrlExternally(url)
                        }

                        // H2
                        MatusText {
                            visible: blockDelegate.modelData.type === "h2"
                            Layout.fillWidth: true
                            text: blockDelegate.modelData.content || ""
                            size: Theming.fontSizeNormal
                            weight: MatusText.Weight.DemiBold
                            wrapMode: Text.Wrap
                            textFormat: Text.MarkdownText
                            linkColor: root.accentColor
                            onLinkActivated: url => Qt.openUrlExternally(url)
                        }

                        // H3
                        MatusText {
                            visible: blockDelegate.modelData.type === "h3"
                            Layout.fillWidth: true
                            text: blockDelegate.modelData.content || ""
                            size: Theming.fontSizeSmall
                            weight: MatusText.Weight.Medium
                            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                            wrapMode: Text.Wrap
                            textFormat: Text.MarkdownText
                            linkColor: root.accentColor
                            onLinkActivated: url => Qt.openUrlExternally(url)
                        }

                        // Horizontal Divider
                        Item {
                            visible: blockDelegate.modelData.type === "hr"
                            Layout.fillWidth: true
                            implicitHeight: Math.round(14 * Theming.paddingMultiplier)

                            Rectangle {
                                anchors.centerIn: parent
                                width: parent.width
                                height: 1
                                color: Theming.withAlpha(Theming.surfaceOn, 0.12)
                            }
                        }

                        // Blockquote
                        Rectangle {
                            visible: blockDelegate.modelData.type === "quote"
                            Layout.fillWidth: true
                            implicitHeight: quoteText.implicitHeight + Theming.spacingSm * 2
                            radius: Theming.radiusSm
                            color: Theming.withAlpha(root.accentColor, 0.08)

                            Rectangle {
                                anchors.left: parent.left
                                anchors.top: parent.top
                                anchors.bottom: parent.bottom
                                width: 3
                                radius: 1.5
                                color: root.accentColor
                            }

                            MatusText {
                                id: quoteText

                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.leftMargin: Theming.spacingMd
                                anchors.rightMargin: Theming.spacingSm
                                text: blockDelegate.modelData.content || ""
                                size: Theming.fontSizeSmall
                                color: Theming.withAlpha(Theming.surfaceOn, 0.85)
                                font.italic: true
                                wrapMode: Text.Wrap
                                textFormat: Text.MarkdownText
                                linkColor: root.accentColor
                                onLinkActivated: url => Qt.openUrlExternally(url)
                            }
                        }

                        // Code Block
                        Rectangle {
                            id: codeBox

                            property bool codeCopied: false

                            visible: blockDelegate.modelData.type === "code"
                            Layout.fillWidth: true
                            implicitHeight: codeCol.implicitHeight + Theming.spacingSm * 2
                            radius: Theming.radiusSm
                            color: Theming.surfaceContainerHighest

                            Timer {
                                id: codeCopyTimer

                                interval: 1500
                                onTriggered: codeBox.codeCopied = false
                            }

                            ColumnLayout {
                                id: codeCol

                                anchors.fill: parent
                                anchors.margins: Theming.spacingSm
                                spacing: Theming.spacingSm

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: Theming.spacingSm

                                    MatusText {
                                        text: "code"
                                        size: Theming.fontSizeSmallie
                                        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                                        font.family: Theming.fontFamilyMono
                                    }

                                    Item {
                                        Layout.fillWidth: true
                                    }

                                    TintedIconButton {
                                        buttonSize: Math.round(24 * Theming.paddingMultiplier)
                                        iconSize: Theming.iconSizeSm
                                        iconName: codeBox.codeCopied ? "check" : "content_copy"
                                        active: codeBox.codeCopied
                                        flat: true
                                        onClicked: {
                                            const content = blockDelegate.modelData.content || "";
                                            Quickshell.clipboardText = content;
                                            Quickshell.execDetached(["wl-copy", content]);
                                            codeBox.codeCopied = true;
                                            codeCopyTimer.restart();
                                        }
                                    }
                                }

                                MatusText {
                                    Layout.fillWidth: true
                                    text: blockDelegate.modelData.content || ""
                                    size: Theming.fontSizeSmallie
                                    font.family: Theming.fontFamilyMono
                                    wrapMode: Text.Wrap
                                    color: Theming.surfaceOn
                                }
                            }
                        }

                        // Numbered List Item
                        RowLayout {
                            visible: blockDelegate.modelData.type === "ordered_item"
                            Layout.fillWidth: true
                            spacing: Theming.spacingSm

                            MatusText {
                                text: (blockDelegate.modelData.number || "1") + "."
                                size: Theming.fontSizeSmall
                                weight: MatusText.Weight.Medium
                                color: root.accentColor
                            }

                            MatusText {
                                Layout.fillWidth: true
                                text: blockDelegate.modelData.content || ""
                                size: Theming.fontSizeSmall
                                wrapMode: Text.Wrap
                                textFormat: Text.MarkdownText
                                linkColor: root.accentColor
                                onLinkActivated: url => Qt.openUrlExternally(url)
                            }
                        }

                        // Bullet List Item with M3 Shape
                        RowLayout {
                            visible: blockDelegate.modelData.type === "unordered_item"
                            Layout.fillWidth: true
                            spacing: Theming.spacingSm

                            MaterialShape {
                                Layout.alignment: Qt.AlignVCenter
                                implicitSize: 8
                                shape: blockDelegate.modelData.shape || M3.MaterialShape.Shape.Circle
                                color: root.accentColor
                            }

                            MatusText {
                                Layout.fillWidth: true
                                text: blockDelegate.modelData.content || ""
                                size: Theming.fontSizeSmall
                                wrapMode: Text.Wrap
                                textFormat: Text.MarkdownText
                                linkColor: root.accentColor
                                onLinkActivated: url => Qt.openUrlExternally(url)
                            }
                        }

                        // Regular Paragraph
                        MatusText {
                            visible: blockDelegate.modelData.type === "p"
                            Layout.fillWidth: true
                            text: blockDelegate.modelData.content || ""
                            size: Theming.fontSizeSmall
                            wrapMode: Text.Wrap
                            textFormat: Text.MarkdownText
                            linkColor: root.accentColor
                            onLinkActivated: url => Qt.openUrlExternally(url)
                        }

                        // Spacer
                        Item {
                            visible: blockDelegate.modelData.type === "spacer"
                            Layout.fillWidth: true
                            implicitHeight: Math.round(6 * Theming.paddingMultiplier)
                        }
                    }
                }
            }
        }

        ScrollBar.vertical: MatusScrollBar {
            flickable: markdownFlickable
        }
    }
}
