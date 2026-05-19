function filterActive(notifications) {
    var active = [];
    for (var i = 0; i < notifications.length; i++) {
        if (notifications[i] && !notifications[i].closed)
            active.push(notifications[i]);
    }
    return active;
}

function computePopupHeight(column, spacing) {
    var h = 0;
    for (var i = 0; i < column.children.length; i++) {
        var child = column.children[i];
        if (child && child.implicitHeight)
            h += child.implicitHeight + spacing;
    }
    return h;
}
