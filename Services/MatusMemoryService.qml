pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import qs.Core

Item {
	id: root

	property int memUsage: 0

	function refresh() {
		MatusLogger.log("Mem", "Refreshing");
		memProc.running = true;
	}

	Process {
		id: memProc

		command: ["sh", "-c", "free | grep Mem"]
		Component.onCompleted: running = true

		stdout: SplitParser {
			onRead: (data) => {
				if (!data)
					return;

				var parts = data.trim().split(/\s+/);
				var total = parseInt(parts[1]) || 1;
				var used = parseInt(parts[2]) || 0;
				root.memUsage = Math.round(100 * used / total);
			}
		}
	}

	Timer {
		interval: 1000
		running: true
		repeat: true
		onTriggered: root.refresh()
	}
}
