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
        readonly property int margen: 8
        readonly property int botones: 74 // lo que ocupan fijar y borrar, a la derecha de cada uno
        implicitHeight: Math.max(contentHeight + 2 * margen, 90)
        model: Motor.copias
        clip: true
        spacing: 4
        topMargin: margen; bottomMargin: margen; leftMargin: margen; rightMargin: margen
        header: Item {
            width: lista.width - 2 * lista.margen
            height: Tema.altoFila
            Text { x: 8; text: "Copiado"; color: Tema.texto; font { family: Tema.letra; pixelSize: Tema.letraGrande; weight: Font.DemiBold } }
            Boton { anchors.right: parent.right; onTocado: Motor.pedir("vaciar"); Text { text: "Vaciar"; color: Tema.tenue; font { family: Tema.letra; pixelSize: Tema.letraNormal } } }
        }
        Text { visible: !lista.count; anchors.centerIn: parent; text: "Todavía no copiaste nada"; color: Tema.tenue; font { family: Tema.letra; pixelSize: Tema.letraNormal } }
        delegate: Rectangle {
            id: copia
            required property var modelData
            width: lista.width - 2 * lista.margen
            height: modelData.imagen ? 96 : Math.min(texto.implicitHeight, 58) + 2 * texto.anchors.margins
            radius: Tema.radioCampo
            color: Qt.alpha(Tema.superficie, zona.hovered ? 1 : 0.6)
            HoverHandler { id: zona }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { Motor.pedir("pegar", { id: copia.modelData.id }); Motor.panel = ""; } }
            Text { id: texto; anchors { left: parent.left; right: parent.right; top: parent.top; margins: 9; rightMargin: lista.botones } text: copia.modelData.texto.trim(); textFormat: Text.PlainText; maximumLineCount: 3; wrapMode: Text.Wrap; elide: Text.ElideRight; color: Tema.texto; font { family: Tema.letra; pixelSize: Tema.letraNormal } }
            Image { visible: !!copia.modelData.imagen; source: copia.modelData.imagen ? "file://" + copia.modelData.imagen : ""; asynchronous: true; fillMode: Image.PreserveAspectFit; horizontalAlignment: Image.AlignLeft; anchors { fill: parent; margins: 8; rightMargin: lista.botones } sourceSize.height: 160 }
            Row {
                anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
                Boton { visible: zona.hovered || copia.modelData.fija; onTocado: Motor.pedir("fijar", { id: copia.modelData.id }); Simbolo { nombre: "view-pin-symbolic"; tinta: copia.modelData.fija ? Tema.acento : Tema.tenue; implicitSize: 15 } }
                Boton { visible: zona.hovered; onTocado: Motor.pedir("borrar", { id: copia.modelData.id }); Simbolo { nombre: "user-trash-symbolic"; tinta: Tema.tenue; implicitSize: 15 } }
            }
        }
    }
}
