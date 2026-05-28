function parseLrc(text) {
    if (!text)
        return []

    var lines = text.split("\n")
    var result = []
    var timeRegex = /\[(\d+):(\d+\.\d+|\d+)\]/g
    var creditKeywords = ["作词", "作曲", "编曲", "制作", "收录", "演奏", "词：", "曲：", "Lyricist", "Composer", "Arranger", "Producer", "Mixing", "Mastering"]

    for (var i = 0; i < lines.length; i++) {
        var line = lines[i]
        timeRegex.lastIndex = 0
        var matches = []
        var match
        while ((match = timeRegex.exec(line)) !== null)
            matches.push(match)

        if (matches.length === 0)
            continue

        var lyric = line.replace(timeRegex, "").trim()
        var firstMin = parseInt(matches[0][1])
        var firstSec = parseFloat(matches[0][2])
        var firstTime = firstMin * 60 + firstSec

        if (firstTime < 20) {
            var isCredit = creditKeywords.some(function(k) {
                return lyric.includes(k)
            })
            if (isCredit && (lyric.includes(":") || lyric.includes("：") || lyric.length < 25))
                continue

        }

        for (var j = 0; j < matches.length; j++) {
            var min = parseInt(matches[j][1])
            var sec = parseFloat(matches[j][2])
            result.push({
                time: min * 60 + sec,
                text: lyric
            })
        }
    }

    result.sort(function(a, b) {
        return a.time - b.time
    })
    return result
}

function getCurrentLine(lyrics, position) {
    var epsilon = 0.1
    for (var i = lyrics.length - 1; i >= 0; i--) {
        if ((position + epsilon) >= lyrics[i].time)
            return i

    }
    return -1
}
