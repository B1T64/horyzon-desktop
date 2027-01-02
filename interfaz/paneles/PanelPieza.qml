// SPDX-License-Identifier: GPL-3.0-only
// El menú de una pieza que se puso en la barra como ícono: trae solo esa pieza.
import QtQuick
import qs.componentes
import qs.servicios

Panel {
    id: raiz
    readonly property string pid: Motor.panel.startsWith("pieza:") ? Motor.panel.slice(6) : ""
    property int medida: 300
    nombre: "pieza"
    abierto: pid !== ""
    ancho: medida
    lado: Qt.AlignRight
    Item {
        id: caja
        implicitHeight: pieza.height + 2 * pieza.y
        Pieza { id: pieza; x: 16; y: 16; donde: "menu"; pid: raiz.pid; onWidthChanged: raiz.medida = width + 2 * x; Component.onCompleted: raiz.medida = width + 2 * x }
    }
}
