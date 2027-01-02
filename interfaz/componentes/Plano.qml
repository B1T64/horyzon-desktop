// SPDX-License-Identifier: GPL-3.0-only
// Botón con el dibujo de cómo van a quedar las ventanas. Cada parte es [x, y, ancho, alto], de 0 a 1.
import QtQuick
import qs.servicios

Boton {
    id: raiz
    property var partes: []
    property string rotulo
    readonly property size dibujo: Qt.size(58, 34)
    implicitHeight: 74
    radius: Tema.radioCuadro
    color: encima ? Qt.alpha(Tema.acento, 0.22) : Tema.tarjeta
    Column {
        spacing: 7
        Item {
            anchors.horizontalCenter: parent.horizontalCenter
            width: raiz.dibujo.width; height: raiz.dibujo.height
            Repeater {
                model: raiz.partes
                Rectangle {
                    required property var modelData
                    required property int index
                    x: modelData[0] * raiz.dibujo.width + 1; y: modelData[1] * raiz.dibujo.height + 1
                    width: modelData[2] * raiz.dibujo.width - 2; height: modelData[3] * raiz.dibujo.height - 2
                    radius: 3
                    color: index ? Qt.alpha(Tema.tenue, 0.45) : Tema.acento
                }
            }
        }
        Letra { anchors.horizontalCenter: parent.horizontalCenter; text: raiz.rotulo; tamano: Tema.letraChica }
    }
}
