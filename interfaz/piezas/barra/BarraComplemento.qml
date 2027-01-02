// SPDX-License-Identifier: GPL-3.0-only
// Una pieza hecha por otro. El texto va siempre como texto y el ícono por su nombre, así no puede meter otra cosa.
import QtQuick
import Quickshell
import qs.componentes
import qs.servicios

Boton {
    id: raiz
    property string pid
    property var c: null
    readonly property string cual: Complementos.suId(pid)
    readonly property var estado: Complementos.estados[cual] ?? null
    readonly property var muestra: estado?.muestra ?? null
    readonly property string error: estado?.error ?? ""
    readonly property int msGlobo: 500 // con el mouse quieto encima
    activo: Motor.panel === "complemento" && Complementos.cual === cual
    onTocado: b => {
        if (!muestra || b === Qt.RightButton) Complementos.abrir(cual);
        else Complementos.hacer(cual, b === Qt.MiddleButton ? "medio" : "izquierdo");
    }
    onRueda: n => { if (muestra) Complementos.hacer(cual, n > 0 ? "arriba" : "abajo"); }
    Row {
        spacing: Tema.juntas
        Simbolo { visible: !dibujo.forma || !!raiz.muestra?.icono; anchors.verticalCenter: parent.verticalCenter; nombre: raiz.muestra?.icono || (raiz.c?.i ?? ""); tinta: raiz.muestra ? dato.color : raiz.error ? Tema.alerta : Tema.tenue }
        Dibujo { id: dibujo; visible: forma; anchors.verticalCenter: parent.verticalCenter; forma: raiz.muestra?.dibujo?.forma ?? ""; valores: raiz.muestra?.dibujo?.valores ?? []; tinta: dato.color }
        Letra { id: dato; visible: text; anchors.verticalCenter: parent.verticalCenter; text: raiz.muestra?.texto ?? ""; color: Tema[raiz.muestra?.color ?? "texto"] }
    }
    Timer { id: quieto; interval: raiz.msGlobo; running: raiz.encima && !raiz.activo }
    PopupWindow {
        anchor { item: raiz; edges: Diseno.abajo ? Edges.Top : Edges.Bottom; gravity: Diseno.abajo ? Edges.Top : Edges.Bottom; margins { top: -Tema.juntas; bottom: -Tema.juntas } }
        visible: raiz.encima && !raiz.activo && !quieto.running
        color: "transparent"
        implicitWidth: globo.width
        implicitHeight: globo.height
        Vidrio {
            id: globo
            width: ayuda.width + 2 * Diseno.margen
            height: ayuda.height + Diseno.margen
            radius: Tema.radioCampo
            color: Tema.fondo
            Letra { id: ayuda; anchors.centerIn: parent; text: raiz.muestra?.ayuda ?? raiz.c?.n + (raiz.error ? ": " + raiz.error : "") }
        }
    }
}
