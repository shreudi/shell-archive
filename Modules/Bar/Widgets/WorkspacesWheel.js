// Returns the next workspace to activate based on scroll direction,
// or null if no switch should occur. Filters to visible (active/occupied)
// workspaces, finds the currently focused one, and wraps around.
function nextVisibleWorkspace(allWorkspaces, delta) {
    let visible = [];
    for (let i = 0; i < allWorkspaces.length; ++i) {
        let ws = allWorkspaces[i];
        if (ws.id > -1 && (ws.active || (ws.toplevels?.values?.length ?? 0) > 0))
            visible.push(ws);
    }
    if (visible.length === 0)
        return null;

    visible.sort((a, b) => a.id - b.id);

    let idx = -1;
    for (let i = 0; i < visible.length; ++i) {
        if (visible[i].focused) {
            idx = i;
            break;
        }
    }
    if (idx === -1)
        return null;

    let nextIdx;
    if (delta > 0)
        nextIdx = (idx - 1 + visible.length) % visible.length;
    else if (delta < 0)
        nextIdx = (idx + 1) % visible.length;
    else
        return null;

    return visible[nextIdx];
}
