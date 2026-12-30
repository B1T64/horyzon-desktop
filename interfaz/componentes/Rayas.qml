// SPDX-License-Identifier: GPL-3.0-only
import QtQuick
import qs

Row {
    id: raiz
    property int alto: 16
    property int ancho: 2
    spacing: ancho
    height: alto
    Repeater {
        model: 10
        Rectangle {
            required property int index
            anchors.verticalCenter: parent.verticalCenter
            width: raiz.ancho
            radius: width / 2
            height: Math.max(width, Math.round(raiz.alto * Sonido.rayas[index] / 24))
            color: Qt.tint(Tema.segundo, Qt.alpha(Tema.acento, index / 9))
        }
    }
}
