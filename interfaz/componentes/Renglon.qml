// SPDX-License-Identifier: GPL-3.0-only
// Un ajuste: el nombre y su explicación a la izquierda, y lo que se toca a la derecha. El ancho lo pone quien lo usa.
import QtQuick
import qs.servicios

Item {
    id: raiz
    property string texto
    property string detalle
    default property alias contenido: derecha.data
    readonly property int separa: 16
    height: Math.max(derecha.childrenRect.height, rotulos.height)
    Column {
        id: rotulos
        anchors.verticalCenter: parent.verticalCenter
        width: raiz.width - derecha.width - raiz.separa
        Letra { text: raiz.texto; tamano: Tema.letraMedia }
        Letra { visible: text; width: parent.width; text: raiz.detalle; tamano: Tema.letraChica; color: Tema.tenue }
    }
    Item { id: derecha; anchors { right: parent.right; verticalCenter: parent.verticalCenter } width: childrenRect.width; height: childrenRect.height }
}
