// SPDX-License-Identifier: GPL-3.0-only
import QtQuick
import qs.componentes

Panel {
    nombre: "avisos"
    ancho: 420
    ListView {
        id: lista
        implicitHeight: Math.max(contentHeight + 16, 100)
        model: Avisos.lista
        clip: true
        spacing: 6
        topMargin: 8; bottomMargin: 8; leftMargin: 8; rightMargin: 8
        header: Item {
            width: lista.width - 16
            height: 38
            Text { x: 8; y: 5; text: "Avisos"; color: Tema.texto; font { family: Tema.letra; pixelSize: 15; weight: Font.DemiBold } }
            Row {
                anchors.right: parent.right
                spacing: 4
                Boton { activo: Avisos.noMolestar; onTocado: Avisos.noMolestar = !Avisos.noMolestar; Text { text: "No molestar"; color: Tema.texto; font { family: Tema.letra; pixelSize: 13 } } }
                Boton { onTocado: Avisos.vaciar(); Text { text: "Vaciar"; color: Tema.tenue; font { family: Tema.letra; pixelSize: 13 } } }
            }
        }
        Text { visible: !lista.count; anchors.centerIn: parent; anchors.verticalCenterOffset: 14; text: "No hay avisos"; color: Tema.tenue; font { family: Tema.letra; pixelSize: 13 } }
        delegate: Aviso { required property var modelData; aviso: modelData; width: lista.width - 16; onCerrado: modelData.dismiss() }
    }
}
