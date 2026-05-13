import QtQuick

Timer {
    id: root

    interval: 300
    repeat: false

    function schedule() {
        restart();
    }
}
