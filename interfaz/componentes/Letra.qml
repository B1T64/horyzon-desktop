// SPDX-License-Identifier: GPL-3.0-only
import QtQuick
import qs.servicios

Text {
    property int tamano: Tema.letraNormal
    property bool fuerte
    color: Tema.texto
    font { family: Tema.letra; pixelSize: tamano; weight: fuerte ? Font.DemiBold : Font.Medium }
    elide: Text.ElideRight
    textFormat: Text.PlainText
}
