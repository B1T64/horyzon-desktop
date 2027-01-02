// SPDX-License-Identifier: GPL-3.0-only
import QtQuick
import qs.componentes
import qs.piezas.tarjetas

Panel {
    nombre: "notas"
    ancho: 460
    lado: Qt.AlignRight
    Item { focus: true; implicitHeight: papel.height + 2 * papel.y; Papel { id: papel; x: 16; y: 16; donde: "menu" } }
}
