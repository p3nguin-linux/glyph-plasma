import QtQuick
import org.kde.ksysguard.sensors as Sensors

// S
Item {
    readonly property real cpu: Math.max(0, Math.min(1, num(cpuS.value) / 100))
    readonly property real memUsed: num(memUsedS.value)
    readonly property real memTotal: num(memTotalS.value)
    readonly property real mem: memTotal > 0 ? Math.max(0, Math.min(1, memUsed / memTotal)) : 0
    readonly property real memG: memUsed / 1073741824
    readonly property real disk: num(diskTotalS.value) > 0 ? Math.max(0, Math.min(1, num(diskUsedS.value) / num(diskTotalS.value))) : 0
    readonly property real temp: num(tempS.value)
    readonly property real gpu: Math.max(0, Math.min(1, num(gpuS.value) / 100))
    readonly property real gpuTemp: num(gpuTempS.value)
    readonly property real rx: num(rxS.value)
    readonly property real tx: num(txS.value)

    function num(v) { const n = Number(v); return isNaN(n) ? 0 : n; }

    Sensors.Sensor { id: cpuS; sensorId: "cpu/all/usage"; updateRateLimit: 1000 }
    Sensors.Sensor { id: memUsedS; sensorId: "memory/physical/used"; updateRateLimit: 2000 }
    Sensors.Sensor { id: memTotalS; sensorId: "memory/physical/total"; updateRateLimit: 30000 }
    Sensors.Sensor { id: diskUsedS; sensorId: "disk/all/used"; updateRateLimit: 30000 }
    Sensors.Sensor { id: diskTotalS; sensorId: "disk/all/total"; updateRateLimit: 30000 }
    Sensors.Sensor { id: gpuS; sensorId: "gpu/all/usage"; updateRateLimit: 2000 }
    Sensors.Sensor { id: gpuTempS; sensorId: "gpu/all/temperature"; updateRateLimit: 5000 }
    Sensors.Sensor { id: rxS; sensorId: "network/all/download"; updateRateLimit: 2000 }
    Sensors.Sensor { id: txS; sensorId: "network/all/upload"; updateRateLimit: 2000 }
    Sensors.Sensor { id: tempS; sensorId: "cpu/all/averageTemperature"; updateRateLimit: 2000 }
}
