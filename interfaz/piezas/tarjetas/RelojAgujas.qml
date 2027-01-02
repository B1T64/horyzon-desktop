// SPDX-License-Identifier: GPL-3.0-only
import QtQuick
import Quickshell
import qs.servicios

Rectangle {
    id: raiz
    readonly property int horas: 12
    implicitWidth: 180
    implicitHeight: implicitWidth
    radius: width / 2
    color: Tema.vidrio
    border { width: 2; color: Tema.borde }
    SystemClock { id: reloj; precision: SystemClock.Minutes }
    Repeater { model: raiz.horas; Item { required property int index; anchors.fill: parent; rotation: index * 360 / raiz.horas; Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: 10; width: parent.index % 3 ? 2 : 4; height: parent.index % 3 ? 7 : 12; radius: 2; color: parent.index % 3 ? Tema.tenue : Tema.texto } } }
    component Aguja: Rectangle { property real vuelta; x: (raiz.width - width) / 2; y: raiz.height / 2 - height; radius: width / 2; transformOrigin: Item.Bottom; rotation: vuelta * 360; antialiasing: true }
    Aguja { width: 6; height: 48; color: Tema.texto; vuelta: (reloj.hours % raiz.horas + reloj.minutes / 60) / raiz.horas }
    Aguja { width: 4; height: 68; color: Tema.acento; vuelta: reloj.minutes / 60 }
    Rectangle { anchors.centerIn: parent; width: 12; height: width; radius: width / 2; color: Tema.segundo }
}
