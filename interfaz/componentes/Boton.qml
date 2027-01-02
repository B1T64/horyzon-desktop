// SPDX-License-Identifier: GPL-3.0-only
import QtQuick
import qs.servicios

Rectangle {
    id: raiz
    default property alias contenido: caja.data
    property bool activo
    property bool relleno // con fondo propio, aunque no esté prendido ni tenga el mouse encima
    property alias encima: zona.containsMouse
    property color fondoActivo: Tema.elegido
    property bool seguido // se aprieta varias veces rápido: pasar de tema, de mes, sumar minutos
    signal tocado(var boton)
    signal rueda(int pasos)
    readonly property int aire: 8 // de cada lado
    implicitHeight: Tema.altoPieza
    implicitWidth: caja.childrenRect.width + 2 * aire
    radius: height / 2
    color: activo ? fondoActivo : relleno ? (encima ? Tema.superficie : Tema.tarjeta) : encima ? Tema.sobre : "transparent"
    Behavior on color { ColorAnimation { duration: Tema.msSuave } }
    Item { id: caja; anchors.centerIn: parent; width: childrenRect.width; height: childrenRect.height }
    MouseArea {
        id: zona
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
        onClicked: e => raiz.tocado(e.button)
        // Un doble clic cuenta como uno: si no, el segundo confirmaba "Apagar", cerraba otra ventana o cerraba el panel recién abierto.
        onDoubleClicked: e => { if (raiz.seguido || e.button !== Qt.LeftButton) raiz.tocado(e.button); }
        onWheel: e => { const n = Muesca.sumar(e.angleDelta.y); if (n) raiz.rueda(n); }
    }
}
