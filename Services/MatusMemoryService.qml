pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import qs.Core

	Item {
	id: root

	property int memUsage: 0

	function refresh() {
		memProc.running = true;
	}

	Process {
		id: memProc

		command: ["cat", "/proc/meminfo"]
		Component.onCompleted: running = true

		stdout: SplitParser {
			onRead: (data) => {
				if (!data)
					return;

				var line = data.trim();
				if (line.startsWith("MemTotal:")) {
					var parts = line.split(/\s+/);
					root._memTotal = parseInt(parts[1]) || 1;
				} else if (line.startsWith("MemAvailable:")) {
					var parts = line.split(/\s+/);
					var available = parseInt(parts[1]) || 0;
					if (root._memTotal > 0)
						root.memUsage = Math.round(100 * (1 - available / root._memTotal));
				}
			}
		}

		property int _memTotal: 0
	}

	Timer {
		interval: 2000
		running: true
		repeat: true
		onTriggered: root.refresh()
	}
}
