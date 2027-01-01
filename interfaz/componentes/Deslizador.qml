// SPDX-License-Identifier: GPL-3.0-only
import QtQuick
import qs.servicios

Item {
    id: raiz
    property real valor: 0
    signal cambiado(real nuevo)
    implicitHeight: 24
    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width; height: 6; radius: 3
        color: Qt.alpha(Tema.texto, 0.14)
        Rectangle { width: Math.max(6, parent.width * Math.min(1, raiz.valor)); height: 6; radius: 3; color: Tema.acento }
    }
    Rectangle { x: (raiz.width - width) * Math.min(1, raiz.valor); anchors.verticalCenter: parent.verticalCenter; width: 14; height: 14; radius: 7; color: Tema.texto; scale: zona.containsMouse || zona.pressed ? 1.2 : 1 }
    MouseArea {
        id: zona
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        function poner(x: real): void { raiz.cambiado(Math.max(0, Math.min(1, (x - 7) / (width - 14)))); }
        onPressed: e => poner(e.x)
        onPositionChanged: e => { if (pressed) poner(e.x); }
        onWheel: e => { const n = Muesca.sumar(e.angleDelta.y); if (n) raiz.cambiado(Math.max(0, Math.min(1, raiz.valor + n * 0.05))); }
    }
}
