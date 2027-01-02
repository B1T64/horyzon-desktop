// SPDX-License-Identifier: GPL-3.0-only
// Una pieza suelta en el escritorio. Cada una en su ventana chica: si se mueve algo adentro no se redibuja el fondo entero, y tapada no gasta.
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.componentes
import qs.servicios

PanelWindow {
    id: ventana
    required property string modelData // "pantalla|pieza"
    readonly property int corte: modelData.indexOf("|")
    readonly property string pid: modelData.slice(corte + 1)
    readonly property var datos: Diseno.suelta(pid) ?? ({ x: 0, y: 0 })
    readonly property real escala: datos.escala ?? 1
    readonly property rect caja: Qt.rect(margins.left, margins.top, implicitWidth, implicitHeight)
    screen: [...Quickshell.screens].find(s => s.name === modelData.slice(0, corte)) ?? null
    // Sin nada para mostrar (no suena música) no hay ventana. Tiene que aparecer ya con su medida, o queda estirada:
    // las filas y columnas recién se acomodan al dibujarse, así que se las acomoda a mano antes.
    property bool lista: false
    function acomodar(i: Item): void { for (const h of i.children) acomodar(h); if (i.forceLayout) i.forceLayout(); }
    Timer { interval: 120 /* ms: que carguen sus datos */; running: pieza.esta && !ventana.lista; onTriggered: { ventana.acomodar(pieza); ventana.lista = true; } }
    Connections { target: pieza; function onEstaChanged(): void { if (!pieza.esta) ventana.lista = false; } }
    visible: lista && pieza.esta
    anchors { top: true; left: true }
    margins {
        left: Diseno.deFraccion(datos.x, screen?.width ?? 0, implicitWidth)
        top: Diseno.deFraccion(datos.y, screen?.height ?? 0, implicitHeight)
    }
    implicitWidth: Math.max(1, Math.ceil(pieza.width * escala))
    implicitHeight: Math.max(1, Math.ceil(pieza.height * escala))
    onCajaChanged: Diseno.cajas[pid] = caja
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: datos.encima ? WlrLayer.Top : WlrLayer.Bottom
    WlrLayershell.namespace: "horyzon-suelta"
    WlrLayershell.keyboardFocus: teclado.foco
    Teclado { id: teclado; escribe: !!pieza.c?.escribe; encima: mouse.hovered }
    BackgroundEffect.blurRegion: Region { item: pieza.vidrio ? vuelta : null; radius: Tema.radio }
    Item { id: vuelta; anchors.fill: parent }
    Redibujo { mira: ventana.caja }
    HoverHandler { id: mouse }
    // Clic derecho en una parte que no lo use para otra cosa.
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.RightButton
        onClicked: e => { Motor.panel = ""; Motor.menu = { pantalla: ventana.screen, x: ventana.caja.x + e.x, y: ventana.caja.y + e.y, lista: [
            { t: "Más grande", i: "zoom-in-symbolic", f: () => Diseno.agrandar(ventana.pid, 1) },
            { t: "Más chico", i: "zoom-out-symbolic", f: () => Diseno.agrandar(ventana.pid, -1) },
            ...Piezas.menu(ventana.pid, ventana.screen, ventana.caja.x + e.x, ventana.caja.y + e.y),
            { t: "Quitar", i: "list-remove-symbolic", f: () => Diseno.sacar(ventana.pid) },
            { t: "Editar el escritorio", i: "document-edit-symbolic", f: () => { Motor.panel = "editar"; } }] }; }
    }
    Pieza { id: pieza; pid: ventana.pid; donde: "fondo"; salida: ventana.screen?.name ?? ""; scale: ventana.escala; transformOrigin: Item.TopLeft }
}
