// SPDX-License-Identifier: GPL-3.0-only
// Tapa una pieza en el modo de edición: los clics no la usan, la agarran. Avisa a la mesa (Edicion.qml).
import QtQuick
import qs.servicios

Item {
    id: raiz
    property var mesa: null
    required property string pid
    required property string de // la zona, "suelta", "dock", "menu" o "catalogo"
    readonly property bool llevada: mesa !== null && mesa.lleva?.pid === pid && mesa.lleva?.de === de
    readonly property int empieza: 6 // píxeles: menos que esto es un clic con la mano que tiembla
    anchors.fill: parent
    visible: mesa !== null
    onLlevadaChanged: if (parent) parent.opacity = llevada && de !== "catalogo" ? 0.25 : 1
    Rectangle { anchors { fill: parent; margins: -2 } radius: Math.min(Tema.radioCuadro, height / 2); color: "transparent"; border { width: 2; color: Tema.acento } opacity: zona.containsMouse && !raiz.mesa?.lleva ? 0.9 : 0; Behavior on opacity { NumberAnimation { duration: Tema.msRapido } } }
    MouseArea {
        id: zona
        anchors.fill: parent
        enabled: raiz.visible
        hoverEnabled: true
        preventStealing: true
        cursorShape: raiz.mesa?.lleva ? Qt.ClosedHandCursor : Qt.OpenHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        property point desde
        property bool lejos: false
        onPressed: e => { desde = Qt.point(e.x, e.y); lejos = false; }
        onPositionChanged: e => {
            if (!(pressedButtons & Qt.LeftButton)) return;
            const p = mapToItem(raiz.mesa.lienzo, e.x, e.y);
            if (!lejos && Math.hypot(e.x - desde.x, e.y - desde.y) > raiz.empieza) { lejos = true; raiz.mesa.tomar(raiz.pid, raiz.de, desde.x / width, desde.y / height); }
            if (lejos) raiz.mesa.mover(p.x, p.y);
        }
        onReleased: if (lejos) raiz.mesa.soltar()
        onCanceled: if (lejos) raiz.mesa.cancelar()
        onClicked: e => {
            if (lejos) return;
            const p = mapToItem(raiz.mesa.lienzo, e.x, e.y);
            if (e.button === Qt.RightButton) raiz.mesa.menuDe(raiz.pid, raiz.de, p.x, p.y);
            else raiz.mesa.tocar(raiz.pid, raiz.de, mapToItem(raiz.mesa.lienzo, 0, 0, width, height));
        }
        onWheel: e => { const n = Muesca.sumar(e.angleDelta.y); if (n) raiz.mesa.rodar(raiz.pid, raiz.de, n); }
    }
}
