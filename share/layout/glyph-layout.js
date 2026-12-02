// D

function safe(f) { try { return f(); } catch (e) { print("glyph-layout: " + e); return null; } }

safe(function () { panels().forEach(function (p) { p.remove(); }); });

var sg = safe(function () { return screenGeometry(0); });
var sc = sg ? Math.max(0.5, Math.min(2, Math.min(sg.width / 1920, sg.height / 1080))) : 1;
var bar = new Panel;
bar.location = "left";
bar.height = Math.round(64 * sc);
bar.floating = true;
bar.hiding = "none";
bar.lengthMode = "fill";

function add(id) { return safe(function () { return bar.addWidget(id); }); }
function gap(px) {
    var w = add("org.kde.plasma.panelspacer");
    if (w) safe(function () { w.currentConfigGroup = ["General"]; w.writeConfig("expanding", false); w.writeConfig("length", px); });
}

add("org.glyph.launcher");
add("org.glyph.workspaces");
var ph = sg ? sg.height * 0.97 : 740 * sc;
var gp = Math.max(4, Math.round(8 * sc));
var top = Math.round(70 * sc) + 5 * (gp + gp) + (Math.round(28 * sc) + gp) + 12;
gap(Math.max(8, Math.round(ph / 2 - 32 * sc - top)));
add("org.glyph.clock");
add("org.kde.plasma.panelspacer");
var quick = add("org.glyph.quick");
if (quick) safe(function () { quick.globalShortcut = "Meta+A"; });
gap(Math.round(20 * sc));
var power = add("org.glyph.power");
if (power) safe(function () { power.globalShortcut = "Meta+Esc"; });
add("org.glyph.dock");
var deck = add("org.glyph.deck");
if (deck) safe(function () { deck.globalShortcut = "Meta+Space"; });
var clip = add("org.glyph.clip");
if (clip) safe(function () { clip.globalShortcut = "Meta+V"; });
var isl = add("org.glyph.island");
var walls = add("org.glyph.walls");
if (walls) safe(function () { walls.globalShortcut = "Meta+Z"; });
var shot = add("org.glyph.shot");
if (shot) safe(function () { shot.globalShortcut = "Meta+Print"; });

safe(function () {
    var hid = new Panel;
    hid.location = "top";
    hid.height = 24;
    hid.hiding = "autohide";
    hid.lengthMode = "fit";
    hid.alignment = "right";
    var t = safe(function () { return hid.addWidget("org.kde.plasma.systemtray"); });
    if (t) safe(function () {
        t.currentConfigGroup = ["General"];
        t.writeConfig("extraItems", "org.kde.plasma.battery,org.kde.plasma.clipboard,org.kde.plasma.devicenotifier,org.kde.plasma.keyboardlayout,org.kde.plasma.keyboardindicator,org.kde.plasma.manage-inputmethod,org.kde.kscreen,org.kde.plasma.cameraindicator,org.kde.plasma.printmanager,org.kde.plasma.vault");
        t.writeConfig("hiddenItems", "");
    });
});

safe(function () {
    var ds = desktops();
    for (var i = 0; i < ds.length; i++) {
        var d = ds[i];
        d.wallpaperPlugin = "org.glyph.wallpaper";
        safe(function () {
            d.widgetIds.forEach(function (id) {
                var w = d.widgetById(id);
                if (w && w.type === "org.glyph.home") w.remove();
            });
        });
        var g = safe(function () { return screenGeometry(d.screen >= 0 ? d.screen : 0); }) || { width: 1920, height: 1080 };
        var home = d.addWidget("org.glyph.home", 0, 0, g.width, g.height);
        safe(function () { home.geometry = { x: 0, y: 0, width: g.width, height: g.height }; });
    }
});
