// Detects whether a notification body contains markdown formatting,
// so Text can pick MarkdownText vs RichText rendering.
function isMarkdown(body) {
    return /(\*\*|__|~~|\[.+?\]\(.+?\)|`[^`]+`|^\s{0,3}#{1,6}\s|^\s{0,3}[-*+]\s)/m.test(body);
}
