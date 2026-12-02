import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    property alias cfg_clock24: clock24.checked
    property alias cfg_showDate: showDate.checked

    Kirigami.FormLayout {
        QQC2.CheckBox { id: clock24; Kirigami.FormData.label: "Reloj:"; text: "Formato de 24 horas" }
        QQC2.CheckBox { id: showDate; text: "Mostrar día y fecha bajo la hora" }
    }
}
