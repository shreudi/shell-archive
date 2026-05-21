pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import qs.Core

Item {
	id: root

	property int memUsage: 0
	property int _memTotal: 0

	function refresh() {
		memProc.running = true;
	}

	Process {
		id: memProc

		property int _memTotal: 0

		command: ["cat", "/proc/meminfo"]
		Component.onCompleted: running = true

		stdout: SplitParser {
			onRead: (data) => {
				if (!data)
					return;

				var line = data.trim();
				if (line.startsWith("MemTotal:")) {
					var parts = line.split(/\s+/);
					memProc._memTotal = parseInt(parts[1]) || 1;
				} else if (line.startsWith("MemAvailable:")) {
					var parts = line.split(/\s+/);
					var available = parseInt(parts[1]) || 0;
					if (memProc._memTotal > 0)
						root.memUsage = Math.round(100 * (1 - available / memProc._memTotal));
				}
			}
		}
	}

	Timer {
		interval: 2000
		running: true
		repeat: true
		onTriggered: root.refresh()
	}
}
