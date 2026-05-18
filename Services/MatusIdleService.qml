pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import qs.Core

Item {
    id: root

    property bool idleInhibited: MatusConfig.idleInhibited

    function toggle() {
        MatusConfig.idleInhibited = !MatusConfig.idleInhibited;
        root.idleInhibited = MatusConfig.idleInhibited;
        MatusLogger.log("Idle", root.idleInhibited ? "Idle inhibitor enabled" : "Idle inhibitor disabled");
    }

    Component.onCompleted: {
        MatusLogger.log("Idle", "Service initialized (inhibited: " + root.idleInhibited + ")");
    }
}
