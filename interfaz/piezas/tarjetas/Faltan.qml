// SPDX-License-Identifier: GPL-3.0-only
// Cuánto falta para una fecha. Se escribe "20/3 Cumple"; si ya pasó este año, cuenta para el que viene.
import QtQuick
import Quickshell
import qs.componentes
import qs.servicios

Column {
    id: raiz
    property string pid
    property bool escribiendo: false
    readonly property var puesto: Motor.ajustes.faltan ?? { dia: 1, mes: 1, que: "Año nuevo" }
    readonly property int dias: {
        const h = reloj.date, hoy = new Date(h.getFullYear(), h.getMonth(), h.getDate());
        let f = new Date(h.getFullYear(), puesto.mes - 1, puesto.dia);
        if (f < hoy) f = new Date(h.getFullYear() + 1, puesto.mes - 1, puesto.dia);
        return Math.round((f - hoy) / msDia); // redondeado: con el cambio de hora un día dura 23 o 25
    }
    readonly property int msDia: 24 * 3600 * 1000
    width: 220
    spacing: 4
    SystemClock { id: reloj; precision: SystemClock.Hours }
    Letra { width: parent.width; text: raiz.dias ? (raiz.dias === 1 ? "Falta 1 día" : "Faltan " + raiz.dias + " días") : "¡Es hoy!"; tamano: 24; fuerte: true; color: Tema.acento }
    Boton { visible: !raiz.escribiendo; onTocado: { raiz.escribiendo = true; campo.entrada.forceActiveFocus(); } Row { spacing: 8; Letra { text: raiz.puesto.que + " · " + raiz.puesto.dia + "/" + raiz.puesto.mes } Simbolo { nombre: "document-edit-symbolic"; implicitSize: 13; tinta: Tema.tenue } } }
    Campo {
        id: campo
        visible: raiz.escribiendo
        width: raiz.width; implicitHeight: Tema.altoFila
        vacio: "20/3 Cumple"
        onAceptado: {
            const m = texto.trim().match(/^(\d{1,2})[\/-](\d{1,2})\s*(.*)$/);
            if (!m || +m[1] < 1 || +m[1] > 31 || +m[2] < 1 || +m[2] > 12) { texto = ""; return; }
            Motor.ajustar({ faltan: { dia: +m[1], mes: +m[2], que: m[3] || "Ese día" } });
            texto = ""; raiz.escribiendo = false;
        }
    }
}
