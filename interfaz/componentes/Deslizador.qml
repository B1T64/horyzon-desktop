// SPDX-License-Identifier: GPL-3.0-only
import QtQuick
import qs.servicios

Item {
    id: raiz
    property real valor: 0
    signal cambiado(real nuevo)
    readonly property int perilla: 14
    implicitHeight: 24
    Nivel { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 6; valor: Math.min(1, raiz.valor); color: Qt.alpha(Tema.texto, 0.14) }
    Rectangle { x: (raiz.width - width) * Math.min(1, raiz.valor); anchors.verticalCenter: parent.verticalCenter; width: raiz.perilla; height: width; radius: width / 2; color: Tema.texto; scale: zona.containsMouse || zona.pressed ? 1.2 : 1 }
    MouseArea {
        id: zona
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        function poner(x: real): void { raiz.cambiado(Math.max(0, Math.min(1, (x - raiz.perilla / 2) / (width - raiz.perilla)))); }
        onPressed: e => poner(e.x)
        onPositionChanged: e => { if (pressed) poner(e.x); }
        onWheel: e => { const n = Muesca.sumar(e.angleDelta.y); if (n) raiz.cambiado(Math.max(0, Math.min(1, raiz.valor + n * Muesca.paso))); }
    }
}
