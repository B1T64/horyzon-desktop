// SPDX-License-Identifier: GPL-3.0-only
// Ventana que aparece encima de todo y se cierra al tocar afuera o con Escape. Solo existe mientras está abierta.
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.servicios

LazyLoader {
    id: cargador
    required property string nombre
    property int ancho: 640
    property int lado: Qt.AlignHCenter // o Qt.AlignRight, o Qt.AlignLeft
    property int arriba: -1 // -1: pegado a la barra, del lado de su ícono. Con un valor: a esa altura, al medio
    property bool abierto: Motor.anotado === nombre
    property var alCerrar: () => { Motor.panel = ""; }
    default property Component contenido
    active: abierto
    readonly property int separa: 6 // entre la barra, o la pieza que lo abre, y el panel
    readonly property int sobra: 60 // lo que queda libre de pantalla del otro lado, para que se vea dónde tocar para cerrarlo

    PanelWindow {
        id: ventana
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.namespace: "horyzon-" + cargador.nombre
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        BackgroundEffect.blurRegion: Region { item: caja; radius: Tema.radio }

        // La barra queda afuera de la tapa: así, con un panel abierto, tocar otro ícono pasa a ese con un solo clic. Un pedido de contraseña sí tapa todo.
        mask: Region { item: tapa; Region { intersection: Intersection.Subtract; y: caja.bordeBarra; width: ventana.width; height: Motor.panel === cargador.nombre && !Motor.completa ? Diseno.alto : 0 } }
        MouseArea { id: tapa; anchors.fill: parent; onClicked: cargador.alCerrar() }
        Foco {}
        Vidrio {
            id: caja
            width: Math.min(cargador.ancho, ventana.width - 2 * Diseno.margen) // en una pantalla angosta, lo que entre
            // Sigue a la pieza que lo abre: del lado de la barra donde esté, o junto a ella si está suelta.
            readonly property string zona: cargador.arriba >= 0 ? "" : Diseno.lugar(Motor.panel)
            readonly property var pieza: zona === "suelta" ? Diseno.caja(Motor.panel) : null
            readonly property int lado: ({ izquierda: Qt.AlignLeft, medio: Qt.AlignHCenter, derecha: Qt.AlignRight })[zona] ?? cargador.lado
            readonly property real bordeBarra: Diseno.abajo ? ventana.height - Diseno.barra.lejos - Diseno.alto : Diseno.barra.lejos
            readonly property rect junto: pieza ?? Qt.rect(0, bordeBarra, 0, Diseno.alto)
            readonly property bool encima: junto.y + junto.height / 2 > ventana.height / 2 // se abre para arriba
            readonly property bool fijo: cargador.arriba >= 0
            height: Math.min(adentro.implicitHeight, fijo ? ventana.height - y - cargador.sobra : encima ? junto.y - cargador.separa - Diseno.margen : ventana.height - junto.y - junto.height - cargador.separa - cargador.sobra)
            y: fijo ? cargador.arriba : encima ? junto.y - cargador.separa - height : junto.y + junto.height + cargador.separa
            x: pieza ? Math.max(Diseno.margen, Math.min(ventana.width - width - Diseno.margen, pieza.x + (pieza.width - width) / 2)) : lado === Qt.AlignRight ? ventana.width - width - Diseno.margen : lado === Qt.AlignLeft ? Diseno.margen : (ventana.width - width) / 2
            clip: true
            focus: true
            Keys.onEscapePressed: cargador.alCerrar()
            MouseArea { anchors.fill: parent }
            Loader { id: adentro; anchors { left: parent.left; right: parent.right } height: parent.height; sourceComponent: cargador.contenido; focus: true }
            NumberAnimation on opacity { from: 0; to: 1; duration: Tema.msRapido }
            Mover on scale { from: 0.96; to: 1; tipo: "abrir" }
        }
    }
}
