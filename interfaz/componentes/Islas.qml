// SPDX-License-Identifier: GPL-3.0-only
// Lo que se ve y se toca del plano detrás de las ventanas: arrastrar lo vacío mueve la vista; arrastrar el nombre de una isla la lleva entera.
// Arrastrar nunca acerca ni aleja. IDEA de driftwm (GPL-3.0-or-later).
import QtQuick
import Quickshell
import qs.servicios

Item {
    id: raiz
    readonly property int altoNombre: 26
    readonly property int renglon: 36 // lo que el motor deja arriba de las ventanas de una isla, en puntos del plano
    MouseArea {
        anchors.fill: parent
        property point desde
        property var antes: null
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        cursorShape: pressed ? Qt.ClosedHandCursor : Qt.ArrowCursor
        onPressed: e => { desde = Qt.point(e.x, e.y); antes = Lienzo.camara; }
        onPositionChanged: e => { if (e.buttons & Qt.LeftButton) Lienzo.mirar(antes.x + (width / 2 + desde.x - e.x) / antes.zoom, antes.y + (height / 2 + desde.y - e.y) / antes.zoom, false); }
        onDoubleClicked: e => { if (e.button === Qt.MiddleButton) Lienzo.isla("todo", Lienzo.grupo.id); } // como sobre una ventana, que la acerca
    }
    Repeater {
        model: ScriptModel { values: Lienzo.islas; objectProp: "id" }
        Rectangle {
            id: isla
            required property var modelData
            x: (modelData.x - Lienzo.vista.x) * Lienzo.zoom; y: (modelData.y - Lienzo.vista.y) * Lienzo.zoom
            width: modelData.ancho * Lienzo.zoom; height: modelData.alto * Lienzo.zoom
            radius: Tema.radio
            color: Qt.alpha(Tema.segundo, 0.1)
            border { width: 1; color: Qt.alpha(Tema.segundo, zona.containsMouse || zona.pressed ? 0.9 : 0.4) }
            // De lejos el nombre no se achica: queda apoyado en las ventanas y se sale del recuadro para arriba.
            Rectangle {
                x: Tema.juntas; y: (raiz.renglon * Lienzo.zoom) - height - 4
                width: Math.min(nombre.implicitWidth + 2 * Tema.radioFila, Math.max(raiz.altoNombre * 2, isla.width - 2 * x)); height: raiz.altoNombre
                radius: height / 2
                color: zona.containsMouse || zona.pressed ? Tema.segundo : Tema.vidrio
                Behavior on color { ColorAnimation { duration: Tema.msSuave } }
                Letra { id: nombre; anchors { fill: parent; leftMargin: Tema.radioFila; rightMargin: Tema.radioFila } verticalAlignment: Text.AlignVCenter; text: isla.modelData.nombre; fuerte: true; color: zona.containsMouse || zona.pressed ? Tema.fondo : Tema.segundo }
                MouseArea {
                    id: zona
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                    property point desde // adónde del recuadro se la agarró, en puntos del plano
                    function lugar(e: var): point { const p = mapToItem(raiz, e.x, e.y); return Qt.point(Lienzo.vista.x + p.x / Lienzo.zoom, Lienzo.vista.y + p.y / Lienzo.zoom); }
                    onPressed: e => { const p = lugar(e); desde = Qt.point(p.x - isla.modelData.x, p.y - isla.modelData.y); }
                    onPositionChanged: e => { if (!(e.buttons & Qt.LeftButton)) return; const p = lugar(e); Lienzo.isla("mover", isla.modelData.id, { x: p.x - desde.x, y: p.y - desde.y }); }
                    onClicked: e => { if (e.button === Qt.RightButton) { const p = mapToItem(raiz, e.x, e.y); Lienzo.menu(isla.modelData, p.x, p.y); } }
                    onDoubleClicked: Lienzo.isla("ver", isla.modelData.id)
                }
            }
        }
    }
}
