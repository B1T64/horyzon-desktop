// SPDX-License-Identifier: GPL-3.0-only
// Cuándo una ventana del escritorio toma el teclado: si en ella se escribe, al tocarla. Si no, nunca… salvo mientras se escribe en otra:
// ahí el clic se lo saca a la otra entre que se aprieta y se suelta, Qt ve el escritorio sin teclado y se olvida del clic. Entonces lo
// recibe esta, y lo devuelve cuando se va el mouse.
import QtQuick
import Quickshell.Wayland
import qs.servicios

Item {
    id: raiz
    property bool escribe: false
    property bool encima: false // el mouse está en la ventana
    readonly property bool tiene: Window.active
    readonly property int foco: escribe || Piezas.conTeclado && (!tiene || prestado) ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    property bool prestado: true
    readonly property int msDevuelve: 300
    onTieneChanged: {
        if (tiene) { Piezas.conTeclado = raiz; prestado = true; }
        else Qt.callLater(() => { if (Piezas.conTeclado === raiz) Piezas.conTeclado = null; }); // después: puede que pase directo a otra
    }
    Component.onDestruction: if (Piezas.conTeclado === raiz) Piezas.conTeclado = null
    Timer { running: raiz.tiene && !raiz.escribe && !raiz.encima; interval: raiz.msDevuelve; onTriggered: raiz.prestado = false }
}
