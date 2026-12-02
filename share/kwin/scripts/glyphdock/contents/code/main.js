// D
var DOCK = "Glyph Dock";
var ISLAND = "Glyph Island";
var SHOT = "Glyph Shot";
var DECK = "Glyph Deck";
var OSD = "Glyph OSD";
var OSD_HOST = "Glyph OSD Overlay";
var MARGIN = { "Glyph Dock": 0, "Glyph OSD": 0 };
var HIDE_STOCK = true;
try { HIDE_STOCK = readConfig("HideStockOsd", true); } catch (e0) { }
var LAYER_OSD = false;
var STOCK_IN_FS = true;
try { LAYER_OSD = readConfig("OsdLayerShell", false); STOCK_IN_FS = readConfig("ShowStockInFullscreen", true); } catch (e1) { }
var OVERLAYS = { "Glyph Quick": 1, "Glyph Power": 1, "Glyph Deck": 1, "Glyph Clip": 1, "Glyph Shot": 1, "Glyph Island": 1, "Glyph Walls": 1 };
function hideFromTasks(w) {
    try { if (w && OVERLAYS[w.caption]) { w.skipTaskbar = true; w.skipPager = true; w.skipSwitcher = true; } } catch (e) { }
}
var done = {};
var busy = false;
var lastActive = null;

function fsActive() {
    try { var a = workspace.activeWindow; return !!(a && a.fullScreen && !a.minimized && !a.onScreenDisplay && a.caption !== OSD && a.caption !== OSD_HOST && a.caption !== DOCK && a.caption !== DECK && a.caption !== SHOT && a.caption !== ISLAND); } catch (e) { }
    return false;
}
function hideStock(w) {
    try { if (HIDE_STOCK && w && w.onScreenDisplay && w.caption !== OSD) w.opacity = (STOCK_IN_FS && fsActive()) ? 1 : 0; } catch (e) { }
}
function refreshStock() {
    var wins = [], host = false, fs = fsActive();
    try { wins = workspace.windowList(); } catch (e) { }
    wins.forEach(function (w) { if (w.caption === OSD_HOST) host = true; });
    wins.forEach(function (w) {
        hideStock(w);
        try {
            if (w.caption === OSD_HOST) w.opacity = fs ? 1 : 0;
            else if (w.caption === OSD) w.opacity = (fs && host) ? 0 : 1;
        } catch (e) { }
    });
}
function kind(w) { return (w && (w.caption === DOCK || w.caption === OSD || w.caption === DECK || w.caption === SHOT || w.caption === ISLAND)) ? w.caption : ""; }

function area(w) {
    try { return workspace.clientArea(KWin.FullScreenArea, w); } catch (e) { }
    try { return w.output.geometry; } catch (e2) { }
    return workspace.virtualScreenGeometry;
}
function placeArea(w) {
    try { return workspace.clientArea(KWin.PlacementArea, w); } catch (e) { }
    return area(w);
}
function place(w) {
    var k = kind(w);
    if (busy || !k || (k === OSD && LAYER_OSD)) return;
    busy = true;
    try {
        var a = area(w);
        var g = w.frameGeometry;
        var x, y;
        if (k === OSD) {
            var b = placeArea(w);
            x = Math.round(b.x + (b.width - g.width) / 2);
            y = Math.round(b.y + b.height - g.height - 24);
        } else if (k === ISLAND) {
            x = Math.round(a.x + (a.width - g.width) / 2);
            y = Math.round(a.y + 8);
        } else if (k === SHOT) {
            var b2 = placeArea(w);
            x = Math.round(b2.x + (b2.width - g.width) / 2);
            y = Math.round(b2.y + b2.height - g.height - 40);
        } else if (k === DECK) {
            x = Math.round(a.x + (a.width - g.width) / 2);
            y = Math.round(a.y + a.height - g.height);
        } else {
            x = Math.round(a.x + a.width - g.width - MARGIN[k]);
            y = Math.round(a.y + (a.height - g.height) / 2);
        }
        if (Math.abs(g.x - x) > 1 || Math.abs(g.y - y) > 1)
            w.frameGeometry = { x: x, y: y, width: g.width, height: g.height };
    } catch (e) { }
    busy = false;
}
function setup(w) {
    var k = kind(w);
    if (!k || done[w.internalId]) return;
    done[w.internalId] = true;
    w.skipTaskbar = true;
    w.skipPager = true;
    w.skipSwitcher = true;
    w.noBorder = true;
    w.keepAbove = true;
    w.frameGeometryChanged.connect(function () { place(w); });
    place(w);
    if ((k === DOCK || k === DECK) && lastActive && lastActive !== w) workspace.activeWindow = lastActive;
}

workspace.windowActivated.connect(function (w) { if (w && !kind(w)) lastActive = w; refreshStock(); });
workspace.windowAdded.connect(function (w) {
    hideStock(w);
    hideFromTasks(w);
    setup(w);
    refreshStock();
    try { w.fullScreenChanged.connect(refreshStock); } catch (e3) { }
    if (w.captionChanged) w.captionChanged.connect(function () { setup(w); hideFromTasks(w); if (done[w.internalId] || w.onScreenDisplay || w.caption === OSD_HOST) refreshStock(); });
});
workspace.windowList().forEach(function (w) { setup(w); hideStock(w); hideFromTasks(w); });
