// SPDX-License-Identifier: GPL-3.0-only
// Un renglón de una lista: ícono, nombre y, a la derecha, cómo está.
import QtQuick
import qs.servicios

Boton {
    id: fila
    property string icono
    property string texto
    property string detalle
    width: Tema.anchoUtil
    implicitHeight: Tema.altoFila
    radius: Tema.radioFila
    Item {
        width: fila.width - 20; height: 20
        Simbolo { id: fi; nombre: fila.icono; implicitSize: 16; anchors.verticalCenter: parent.verticalCenter; tinta: fila.activo ? Tema.acento : Tema.texto }
        Letra { anchors { left: fi.right; leftMargin: 10; right: fd.left; rightMargin: 8; verticalCenter: parent.verticalCenter } text: fila.texto }
        Letra { id: fd; anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: fila.detalle; color: Tema.tenue; tamano: Tema.letraChica }
    }
}
