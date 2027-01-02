// SPDX-License-Identifier: GPL-3.0-only
// Un botón con el ícono arriba y el nombre abajo: para elegir una herramienta de un vistazo.
import QtQuick
import qs.servicios

Rectangle {
    id: raiz
    property string icono
    property string texto
    property bool activo: false
    signal tocado
    implicitWidth: 68
    implicitHeight: 62
    radius: Tema.radioTarjeta
    color: activo ? Tema.elegido : toque.containsMouse ? Tema.sobre : "transparent"
    Behavior on color { ColorAnimation { duration: Tema.msSuave } }
    Column {
        anchors.centerIn: parent
        spacing: 7
        Simbolo { anchors.horizontalCenter: parent.horizontalCenter; nombre: raiz.icono; implicitSize: 22 }
        Letra { anchors.horizontalCenter: parent.horizontalCenter; text: raiz.texto; tamano: Tema.letraChica }
    }
    MouseArea { id: toque; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: raiz.tocado() }
}
