// SPDX-License-Identifier: GPL-3.0-only
// Los escritorios, cada uno con los íconos de lo que tiene abierto.
import QtQuick
import Quickshell
import qs.componentes
import qs.servicios

Row {
    id: raiz
    property string salida
    property var llevada: null // la ventana que se arrastra de un grupo a otro
    property var encima: null
    property real dedo: 0
    spacing: Tema.juntas
    height: Tema.altoPieza
    readonly property int alcance: 30 // píxeles: soltar así de cerca de un grupo cuenta como adentro
    readonly property int enLaMano: 26 // el ícono que se lleva
    Component.onCompleted: Nombres.revisar() // que vuelvan los de la última vez
    function grupoEn(x: real): var {
        let mejor = null, d = alcance;
        for (let i = 0; i < grupos.count; ++i) { const g = grupos.itemAt(i); if (!g) continue; const p = g.mapToItem(null, 0, 0).x, l = Math.max(p - x, x - p - g.width, 0); if (l < d) { d = l; mejor = g; } }
        return mejor;
    }
    Repeater {
        id: grupos
        model: ScriptModel { values: Motor.escritorios.filter(e => e.salida === raiz.salida); objectProp: "id" }
        Grupo {
            required property var modelData
            anchors.verticalCenter: parent.verticalCenter
            grupo: modelData
            destino: raiz.encima === this
            onLleva: (v, x) => { raiz.llevada = v; raiz.dedo = x; raiz.encima = raiz.grupoEn(x); }
            onSuelta: (v, x) => {
                const g = v ? raiz.grupoEn(x) : null;
                raiz.llevada = null; raiz.encima = null;
                if (g && g.grupo.id !== v.escritorio) Motor.pedir("llevar", { id: v.id, escritorio: g.grupo.id });
            }
        }
    }
    // Fuera de la fila, para que no la corra.
    Item { visible: raiz.llevada !== null; width: 0; height: Tema.altoPieza; Icono { nombre: raiz.llevada?.icono ?? ""; implicitSize: raiz.enLaMano; x: raiz.dedo - raiz.enLaMano / 2 - parent.mapToItem(null, 0, 0).x; y: 1 } }
}
