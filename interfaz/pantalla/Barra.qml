// SPDX-License-Identifier: GPL-3.0-only
// La barra. Dónde está y qué lleva se elige en el modo de edición (Edicion.qml); lo guarda Diseno.qml.
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.componentes
import qs.servicios

PanelWindow {
    id: barra
    required property var modelData
    readonly property int lejos: Diseno.barra.lejos
    screen: modelData
    anchors { top: !Diseno.abajo; bottom: Diseno.abajo; left: true; right: true }
    margins { top: Diseno.abajo ? 0 : lejos; bottom: Diseno.abajo ? lejos : 0; left: Diseno.margen; right: Diseno.margen }
    implicitHeight: Diseno.alto
    exclusiveZone: Diseno.reserva ? Diseno.alto : 0
    color: "transparent"
    WlrLayershell.namespace: "horyzon-barra"
    WlrLayershell.keyboardFocus: teclado.foco
    Teclado { id: teclado; encima: mouse.hovered }
    HoverHandler { id: mouse }
    BackgroundEffect.blurRegion: Region { item: fondo; radius: fondo.radius }
    IdleInhibitor { window: barra; enabled: Motor.cafe || Motor.juego }

    Vidrio {
        id: fondo
        anchors.fill: parent
        radius: height / 2
        MouseArea { // donde no hay nada: el clic cierra lo que esté abierto, y el derecho abre el menú del fondo
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: e => {
                if (e.button === Qt.LeftButton) { Motor.panel = ""; return; }
                const arriba = Diseno.abajo ? barra.screen.height - barra.lejos - barra.height : barra.lejos;
                Escritorio.menu(barra.screen, Diseno.margen + e.x, arriba + e.y);
            }
        }
        FilaBarra { anchors.fill: parent; salida: barra.screen?.name ?? "" }
    }
}
