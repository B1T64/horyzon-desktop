// SPDX-License-Identifier: GPL-3.0-only
// Cada tanto avisa que mires lejos. Un anillo muestra cuánto llevás mirando la pantalla. El tiempo lo lleva Recordatorios.qml.
import QtQuick
import qs.componentes
import qs.servicios

Row {
    id: raiz
    property color tinta: Tema.acento
    readonly property real va: Math.min(1, Recordatorios.llevo / Recordatorios.cada)
    readonly property int faltan: Math.max(0, Recordatorios.cada - Recordatorios.llevo)
    spacing: 14
    Anillo { va: raiz.va; tinta: raiz.tinta; width: 58; Simbolo { anchors.centerIn: parent; nombre: "view-reveal-symbolic"; implicitSize: 22; tinta: raiz.tinta } }
    Column {
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2
        Letra { text: "Descanso de la vista"; fuerte: true }
        Letra { text: raiz.faltan ? "En " + raiz.faltan + " min" : "Ahora"; color: Tema.tenue }
        Boton { x: -8; onTocado: Recordatorios.llevo = 0; Letra { text: "Ya descansé"; tamano: Tema.letraChica; color: raiz.tinta } }
    }
}
