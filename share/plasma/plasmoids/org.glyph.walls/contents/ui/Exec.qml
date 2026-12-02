import QtQuick
import org.kde.plasma.plasma5support as P5Support

// E
P5Support.DataSource {
    id: ds
    engine: "executable"
    connectedSources: []
    signal result(string cmd, string out)
    onNewData: (source, data) => {
        ds.result(source, (data["stdout"] ?? "").toString().trim());
        ds.disconnectSource(source);
    }
    function run(cmd) { ds.connectSource(cmd); }
}
