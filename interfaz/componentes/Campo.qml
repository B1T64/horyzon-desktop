// SPDX-License-Identifier: GPL-3.0-only
import QtQuick
import qs

Rectangle {
    id: raiz
    property alias texto: entrada.text
    property alias modo: entrada.echoMode
    property alias entrada: entrada
    property string vacio
    signal aceptado
    implicitHeight: 40
    radius: 11
    color: Qt.alpha(Tema.superficie, 0.8)
    border { width: 1; color: entrada.activeFocus ? Tema.acento : "transparent" }
    TextInput {
        id: entrada
        anchors { left: parent.left; right: parent.right; margins: 14; verticalCenter: parent.verticalCenter }
        color: Tema.texto
        selectionColor: Tema.acento
        clip: true
        passwordCharacter: "●"
        font { family: Tema.letra; pixelSize: 15 }
        onAccepted: raiz.aceptado()
        Letra { visible: !entrada.text; text: raiz.vacio; color: Tema.tenue; tamano: 15 }
    }
}
