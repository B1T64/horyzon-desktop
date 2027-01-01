// SPDX-License-Identifier: GPL-3.0-only
import QtQuick
import qs.servicios
import qs.servicios.equipo

Row {
    id: raiz
    property int alto: 16
    property int ancho: 2
    property bool espejo: false // graves al medio, agudos a los costados
    spacing: ancho
    height: alto
    Repeater {
        model: raiz.espejo ? 20 : 10
        Rectangle {
            required property int index
            readonly property int banda: !raiz.espejo ? index : index < 10 ? 9 - index : index - 10
            anchors.verticalCenter: parent.verticalCenter
            width: raiz.ancho
            radius: width / 2
            height: Math.max(width, Math.round(raiz.alto * Sonido.rayas[banda] / 24))
            color: Qt.tint(Tema.segundo, Qt.alpha(Tema.acento, banda / 9))
        }
    }
}
