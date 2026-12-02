// D
var COUNT = 6;

function ensureDesktops() {
    while (workspace.desktops.length < COUNT) {
        workspace.createDesktop(workspace.desktops.length, "Desktop " + (workspace.desktops.length + 1));
    }
}
ensureDesktops();

function go(i) {
    ensureDesktops();
    workspace.currentDesktop = workspace.desktops[i];
}
function send(i) {
    ensureDesktops();
    var w = workspace.activeWindow;
    if (!w || !w.normalWindow) return;
    w.desktops = [workspace.desktops[i]];
    workspace.currentDesktop = workspace.desktops[i];
}

[1, 2, 3, 4, 5, 6].forEach(function (n) {
    registerShortcut("Glyph: Go to Desktop " + n, "Glyph: Go to Desktop " + n, "Meta+Ctrl+" + n, function () { go(n - 1); });
    registerShortcut("Glyph: Window to Desktop " + n, "Glyph: Window to Desktop " + n, "Meta+Alt+" + n, function () { send(n - 1); });
});
