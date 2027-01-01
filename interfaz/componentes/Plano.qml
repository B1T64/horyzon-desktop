// SPDX-License-Identifier: GPL-3.0-only
// Botón con el dibujo de cómo van a quedar las ventanas. Cada parte es [x, y, ancho, alto], de 0 a 1.
import QtQuick
import qs.servicios

Boton {
    id: raiz
    property var partes: []
    property string rotulo
    implicitHeight: 74
    radius: 12
    color: encima ? Qt.alpha(Tema.acento, 0.22) : Qt.alpha(Tema.superficie, 0.7)
    Column {
        spacing: 7
        Item {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 58; height: 34
            Repeater {
                model: raiz.partes
                Rectangle {
                    required property var modelData
                    required property int index
                    x: modelData[0] * 58 + 1; y: modelData[1] * 34 + 1
                    width: modelData[2] * 58 - 2; height: modelData[3] * 34 - 2
                    radius: 3
                    color: index ? Qt.alpha(Tema.tenue, 0.45) : Tema.acento
                }
            }
        }
        Letra { anchors.horizontalCenter: parent.horizontalCenter; text: raiz.rotulo; tamano: 12 }
    }
}
