// SPDX-License-Identifier: GPL-3.0-only
// El nombre que le ponés a un grupo, y los programas que tiene que tener. niri recuerda el nombre mientras está abierto; acá se guarda para la próxima vez que entres.
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: raiz
    readonly property var guardados: Array.isArray(Motor.ajustes.grupos) ? Motor.ajustes.grupos.filter(n => typeof n === "string" && n) : []
    readonly property var puestos: Motor.escritorios.map(e => e.nombre).filter(n => n)
    property bool repuestos: false // ya volvieron los de la última vez: desde acá, lo que cambie se guarda
    property var probado: null
    property var antes: ({}) // espacio -> nombre, para que al cambiarlo los programas vayan con él
    readonly property var programas: Motor.ajustes.programas ?? ({}) // nombre -> [{ id, icono }]
    function suyos(nombre: string): var { const l = programas[nombre]; return Array.isArray(l) ? l : []; } // un grupo llamado "constructor" daría una función
    function suyas(grupo: var): var { // un programa minimizado también cuenta como abierto
        return Motor.ventanas.filter(v => v.aplicacion && (v.escritorio === grupo?.id || v.escondida)).sort((a, b) => a.orden - b.orden);
    }
    function actuales(grupo: var): var {
        const r = [];
        for (const v of suyas(grupo)) if (!v.escondida && !v.pegada && !r.some(x => x.id === v.aplicacion)) r.push({ id: v.aplicacion, icono: v.icono });
        return r;
    }
    function faltan(grupo: var): var { const hay = suyas(grupo); return suyos(grupo?.nombre ?? "").filter(x => !hay.some(v => v.aplicacion === x.id)); }
    function recordar(grupo: var): void { Motor.ajustar({ programas: { [grupo.nombre]: actuales(grupo) } }); }
    function abrir(grupo: var): void { Motor.pedir("abrirGrupo", { id: grupo.id, programas: faltan(grupo).map(x => x.id) }); }
    function poner(id: int, nombre: string): void { repuestos = true; Motor.pedir("nombrar", { id, nombre: nombre.trim() }); }
    // Al entrar, niri tiene un solo grupo vacío: se le pone el primer nombre, niri hace otro vacío, y así hasta el último.
    function revisar(): void {
        if (!Motor.niri || !Motor.escritorios.length) return;
        if (!repuestos) {
            const falta = guardados.find(n => !puestos.includes(n)), libre = Motor.escritorios.find(e => !e.nombre && !e.ventanas);
            if (falta) { if (libre && libre.id !== probado) { probado = libre.id; Motor.pedir("nombrar", { id: libre.id, nombre: falta }); } return; }
            repuestos = true;
        }
        if (JSON.stringify(puestos) !== JSON.stringify(guardados)) Motor.ajustar({ grupos: puestos });
        const ahora = {}, mudar = {};
        for (const e of Motor.escritorios) {
            const de = antes[e.id];
            ahora[e.id] = e.nombre;
            if (de && e.nombre && de !== e.nombre && suyos(de).length) { mudar[de] = null; mudar[e.nombre] = suyos(de); } // sin nombre quedan guardados, por si vuelve
        }
        antes = ahora;
        if (Object.keys(mudar).length) Motor.ajustar({ programas: mudar });
    }
    onPuestosChanged: Qt.callLater(revisar)
    Component.onCompleted: revisar()
}
