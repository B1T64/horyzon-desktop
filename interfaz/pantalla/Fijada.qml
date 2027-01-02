// SPDX-License-Identifier: GPL-3.0-only
// Una captura que queda a la vista, sobre todo lo demás. Se arrastra; la rueda la agranda; clic derecho la saca. IDEA de Snipaste.
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.componentes
import qs.servicios

PanelWindow {
    id: raiz
    required property var modelData // ruta
    readonly property int alFijarla: 520 // píxeles: la más larga de las dos medidas, hasta que la agrandes
    readonly property int asoma: 40 // lo que queda siempre a la vista, para poder agarrarla de nuevo
    property real tamano: Math.min(1, alFijarla / Math.max(1, foto.implicitWidth), alFijarla / Math.max(1, foto.implicitHeight))
    visible: !Motor.juego
    // Cubre la pantalla y se mueve la foto de adentro: moviendo la ventana, el mouse se mide contra algo que todavía no se corrió, y se escapaba.
    anchors { top: true; left: true; right: true; bottom: true }
    mask: Region { item: caja } // afuera de la foto, los clics siguen de largo
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.namespace: "horyzon-fijada"
    WlrLayershell.layer: WlrLayer.Top
    Item {
        id: caja
        x: 80; y: 80 // donde aparece; después se arrastra
        width: Math.max(60, foto.implicitWidth * raiz.tamano)
        height: Math.max(40, foto.implicitHeight * raiz.tamano)
        Image { id: foto; anchors.fill: parent; source: Motor.direccion(raiz.modelData); fillMode: Image.PreserveAspectFit }
        Rectangle { anchors.fill: parent; color: "transparent"; border { width: 2; color: Tema.acento } }
        MouseArea {
            id: mano
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            drag { target: caja; threshold: 0; smoothed: false; minimumX: 0; minimumY: 0; maximumX: raiz.width - raiz.asoma; maximumY: raiz.height - raiz.asoma }
            onClicked: e => { if (e.button === Qt.RightButton) Motor.soltarImagen(raiz.modelData); }
            onWheel: e => { raiz.tamano = Math.max(0.1, Math.min(2, raiz.tamano * (e.angleDelta.y > 0 ? 1.1 : 0.9))); }
        }
        Boton { visible: mano.containsMouse || encima; anchors { right: parent.right; top: parent.top; margins: 6 } activo: true; fondoActivo: Tema.fondo; onTocado: Motor.soltarImagen(raiz.modelData); Simbolo { nombre: "window-close-symbolic"; implicitSize: 13 } }
    }
}
