// SPDX-License-Identifier: GPL-3.0-only
// Cuánto va de algo, de 0 a 1: una raya con una parte pintada.
import QtQuick
import qs.servicios

Rectangle {
    id: raiz
    property real valor: 0
    property alias tinta: lleno.color
    height: 8
    radius: height / 2
    color: Qt.alpha(Tema.texto, 0.12)
    Rectangle { id: lleno; width: Math.max(height, parent.width * raiz.valor); height: parent.height; radius: height / 2; color: Tema.acento }
}
