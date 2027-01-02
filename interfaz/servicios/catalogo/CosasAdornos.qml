// SPDX-License-Identifier: GPL-3.0-only
// Adornos. Qué quiere decir cada letra está en Catalogo.qml.
import QtQuick

QtObject {
    readonly property var cosas: ({
        foto: { c: "adornos", n: "Foto", i: "image-x-generic-symbolic", tarjeta: "Foto", sinVidrio: true, varias: true, soloSuelta: true },
        separador: { c: "adornos", n: "Rayita que separa", i: "view-more-symbolic", barra: "BarraSeparador", varias: true, soloBarra: true },
        espacio: { c: "adornos", n: "Espacio vacío", i: "format-indent-more-symbolic", barra: "BarraEspacio", varias: true, soloBarra: true }
    })
}
