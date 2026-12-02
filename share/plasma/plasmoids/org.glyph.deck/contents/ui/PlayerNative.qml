import QtQuick
import org.kde.plasma.private.mpris as Mpris

// C
Item {
    id: src
    visible: false

    Mpris.Mpris2Model { id: m }
    readonly property var p: m.currentPlayer

    function statusOf(pl) {
        try {
            if (pl.playbackStatus === Mpris.PlaybackStatus.Playing) return "Playing";
            if (pl.playbackStatus === Mpris.PlaybackStatus.Paused) return "Paused";
        } catch (e) { }
        return "Stopped";
    }
    function build(pl) {
        if (!pl) return { ok: false };
        try {
            return { ok: true, status: statusOf(pl), id: pl.identity || "", title: pl.track || "", artist: pl.artist || "",
                     art: String(pl.artUrl || ""), pos: Number(pl.position) || 0, len: Number(pl.length) || 0 };
        } catch (e) { return { ok: false }; }
    }
    readonly property var info: build(p)

    function ctl(what) {
        if (!p) return;
        try {
            if (what === "PlayPause") p.PlayPause();
            else if (what === "Next") p.Next();
            else if (what === "Previous") p.Previous();
        } catch (e) { }
    }
    Timer {
        running: src.p !== null && src.p !== undefined && src.info.status === "Playing"
        interval: 1000; repeat: true
        onTriggered: { try { src.p.updatePosition(); } catch (e) { } }
    }
}
