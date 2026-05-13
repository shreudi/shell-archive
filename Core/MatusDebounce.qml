import QtQuick

Timer {
    id: root

    signal triggered()

    interval: 300
    repeat: false

    function schedule() {
        restart();
    }

    onTriggered: root.triggered()
}
