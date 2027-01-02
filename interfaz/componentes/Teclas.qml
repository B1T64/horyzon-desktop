// SPDX-License-Identifier: GPL-3.0-only
// Una combinación de teclas, dibujada tecla por tecla.
import QtQuick
import qs.servicios

Row {
    id: raiz
    property var teclas: []
    spacing: 4
    Repeater {
        model: raiz.teclas
        Rectangle { required property string modelData; width: Math.max(26, letra.implicitWidth + 14); height: 24; radius: 6; color: Tema.superficie; border { width: 1; color: Tema.borde } Letra { id: letra; anchors.centerIn: parent; text: parent.modelData; tamano: Tema.letraChica } }
    }
}
