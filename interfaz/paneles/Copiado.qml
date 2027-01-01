// SPDX-License-Identifier: GPL-3.0-only
import QtQuick
import qs.componentes
import qs.servicios

Panel {
    nombre: "copiado"
    ancho: 420
    lado: Qt.AlignRight
    ListView {
        id: lista
        implicitHeight: Math.max(contentHeight + 16, 90)
        model: Motor.copias
        clip: true
        spacing: 4
        topMargin: 8; bottomMargin: 8; leftMargin: 8; rightMargin: 8
        header: Item {
            width: lista.width - 16
            height: 34
            Text { x: 8; text: "Copiado"; color: Tema.texto; font { family: Tema.letra; pixelSize: 15; weight: Font.DemiBold } }
            Boton { anchors.right: parent.right; onTocado: Motor.pedir("vaciar"); Text { text: "Vaciar"; color: Tema.tenue; font { family: Tema.letra; pixelSize: 13 } } }
        }
        Text { visible: !lista.count; anchors.centerIn: parent; text: "Todavía no copiaste nada"; color: Tema.tenue; font { family: Tema.letra; pixelSize: 13 } }
        delegate: Rectangle {
            id: copia
            required property var modelData
            width: lista.width - 16
            height: modelData.imagen ? 96 : Math.min(texto.implicitHeight, 58) + 18
            radius: 11
            color: Qt.alpha(Tema.superficie, zona.hovered ? 1 : 0.6)
            HoverHandler { id: zona }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { Motor.pedir("pegar", { id: copia.modelData.id }); Motor.panel = ""; } }
            Text { id: texto; anchors { left: parent.left; right: parent.right; top: parent.top; margins: 9; rightMargin: 74 } text: copia.modelData.texto.trim(); textFormat: Text.PlainText; maximumLineCount: 3; wrapMode: Text.Wrap; elide: Text.ElideRight; color: Tema.texto; font { family: Tema.letra; pixelSize: 13 } }
            Image { visible: !!copia.modelData.imagen; source: copia.modelData.imagen ? "file://" + copia.modelData.imagen : ""; asynchronous: true; fillMode: Image.PreserveAspectFit; horizontalAlignment: Image.AlignLeft; anchors { fill: parent; margins: 8; rightMargin: 74 } sourceSize.height: 160 }
            Row {
                anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
                Boton { visible: zona.hovered || copia.modelData.fija; onTocado: Motor.pedir("fijar", { id: copia.modelData.id }); Simbolo { nombre: "view-pin-symbolic"; tinta: copia.modelData.fija ? Tema.acento : Tema.tenue; implicitSize: 15 } }
                Boton { visible: zona.hovered; onTocado: Motor.pedir("borrar", { id: copia.modelData.id }); Simbolo { nombre: "user-trash-symbolic"; tinta: Tema.tenue; implicitSize: 15 } }
            }
        }
    }
}
