// SPDX-License-Identifier: GPL-3.0-only
// Todo lo que se puede agregar, por categoría o buscando. Un clic lo pone donde hiciste clic derecho; también se arrastra.
// Las tarjetas se ven como van a quedar: son las de verdad, achicadas. Solo existen las que están a la vista, y al cerrar se van.
import QtQuick
import Quickshell
import qs.servicios

Vidrio {
    id: raiz
    required property var mesa
    property string categoria: "sonido"
    readonly property var lista: buscar.texto.trim() ? Catalogo.buscar(buscar.texto) : Catalogo.suyas(categoria)
    readonly property size casilla: Qt.size(177, 146) // entran tres por renglón
    readonly property int pie: 24 // el renglón del nombre
    width: 760
    height: Math.min(620, mesa.height - 2 * Diseno.margen)
    x: Math.max(Diseno.margen, Math.min(mesa.width - width - Diseno.margen, (mesa.agregar?.x ?? 0) + Diseno.margen))
    y: Math.max(Diseno.margen, Math.min(mesa.height - height - Diseno.margen, (mesa.agregar?.y ?? 0) + Diseno.margen))
    color: Qt.alpha(Tema.fondo, 0.95)
    onListaChanged: Qt.callLater(grilla.positionViewAtBeginning)
    onVisibleChanged: { buscar.texto = ""; if (visible) { Complementos.mirar(); buscar.entrada.forceActiveFocus(); } else mesa.forceActiveFocus(); }
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
    Letra { x: 20; y: 18; text: "Agregar"; tamano: Tema.letraTitulo; fuerte: true }
    Campo { id: buscar; anchors { right: parent.right; top: parent.top; margins: 12 } width: 300; implicitHeight: Tema.altoFila; vacio: "Buscar"; onAceptado: if (raiz.lista.length) raiz.mesa.sumar(raiz.lista[0]) }
    ListView {
        id: lados
        width: 196
        anchors { left: parent.left; leftMargin: 12; top: parent.top; topMargin: 58; bottom: parent.bottom; bottomMargin: 10 }
        clip: true
        spacing: 2
        boundsBehavior: Flickable.StopAtBounds
        model: Catalogo.categorias
        delegate: Fila {
            required property var modelData
            width: lados.width
            icono: modelData.i
            texto: modelData.n
            activo: raiz.categoria === modelData.c && !buscar.texto
            onTocado: { buscar.texto = ""; raiz.categoria = modelData.c; }
        }
    }
    GridView {
        id: grilla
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
            readonly property bool muestra: !!c?.tarjeta && !Complementos.es(modelData) // las de otros no se prenden solo por mirarlas
            width: raiz.casilla.width; height: raiz.casilla.height
            Rectangle {
                id: marco
                anchors { fill: parent; margins: 4 }
                radius: Tema.radioCuadro
                color: Tema.tarjeta
                clip: true
                Loader {
                    id: foto
                    readonly property real cabe: item ? Math.min(1, (marco.width - 12) / Math.max(1, item.width), (marco.height - raiz.pie - 14) / Math.max(1, item.height)) : 1
                    active: celda.muestra && raiz.visible
                    asynchronous: true
                    enabled: false
                    scale: cabe
                    opacity: celda.puesta ? Tema.apagado : 1
                    x: (marco.width - width) / 2
                    y: (marco.height - raiz.pie - height) / 2 + 2
                    sourceComponent: Pieza { pid: celda.modelData; donde: "fondo"; mesa: raiz.mesa; enCatalogo: true }
                }
                readonly property bool conFoto: foto.item?.llena ?? false
                Icono { visible: !!celda.c?.app; nombre: celda.c?.app ?? ""; implicitSize: 48; anchors.horizontalCenter: parent.horizontalCenter; y: 30 }
                Simbolo { visible: !celda.c?.app && !marco.conFoto; nombre: celda.c?.i ?? ""; implicitSize: 32; anchors.horizontalCenter: parent.horizontalCenter; y: 38; tinta: celda.puesta ? Tema.tenue : Tema.acento }
                Letra { anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 7 } horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; maximumLineCount: 2; tamano: Tema.letraChica; text: celda.c?.n ?? ""; color: celda.puesta ? Tema.tenue : Tema.texto }
                Simbolo { visible: celda.puesta; nombre: "object-select-symbolic"; implicitSize: 12; tinta: Tema.segundo; anchors { right: parent.right; top: parent.top; margins: 8 } }
                Agarre { mesa: raiz.mesa; pid: celda.modelData; de: "catalogo" }
            }
        }
    }
}
