// SPDX-License-Identifier: GPL-3.0-only
import QtQuick
import Quickshell
import qs
import qs.componentes

Rectangle {
    id: raiz
    implicitWidth: 180
    implicitHeight: 180
    radius: 90
    color: Tema.vidrio
    border { width: 2; color: Tema.borde }
    SystemClock { id: reloj; precision: SystemClock.Minutes }
    Repeater { model: 12; Item { required property int index; anchors.fill: parent; rotation: index * 30; Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: 10; width: parent.index % 3 ? 2 : 4; height: parent.index % 3 ? 7 : 12; radius: 2; color: parent.index % 3 ? Tema.tenue : Tema.texto } } }
    component Aguja: Rectangle { property real vuelta; x: 90 - width / 2; y: 90 - height; radius: width / 2; transformOrigin: Item.Bottom; rotation: vuelta * 360; antialiasing: true }
    Aguja { width: 6; height: 48; color: Tema.texto; vuelta: (reloj.hours % 12 + reloj.minutes / 60) / 12 }
    Aguja { width: 4; height: 68; color: Tema.acento; vuelta: reloj.minutes / 60 }
    Rectangle { anchors.centerIn: parent; width: 12; height: 12; radius: 6; color: Tema.segundo }
}
