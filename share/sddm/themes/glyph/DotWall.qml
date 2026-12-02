import QtQuick 2.15

// F
Item {
    id: w
    property url source: ""
    property bool dots: true
    property real pitch: 10
    readonly property bool ready: probe.status === Image.Ready

    Image { id: probe; source: w.source; visible: false; asynchronous: true; cache: false }

    Image {
        anchors.fill: parent
        visible: !w.dots && w.ready
        source: w.source
        fillMode: Image.PreserveAspectCrop
        opacity: 0.45
        cache: false
    }

    Canvas {
        id: cv
        anchors.fill: parent
        visible: w.dots && w.ready
        opacity: 0.6
        onImageLoaded: requestPaint()
        onWidthChanged: requestPaint()
        onPaint: {
            var src = w.source.toString();
            if (src === "" || !w.ready) return;
            if (!isImageLoaded(src)) { loadImage(src); return; }
            var iw = probe.implicitWidth, ih = probe.implicitHeight;
            if (!iw || !ih) return;
            var c = getContext("2d");
            var W = width, H = height, p = w.pitch;
            var cols = Math.floor(W / p), rows = Math.floor(H / p);
            if (cols < 2 || rows < 2) return;
            var ar = cols / rows, sx = 0, sy = 0, sw = iw, sh = ih;
            if (iw / ih > ar) { sw = ih * ar; sx = (iw - sw) / 2; } else { sh = iw / ar; sy = (ih - sh) / 2; }
            c.clearRect(0, 0, W, H);
            c.drawImage(src, sx, sy, sw, sh, 0, 0, cols, rows);
            var d = c.getImageData(0, 0, cols, rows).data;
            c.clearRect(0, 0, W, H);
            c.fillStyle = "#F2F2F2";
            for (var y = 0; y < rows; y++) {
                for (var x = 0; x < cols; x++) {
                    var i = (y * cols + x) * 4;
                    var lum = (0.299 * d[i] + 0.587 * d[i + 1] + 0.114 * d[i + 2]) / 255;
                    var r = p * 0.5 * Math.pow(lum, 0.9);
                    if (r < 0.7) continue;
                    c.beginPath();
                    c.arc(x * p + p / 2, y * p + p / 2, r, 0, 6.2832);
                    c.fill();
                }
            }
        }
    }
    onReadyChanged: cv.requestPaint()
    onSourceChanged: cv.requestPaint()
}
