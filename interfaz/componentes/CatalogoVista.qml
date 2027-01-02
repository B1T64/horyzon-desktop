// SPDX-License-Identifier: GPL-3.0-only
// Todo lo que se puede agregar, por categoría o buscando. Un clic lo pone donde hiciste clic derecho; también se arrastra.
import QtQuick
import Quickshell
import qs.servicios

Vidrio {
    id: raiz
    required property var mesa
    property string categoria: "sonido"
    readonly property var lista: buscar.texto.trim() ? Catalogo.buscar(buscar.texto) : Catalogo.suyas(categoria)
    readonly property size casilla: Qt.size(130, 104) // entran cuatro por renglón
    width: 760
    height: 520
    x: Math.max(Diseno.margen, Math.min(mesa.width - width - Diseno.margen, (mesa.agregar?.x ?? 0) + Diseno.margen))
    y: Math.max(Diseno.margen, Math.min(mesa.height - height - Diseno.margen, (mesa.agregar?.y ?? 0) + Diseno.margen))
    color: Qt.alpha(Tema.fondo, 0.95)
    onVisibleChanged: { buscar.texto = ""; if (visible) { Complementos.mirar(); buscar.entrada.forceActiveFocus(); } else mesa.forceActiveFocus(); }
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
    Letra { x: 20; y: 18; text: "Agregar"; tamano: Tema.letraTitulo; fuerte: true }
    Campo { id: buscar; anchors { right: parent.right; top: parent.top; margins: 12 } width: 300; implicitHeight: Tema.altoFila; vacio: "Buscar"; onAceptado: if (raiz.lista.length) raiz.mesa.sumar(raiz.lista[0]) }
    Column {
        id: lados
        x: 12; y: 58
        width: 196
        spacing: 2
        Repeater {
            model: Catalogo.categorias
            Fila {
                required property var modelData
                width: lados.width
                icono: modelData.i
                texto: modelData.n
                activo: raiz.categoria === modelData.c && !buscar.texto
                onTocado: { buscar.texto = ""; raiz.categoria = modelData.c; }
            }
        }
    }
    GridView {
        anchors { left: lados.right; leftMargin: 12; right: parent.right; rightMargin: 8; top: lados.top; bottom: parent.bottom; bottomMargin: 10 }
        clip: true
        cellWidth: raiz.casilla.width
        cellHeight: raiz.casilla.height
        model: ScriptModel { values: raiz.lista }
        delegate: Item {
            id: celda
            required property string modelData
            readonly property var c: Catalogo.de(modelData)
            // Lo que ya está puesto se ve apagado: elegirlo lo trae para acá.
            readonly property bool puesta: !c?.varias && Diseno.zona(modelData) !== ""
            width: raiz.casilla.width; height: raiz.casilla.height
            Rectangle {
                anchors { fill: parent; margins: 4 }
                radius: Tema.radioCuadro
                color: Tema.tarjeta
                Icono { visible: !!celda.c?.app; nombre: celda.c?.app ?? ""; implicitSize: 38; anchors.horizontalCenter: parent.horizontalCenter; y: 12 }
                Simbolo { visible: !celda.c?.app; nombre: celda.c?.i ?? ""; implicitSize: 26; anchors.horizontalCenter: parent.horizontalCenter; y: 18; tinta: celda.puesta ? Tema.tenue : Tema.acento }
                Letra { anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 7 } horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; maximumLineCount: 2; tamano: Tema.letraChica; text: celda.c?.n ?? ""; color: celda.puesta ? Tema.tenue : Tema.texto }
                Simbolo { visible: celda.puesta; nombre: "object-select-symbolic"; implicitSize: 12; tinta: Tema.segundo; anchors { right: parent.right; top: parent.top; margins: 8 } }
                Agarre { mesa: raiz.mesa; pid: celda.modelData; de: "catalogo" }
            }
        }
    }
}
