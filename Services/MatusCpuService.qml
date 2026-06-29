pragma Singleton
pragma ComponentBehavior: Bound

import qs.Core
import QtQuick
import Quickshell.Io

Item {
	id: root

	property int cpuUsage: 0

	property int _lastIdle: 0
	property int _lastTotal: 0

	FileView {
		id: statFile

		path: "/proc/stat"

		onLoaded: {
			var raw = text();
			if (!raw)
				return;

			var line = raw.split("\n")[0];
			var p = line.trim().split(/\s+/);
			var idle = parseInt(p[4]) + parseInt(p[5]);
			var total = p.slice(1, 8).reduce((a, b) => {
				return a + parseInt(b);
			}, 0);
			if (root._lastTotal > 0)
				root.cpuUsage = Math.round(100 * (1 - (idle - root._lastIdle) / (total - root._lastTotal)));

			root._lastTotal = total;
			root._lastIdle = idle;
		}
	}

	Timer {
		interval: 2000
		running: true
		repeat: true
		onTriggered: statFile.reload()
	}
}
