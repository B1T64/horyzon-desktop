// SPDX-License-Identifier: GPL-3.0-only
// Los próximos cumpleaños. Se escriben "14/3 Ana" o, para que diga cuántos cumple, "14/3/1990 Ana".
import QtQuick
import qs.componentes
import qs.servicios

Column {
    id: raiz
    property string pid
    property var o: ({})
    property color tinta: Tema.acento
    property bool mal: false
    readonly property int muestra: o.muestra ?? 5
    readonly property var lista: { const l = Piezas.suyo(pid).lista; return Array.isArray(l) ? l.filter(c => typeof c?.n === "string" && c.d >= 1 && c.d <= 31 && c.m >= 1 && c.m <= 12) : []; } // { n, d, m, a: año o null }
    readonly property var meses: ["ene", "feb", "mar", "abr", "may", "jun", "jul", "ago", "sep", "oct", "nov", "dic"]
    readonly property var cerca: {
        const hoy = Piezas.fecha(Piezas.hoy);
        return lista.map(c => { const este = new Date(hoy.getFullYear(), c.m - 1, c.d, 12), f = este < hoy ? new Date(hoy.getFullYear() + 1, c.m - 1, c.d, 12) : este; return { c, faltan: Math.round((f - hoy) / Cielo.msDia), cumple: c.a ? f.getFullYear() - c.a : 0 }; }).sort((a, b) => a.faltan - b.faltan);
    }
    function agregar(t: string): void {
        const m = t.trim().match(/^(\d{1,2})[\/-](\d{1,2})(?:[\/-](\d{4}))?\s+(.+)$/), bisiesto = 2024;
        mal = !m || new Date(bisiesto, +m[2] - 1, +m[1]).getDate() !== +m[1] || +m[2] < 1 || +m[2] > 12; // el 31 de febrero no existe; el 29, sí
        if (mal) return;
        Piezas.guardar(pid, { lista: [...lista, { n: m[4].trim(), d: +m[1], m: +m[2], a: m[3] ? +m[3] : null }] });
        campo.texto = "";
    }
    width: 270
    spacing: Tema.juntas
    Letra { text: "Cumpleaños"; tamano: Tema.letraGrande; fuerte: true }
    Repeater {
        model: raiz.cerca.slice(0, raiz.muestra)
        Item {
            id: fila
            required property var modelData
            width: raiz.width; height: Tema.altoPieza
            HoverHandler { id: zona }
            Letra { id: cuando; anchors.verticalCenter: parent.verticalCenter; width: 54; text: fila.modelData.c.d + " " + raiz.meses[fila.modelData.c.m - 1]; color: Tema.tenue }
            Letra { anchors { left: cuando.right; right: falta.left; rightMargin: 8; verticalCenter: parent.verticalCenter } text: fila.modelData.c.n + (fila.modelData.cumple > 0 ? ", " + fila.modelData.cumple : ""); fuerte: fila.modelData.faltan === 0 }
            Letra { id: falta; visible: !zona.hovered; anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: fila.modelData.faltan === 0 ? "¡Hoy!" : fila.modelData.faltan === 1 ? "mañana" : fila.modelData.faltan + " días"; fuerte: true; color: fila.modelData.faltan < 8 ? raiz.tinta : Tema.tenue }
            Boton { visible: zona.hovered; anchors { right: parent.right; rightMargin: -8; verticalCenter: parent.verticalCenter } onTocado: raiz.sacarlo(fila.modelData.c); Simbolo { nombre: "user-trash-symbolic"; implicitSize: 14; tinta: Tema.tenue } }
        }
    }
    function sacarlo(c: var): void { Piezas.guardar(pid, { lista: lista.filter(x => x !== c) }); }
    Campo { id: campo; width: raiz.width; implicitHeight: Tema.altoFila; vacio: "Fecha y quién: 14/3 Ana"; onAceptado: raiz.agregar(texto) }
    Letra { visible: raiz.mal && campo.texto !== ""; text: "Primero la fecha: 14/3 Ana, o 14/3/1990 Ana"; tamano: Tema.letraChica; color: Tema.alerta }
}
