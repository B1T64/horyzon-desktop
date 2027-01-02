// SPDX-License-Identifier: GPL-3.0-only
// Lo propio de cada pieza: las opciones que se le eligieron y lo que se anotó adentro. Dónde está cada una lo guarda Diseno.qml.
// (Las explicaciones con llaves van abajo: Quickshell deja de buscar "pragma Singleton" en el primer renglón que tenga una.)
pragma Singleton
import QtQuick
import Quickshell

// Va en los ajustes, en "piezas": { "agua": { color: "segundo", vasos: 8 } }. Al sacar una pieza queda guardado, así vuelve como estaba; no se limpia solo, porque puede tener cosas escritas.
// Las opciones se declaran en el catálogo: op: [{ k: "vasos", n: "Vasos por día", l: [6, 8, 10] }]. La primera es la de fábrica.
// Cada valor de l es un número o un texto, o { v: valor, t: cómo se lee }. La pieza las recibe juntas en su propiedad "o".
Singleton {
    id: raiz
    readonly property var guardado: esObjeto(Motor.ajustes.piezas) ? Motor.ajustes.piezas : ({})
    // Los primeros tres siguen al tema. Los otros son fijos, para distinguir piezas iguales.
    readonly property var colores: [
        { v: "acento", t: "Del tema" }, { v: "segundo", t: "El segundo del tema" }, { v: "texto", t: "El de las letras" },
        { v: "#ffb86b", t: "Naranja" }, { v: "#ffd166", t: "Amarillo" }, { v: "#7bd88f", t: "Verde" }, { v: "#6cc4ff", t: "Celeste" }, { v: "#ff8ad1", t: "Rosa" }]
    readonly property var recuadros: [{ v: "si", t: "Con recuadro" }, { v: "no", t: "Sin recuadro" }]

    function esObjeto(x: var): bool { return x !== null && typeof x === "object" && !Array.isArray(x); }
    function suyo(id: string): var { return esObjeto(guardado[id]) ? guardado[id] : ({}); }
    // Suma a lo que ya tenía: las listas se cambian enteras, y null borra.
    function guardar(id: string, datos: var): void { Motor.ajustar({ piezas: { [id]: datos } }); }

    property var conTeclado: null // la ventana del escritorio donde se está escribiendo: ver Teclado.qml

    // El día, como "2027-01-02": para lo que empieza de nuevo cada mañana.
    SystemClock { id: reloj; precision: SystemClock.Hours }
    readonly property string hoy: dia(reloj.date)
    function dia(f: date): string { return Qt.formatDate(f, "yyyy-MM-dd"); }
    function fecha(d: string): date { return new Date(d + "T12:00"); }
    function haceDias(n: int): string { const f = reloj.date; return dia(new Date(f.getFullYear(), f.getMonth(), f.getDate() - n, 12)); }
    function deHoy(id: string, k: string, si: var): var { const g = suyo(id); return g.dia === hoy ? g[k] ?? si : si; }

    function valor(x: var): var { return esObjeto(x) ? x.v : x; }
    function letrero(x: var): string { return esObjeto(x) ? x.t : String(x); }
    function primero(l: var, v: var): var { return [...l.filter(x => x.v === v), ...l.filter(x => x.v !== v)]; }
    function opciones(c: var): var {
        if (!c?.tarjeta) return [];
        return [...(c.op ?? []), ...(c.tinta ? [{ k: "color", n: "Color", l: primero(colores, c.tinta) }] : []), ...(c.sinVidrio ? [] : [{ k: "recuadro", n: "Recuadro", l: recuadros }])];
    }
    // Lo que se guardó y ya no existe, o está mal escrito, vale como si no estuviera.
    function elegido(id: string, op: var): var {
        const x = suyo(id)[op.k];
        return op.l.some(y => valor(y) === x) ? x : valor(op.l[0]);
    }
    function elegidas(id: string, c: var): var { return Object.assign({}, ...opciones(c).map(op => ({ [op.k]: elegido(id, op) }))); }
    function tinta(color: string): color { return color.startsWith("#") ? color : Tema[color]; }

    // Los renglones para el menú del clic derecho. Cada uno abre la lista de lo que se puede elegir.
    function menu(id: string, pantalla: var, x: real, y: real): var {
        return opciones(Catalogo.de(id)).map(op => ({
            t: op.n + ": " + letrero(op.l.find(l => valor(l) === elegido(id, op))), i: "go-next-symbolic",
            f: () => { Motor.menu = { pantalla, x, y, lista: op.l.map(l => ({ t: letrero(l), i: valor(l) === elegido(id, op) ? "radio-checked-symbolic" : "radio-symbolic", f: () => guardar(id, { [op.k]: valor(l) }) })) }; }
        }));
    }
}
