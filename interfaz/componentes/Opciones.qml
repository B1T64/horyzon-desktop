// SPDX-License-Identifier: GPL-3.0-only
// Una fila de opciones: se elige una.
import QtQuick
import qs.servicios

Row {
    id: raiz
    property var lista: [] // { t: texto, v: valor }
    property var valor
    signal elegido(var v)
    spacing: 4
    Repeater {
        model: raiz.lista
        Boton {
            required property var modelData
            activo: modelData.v === raiz.valor
            color: activo ? fondoActivo : Qt.alpha(Tema.superficie, encima ? 1 : 0.7)
            implicitWidth: rotulo.implicitWidth + 24
            onTocado: raiz.elegido(modelData.v)
            Letra { id: rotulo; text: parent.parent.modelData.t }
        }
    }
}
