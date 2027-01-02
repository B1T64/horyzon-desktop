// SPDX-License-Identifier: GPL-3.0-only
// Una moneda al aire, y cuántas veces salió cada lado desde que se prendió la PC.
import QtQuick
import qs.componentes
import qs.servicios

Column {
    id: raiz
    property color tinta: Tema.acento
    property bool cara: true
    property int caras: 0
    property int cecas: 0
    readonly property int msEnElAire: 900
    readonly property int vueltas: 5
    spacing: 8
    width: 120
    Item {
        anchors.horizontalCenter: parent.horizontalCenter
        width: 84; height: 84
        Rectangle {
            id: moneda
            property real giro: 0 // medias vueltas: en las impares se ve el otro lado
            readonly property bool deCara: Math.round(giro) % 2 === 0
            anchors.fill: parent
            radius: width / 2
            color: deCara ? "#e8c468" : "#c9ccd6"
            border { width: 5; color: Qt.darker(color, 1.18) }
            transform: Scale { origin.y: moneda.height / 2; yScale: Math.max(0.04, Math.abs(Math.cos(moneda.giro * Math.PI))) }
            Simbolo { anchors.centerIn: parent; nombre: moneda.deCara ? "face-smile-symbolic" : "starred-symbolic"; implicitSize: 36; tinta: Qt.darker(moneda.color, 2) }
        }
        NumberAnimation { id: tiro; target: moneda; property: "giro"; duration: raiz.msEnElAire; easing.type: Easing.OutCubic; onFinished: { moneda.giro = raiz.cara ? 0 : 1; if (raiz.cara) ++raiz.caras; else ++raiz.cecas; } }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (!tiro.running) { raiz.cara = Math.random() < 0.5; tiro.to = 2 * raiz.vueltas + (raiz.cara ? 0 : 1); tiro.start(); } }
    }
    Letra { anchors.horizontalCenter: parent.horizontalCenter; text: tiro.running ? "…" : raiz.caras + raiz.cecas ? (raiz.cara ? "Cara" : "Ceca") : "Tocá la moneda"; tamano: Tema.letraGrande; fuerte: true; color: raiz.caras + raiz.cecas ? raiz.tinta : Tema.tenue }
    Letra { anchors.horizontalCenter: parent.horizontalCenter; text: raiz.caras + (raiz.caras === 1 ? " cara · " : " caras · ") + raiz.cecas + (raiz.cecas === 1 ? " ceca" : " cecas"); tamano: Tema.letraMini; color: Tema.tenue }
}
