// SPDX-License-Identifier: GPL-3.0-only
import QtQuick
import Quickshell
import qs.componentes
import qs.servicios

Column {
    id: raiz
    width: 260
    spacing: 10
    SystemClock { id: reloj; precision: SystemClock.Minutes }
    readonly property date d: reloj.date
    readonly property int delMes: new Date(d.getFullYear(), d.getMonth() + 1, 0).getDate()
    readonly property real dia: (d.getHours() * 60 + d.getMinutes()) / 1440
    readonly property real ano: (new Date(d.getFullYear(), d.getMonth(), d.getDate()) - new Date(d.getFullYear(), 0, 1)) / (new Date(d.getFullYear() + 1, 0, 1) - new Date(d.getFullYear(), 0, 1))
    Repeater {
        model: [["Hoy", raiz.dia], ["Este mes", (raiz.d.getDate() - 1 + raiz.dia) / raiz.delMes], ["Este año", raiz.ano]]
        Item {
            required property var modelData
            width: raiz.width; height: 26
            Letra { text: parent.modelData[0]; tamano: 12; color: Tema.tenue }
            Letra { anchors.right: parent.right; text: Catalogo.pc(parent.modelData[1]); tamano: 12 }
            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 6; radius: 3; color: Qt.alpha(Tema.texto, 0.12); Rectangle { width: Math.max(6, parent.width * parent.parent.modelData[1]); height: 6; radius: 3; color: Tema.acento } }
        }
    }
}
