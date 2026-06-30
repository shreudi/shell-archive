pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import qs.Core

Item {
	id: root

	property int memUsage: 0

	FileView {
		id: meminfoFile

		path: "/proc/meminfo"

		onLoaded: {
			var raw = text();
			if (!raw)
				return;

			var lines = raw.split("\n");
			var total = 0;
			var available = 0;
			for (var i = 0; i < lines.length; i++) {
				var line = lines[i];
				if (line.startsWith("MemTotal:")) {
					total = parseInt(line.split(/\s+/)[1]) || 1;
				} else if (line.startsWith("MemAvailable:")) {
					available = parseInt(line.split(/\s+/)[1]) || 0;
				}
			}
			if (total > 0)
				root.memUsage = Math.round(100 * (1 - available / total));
		}
	}

	Timer {
		interval: 2500
		running: true
		repeat: true
		onTriggered: meminfoFile.reload()
	}
}
