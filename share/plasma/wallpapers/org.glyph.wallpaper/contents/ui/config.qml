import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import QtQuick.Dialogs
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    id: page

    property bool cfg_Grid
    property bool cfg_Orb
    property string cfg_Image
    property int cfg_Look
    property int cfg_Pitch
    property int cfg_Bright

    Kirigami.FormLayout {
        RowLayout {
            Kirigami.FormData.label: "Imagen:"
            QQC2.TextField {
                id: imageField
                Layout.preferredWidth: Kirigami.Units.gridUnit * 18
                placeholderText: "ninguna: solo rejilla y esfera"
                text: page.cfg_Image
                onEditingFinished: page.cfg_Image = text
            }
            QQC2.Button {
                icon.name: "document-open"
                text: "Elegir…"
                onClicked: picker.open()
            }
            QQC2.Button {
                icon.name: "edit-clear"
                text: "Quitar"
                enabled: page.cfg_Image !== ""
                onClicked: page.cfg_Image = ""
            }
        }
        QQC2.ComboBox {
            Kirigami.FormData.label: "Aspecto:"
            model: ["Puntos (matriz LED)", "Foto en gris", "Foto a color"]
            currentIndex: page.cfg_Look
            onActivated: page.cfg_Look = currentIndex
        }
        QQC2.SpinBox {
            Kirigami.FormData.label: "Tamaño del punto (px):"
            from: 4; to: 32
            value: page.cfg_Pitch
            onValueModified: page.cfg_Pitch = value
        }
        QQC2.SpinBox {
            Kirigami.FormData.label: "Brillo de la imagen (%):"
            from: 10; to: 100
            value: page.cfg_Bright
            onValueModified: page.cfg_Bright = value
        }
        Item { Kirigami.FormData.isSection: true }
        QQC2.CheckBox {
            Kirigami.FormData.label: "Detrás de la imagen:"
            text: "Rejilla de puntos"
            checked: page.cfg_Grid
            onToggled: page.cfg_Grid = checked
        }
        QQC2.CheckBox {
            text: "Esfera de semitono"
            checked: page.cfg_Orb
            onToggled: page.cfg_Orb = checked
        }
    }

    FileDialog {
        id: picker
        title: "Elegir imagen de fondo"
        nameFilters: ["Imágenes (*.png *.jpg *.jpeg *.webp *.bmp *.gif)"]
        onAccepted: page.cfg_Image = selectedFile.toString()
    }
}
