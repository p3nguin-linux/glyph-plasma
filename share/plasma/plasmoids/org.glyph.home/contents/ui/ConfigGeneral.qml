import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    property alias cfg_clock24: clock24.checked
    property alias cfg_blink: blink.checked
    property alias cfg_name: nameField.text
    property alias cfg_spanish: spanish.checked
    property alias cfg_lat: latField.text
    property alias cfg_lon: lonField.text

    Kirigami.FormLayout {
        QQC2.CheckBox { id: clock24; Kirigami.FormData.label: "Reloj:"; text: "Formato de 24 horas" }
        QQC2.CheckBox { id: blink; text: "Los dos puntos parpadean" }
        QQC2.CheckBox { id: spanish; Kirigami.FormData.label: "Idioma:"; text: "Textos en español (por defecto, inglés como el original)" }
        QQC2.TextField { id: latField; Kirigami.FormData.label: "Clima, latitud:"; placeholderText: "vacío = por tu IP" }
        QQC2.TextField { id: lonField; Kirigami.FormData.label: "Clima, longitud:"; placeholderText: "vacío = por tu IP" }
        QQC2.TextField { id: nameField; Kirigami.FormData.label: "Nombre en el saludo:"; placeholderText: "vacío = tu usuario" }
    }
}
