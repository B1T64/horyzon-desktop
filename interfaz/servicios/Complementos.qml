// SPDX-License-Identifier: GPL-3.0-only
// Las piezas de la barra hechas por otros. Corren aparte y encerradas: las lanza el motor, y acá solo llega qué mostrar.
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: raiz
    readonly property string antes: "otro:" // en la barra se guardan como "otro:dolar"
    readonly property string sinIcono: "application-x-addon-symbolic"
    property var lista: []    // las que hay, hayan sido aceptadas o no
    property var estados: ({}) // dolar -> { muestra: { icono, texto, color, ayuda } o null, error }
    property var permiso: null // lo que pide la que se está por aceptar
    property string cual: ""   // la de la tarjeta
    property string falta: ""  // recién agregada: se pregunta al salir de la edición
    property var vistas: null  // las que ya estaban en la barra
    property bool sabe: false  // ya llegó la lista: antes, una aceptada parecería nueva
    readonly property var ids: lista.map(x => antes + x.id)
    readonly property var puestas: [...Diseno.barra.izquierda, ...Diseno.barra.medio, ...Diseno.barra.derecha].filter(es).map(suId)
    readonly property bool pausa: Motor.bloqueado || Motor.juego

    function es(id: string): bool { return id.startsWith(antes); }
    function suId(id: string): string { return id.slice(antes.length); }
    function de(id: string): var {
        const x = lista.find(l => l.id === suId(id));
        return { c: "otros", n: x?.nombre ?? suId(id), i: x?.icono ?? sinIcono, barra: "BarraComplemento", soloBarra: true };
    }
    function mirar(): void { Motor.pedir("complementosHay"); }
    function hacer(id: string, que: string): void { Motor.pedir("complemento", { id, que }); }
    function avisar(): void {
        Motor.pedir("complementos", { puestas, pausa });
        if (sabe) verNuevas();
    }
    function verNuevas(): void {
        const nueva = vistas && puestas.find(x => !vistas.includes(x) && !lista.find(l => l.id === x)?.aceptada);
        vistas = puestas;
        if (nueva) { falta = nueva; preguntar(); }
    }
    function preguntar(): void { if (falta && !Motor.panel) { const id = falta; falta = ""; abrir(id); } }
    function abrir(id: string): void { // la tarjeta: qué es, qué pide y cómo anda
        permiso = null;
        cual = id;
        if (estados[id]?.muestra || lista.find(l => l.id === id)?.aceptada) Motor.panel = "complemento";
        else hacer(id, "preparar"); // se abre cuando contesta
    }
    function aceptar(): void { hacer(cual, "aceptar"); mirar(); avisar(); Motor.panel = ""; }
    function probar(): void { hacer(cual, "probar"); avisar(); Motor.panel = ""; }
    function leer(m: var): void {
        if (m.tipo === "complementos") { lista = m.lista; if (!sabe) { sabe = true; verNuevas(); } }
        else if (m.tipo === "complemento") estados = Object.assign({}, estados, { [m.id]: { muestra: m.muestra, error: m.error } });
        else if (m.id === cual) { permiso = m; Motor.panel = "complemento"; }
    }
    onPausaChanged: avisar()
    Component.onCompleted: { mirar(); avisar(); }
    Connections {
        target: Motor
        function onEmpezo(): void { if (!raiz.sabe) raiz.mirar(); raiz.avisar(); } // también después de cada cambio en los ajustes
        function onPanelChanged(): void { raiz.preguntar(); }
    }
}
