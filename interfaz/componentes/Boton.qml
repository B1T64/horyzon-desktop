// SPDX-License-Identifier: GPL-3.0-only
import QtQuick
import qs.servicios

Rectangle {
    id: raiz
    default property alias contenido: caja.data
    property bool activo
    property alias encima: zona.containsMouse
    property color fondoActivo: Qt.alpha(Tema.acento, 0.28)
    signal tocado(var boton)
    signal rueda(int pasos)
    implicitHeight: 28
    implicitWidth: caja.childrenRect.width + 16
    radius: height / 2
    color: activo ? fondoActivo : zona.containsMouse ? Qt.alpha(Tema.texto, 0.1) : "transparent"
    Behavior on color { ColorAnimation { duration: 120 } }
    Item { id: caja; anchors.centerIn: parent; width: childrenRect.width; height: childrenRect.height }
    MouseArea {
        id: zona
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
        onClicked: e => raiz.tocado(e.button)
        onWheel: e => { const n = Muesca.sumar(e.angleDelta.y); if (n) raiz.rueda(n); }
    }
}
