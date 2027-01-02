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
    property real tamano: Math.min(1, alFijarla / Math.max(1, foto.implicitWidth), alFijarla / Math.max(1, foto.implicitHeight))
    visible: !Motor.juego
    anchors { top: true; left: true }
    margins { left: 80; top: 80 } // donde aparece; después se arrastra
    exclusionMode: ExclusionMode.Ignore
    implicitWidth: Math.max(60, foto.implicitWidth * tamano)
    implicitHeight: Math.max(40, foto.implicitHeight * tamano)
    color: "transparent"
    WlrLayershell.namespace: "horyzon-fijada"
    WlrLayershell.layer: WlrLayer.Top
    Image { id: foto; anchors.fill: parent; source: "file://" + encodeURI(raiz.modelData); fillMode: Image.PreserveAspectFit }
    Rectangle { anchors.fill: parent; color: "transparent"; border { width: 2; color: Tema.acento } }
    MouseArea {
        id: mano
        property point desde
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onPressed: e => { desde = Qt.point(e.x, e.y); }
        onPositionChanged: e => { if (pressedButtons & Qt.LeftButton) { raiz.margins.left = Math.max(0, raiz.margins.left + e.x - desde.x); raiz.margins.top = Math.max(0, raiz.margins.top + e.y - desde.y); } }
        onClicked: e => { if (e.button === Qt.RightButton) Motor.soltarImagen(raiz.modelData); }
        onWheel: e => { raiz.tamano = Math.max(0.1, Math.min(2, raiz.tamano * (e.angleDelta.y > 0 ? 1.1 : 0.9))); }
    }
    Boton { visible: mano.containsMouse || encima; anchors { right: parent.right; top: parent.top; margins: 6 } activo: true; fondoActivo: Tema.fondo; onTocado: Motor.soltarImagen(raiz.modelData); Simbolo { nombre: "window-close-symbolic"; implicitSize: 13 } }
}
