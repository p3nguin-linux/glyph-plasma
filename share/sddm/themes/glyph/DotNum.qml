import QtQuick 2.15

// D
Row {
    id: r
    property string text: ""
    property real cell: 44
    property color color: "#F2F2F2"
    property real colonOpacity: 1
    spacing: cell

    readonly property var bits: ({
        "0": ["01110","10001","10011","10101","11001","10001","01110"],
        "1": ["00100","01100","00100","00100","00100","00100","01110"],
        "2": ["01110","10001","00001","00010","00100","01000","11111"],
        "3": ["11110","00001","00001","01110","00001","00001","11110"],
        "4": ["00010","00110","01010","10010","11111","00010","00010"],
        "5": ["11111","10000","11110","00001","00001","10001","01110"],
        "6": ["00110","01000","10000","11110","10001","10001","01110"],
        "7": ["11111","00001","00010","00100","01000","01000","01000"],
        "8": ["01110","10001","10001","01110","10001","10001","01110"],
        "9": ["01110","10001","10001","01111","00001","00010","01100"]
    })

    Repeater {
        model: r.text.length
        Item {
            id: g
            property int ci: index
            readonly property string ch: r.text.charAt(ci)
            readonly property bool colon: ch === ":"
            width: (colon ? 1 : 5) * r.cell
            height: 7 * r.cell
            opacity: colon ? r.colonOpacity : 1

            Repeater {
                model: g.colon ? 0 : 35
                Rectangle {
                    readonly property var rows: r.bits[g.ch]
                    visible: rows !== undefined && rows[Math.floor(index / 5)].charAt(index % 5) === "1"
                    x: (index % 5) * r.cell + r.cell * 0.1
                    y: Math.floor(index / 5) * r.cell + r.cell * 0.1
                    width: r.cell * 0.8
                    height: width
                    radius: width / 2
                    color: r.color
                }
            }
            Rectangle { visible: g.colon; x: r.cell * 0.1; y: 2 * r.cell + r.cell * 0.1; width: r.cell * 0.8; height: width; radius: width / 2; color: r.color }
            Rectangle { visible: g.colon; x: r.cell * 0.1; y: 4 * r.cell + r.cell * 0.1; width: r.cell * 0.8; height: width; radius: width / 2; color: r.color }
        }
    }
}
