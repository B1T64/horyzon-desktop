// SPDX-License-Identifier: GPL-3.0-only
import QtQuick
import qs.servicios

Rectangle {
    id: raiz
    property alias texto: entrada.text
    property alias modo: entrada.echoMode
    property alias entrada: entrada
    property string vacio
    signal aceptado
    property bool mayusculas: false // Bloq Mayús: se nota por la letra que llega, Qt no lo cuenta
    implicitHeight: 40
    radius: 11
    color: Qt.alpha(Tema.superficie, 0.8)
    border { width: 1; color: entrada.activeFocus ? Tema.acento : "transparent" }
    MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onPressed: entrada.forceActiveFocus() }
    TextInput {
        id: entrada
        anchors { left: parent.left; right: parent.right; margins: 14; verticalCenter: parent.verticalCenter }
        color: Tema.texto
        selectionColor: Tema.acento
        clip: true
        passwordCharacter: "●"
        font { family: Tema.letra; pixelSize: 15 }
        onAccepted: raiz.aceptado()
        Keys.onPressed: e => {
            const letra = /^[a-zñ]$/i.test(e.text), alta = e.text !== e.text.toLowerCase();
            if (letra) raiz.mayusculas = alta !== !!(e.modifiers & Qt.ShiftModifier);
            else if (e.key === Qt.Key_CapsLock) raiz.mayusculas = false;
            e.accepted = false;
        }
        Letra { visible: !entrada.text; text: raiz.vacio; color: Tema.tenue; tamano: 15 }
    }
    Letra { visible: raiz.mayusculas && raiz.modo === TextInput.Password; anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } text: "Bloq Mayús"; tamano: 12; fuerte: true; color: Tema.alerta }
}
