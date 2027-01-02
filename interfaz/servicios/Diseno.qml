// SPDX-License-Identifier: GPL-3.0-only
// Dónde está cada pieza. Se guarda en los ajustes: "barra" (altura y tres zonas) y "sueltas" (las del escritorio).
// Una pieza está en un solo lugar: ponerla en otro la saca del anterior.
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: raiz
    readonly property var zonas: ["izquierda", "medio", "derecha"]
    readonly property var barra: Object.assign({ borde: "arriba", lejos: pegada, izquierda: [], medio: [], derecha: [] }, (Motor.basico ? { izquierda: ["vista", "grupos", "botones", "titulo"], medio: ["hora"], derecha: ["buscador", "bateria", "sesion"] } : Motor.ajustes.barra) ?? {})
    // Con la posición y el tamaño puestos en su rango: escritos a mano o a medias, la pieza quedaba estirada o fuera de la pantalla.
    readonly property var sueltas: Motor.basico ? [] : (Motor.ajustes.sueltas ?? []).map(s => Object.assign({}, s, { x: entre(s.x, 0, 0, 1), y: entre(s.y, 0, 0, 1) }, s.escala === undefined ? {} : { escala: entre(s.escala, 1, escalaMinima, escalaMaxima) }))
    function entre(v: var, si: real, desde: real, hasta: real): real { const n = parseFloat(v); return isNaN(n) ? si : Math.max(desde, Math.min(hasta, n)); }
    readonly property var dock: Motor.ajustes.fijadas ?? []
    readonly property int alto: 38
    readonly property int margen: 12 // entre el borde de la pantalla y lo que se apoya en él
    readonly property int pegada: 8 // a cuánto queda del borde la barra cuando se la lleva arriba o abajo de todo
    readonly property int reservaHasta: 160 // más lejos que esto del borde, la barra ya está en el medio
    readonly property int maximoPasado: 30 // cuántos cambios se pueden deshacer
    readonly property real escalaMinima: 0.6 // más chica que esto una pieza no se lee
    readonly property real escalaMaxima: 2.4
    readonly property real pasoEscala: 0.1 // cada muesca de la rueda
    readonly property int msGuardar: 600 // cuánto se espera sin escribir para guardar una nota
    readonly property int msSegundoToque: 4000 // cuánto espera lo que se toca dos veces (apagar, cerrar un programa) antes de olvidarse

    // Medidas del dock. Lo dibujan Dock.qml y, en el modo de edición, Edicion.qml: tienen que salir iguales.
    readonly property int dockIcono: Motor.ajustes.dockIcono ?? 42
    readonly property int dockAlto: dockIcono + 24
    readonly property int dockLados: 20 // lo que sobra a los costados de los íconos, entre los dos
    readonly property int dockLugarAncho: dockIcono + 10 // cada ícono con su aire
    readonly property int dockLugarAlto: dockIcono + 12
    readonly property int dockSubeIcono: 4 // del techo de su lugar: abajo van los puntitos
    readonly property int dockLejos: 10 // del borde de la pantalla
    readonly property int dockRadio: Tema.radio + 4
    // Cerca del borde las ventanas le hacen lugar; en el medio de la pantalla queda encima de ellas.
    readonly property bool reserva: barra.lejos <= reservaHasta
    readonly property bool abajo: barra.borde === "abajo"
    readonly property bool editando: Motor.panel === "editar"

    property var pasado: []
    function fijar(id: string): void { Motor.ajustar({ fijadas: dock.includes(id) ? dock.filter(x => x !== id) : [...dock, id] }); }
    function opcionFijar(id: string): var { return { t: dock.includes(id) ? "Quitar del dock" : "Fijar en el dock", i: "view-pin-symbolic", f: () => fijar(id) }; }
    function foto(): var { return { barra, sueltas, fijadas: dock, dockIcono, dockSiempre: Motor.ajustes.dockSiempre ?? false }; }
    function cambiar(parche: var): void { pasado = [...pasado.slice(1 - maximoPasado), foto()]; Motor.ajustar(parche); }
    function deshacer(): void { if (!pasado.length) return; const p = pasado[pasado.length - 1]; pasado = pasado.slice(0, -1); Motor.ajustar(p); }
    function restaurar(): void { cambiar({ barra: null, sueltas: null }); }

    // La zona donde está ("izquierda", "medio", "derecha", "suelta") o "".
    function zona(id: string): string { return zonas.find(z => barra[z].includes(id)) ?? (sueltas.some(s => s.id === id) ? "suelta" : ""); }
    function suelta(id: string): var { return sueltas.find(s => s.id === id) ?? null; }
    function _sin(id: string): var {
        const b = Object.assign({}, barra);
        for (const z of zonas) b[z] = b[z].filter(x => x !== id);
        return { barra: b, sueltas: sueltas.filter(s => s.id !== id) };
    }
    function sacar(id: string): void { cambiar(_sin(id)); }
    function enBarra(id: string, zona: string, antes: var): void {
        const d = _sin(id), l = d.barra[zona], i = antes ? l.indexOf(antes) : -1;
        if (antes === id) return;
        l.splice(i < 0 ? l.length : i, 0, id);
        cambiar(d);
    }
    // x, y de 0 a 1: así las de una esquina siguen en la esquina en cualquier pantalla.
    function enFondo(id: string, x: real, y: real): void {
        const d = _sin(id);
        d.sueltas.push(Object.assign({}, suelta(id) ?? { id }, { x, y }));
        cambiar(d);
    }
    function retocar(id: string, datos: var): void { cambiar({ sueltas: sueltas.map(s => s.id === id ? Object.assign({}, s, datos) : s) }); }
    // Lo que se escribe adentro de una pieza: no entra en "deshacer".
    function anotar(id: string, datos: var): void { Motor.ajustar({ sueltas: sueltas.map(s => s.id === id ? Object.assign({}, s, datos) : s) }); }
    function enDock(id: string, antes: var): void {
        const l = dock.filter(x => x !== id), i = antes ? l.indexOf(antes) : -1;
        if (antes === id) return;
        l.splice(i < 0 ? l.length : i, 0, id);
        cambiar({ fijadas: l });
    }

    // Dónde tiene que abrirse un menú: al lado de la pieza que lo abre.
    function duena(panel: string): string { return panel.startsWith("pieza:") ? panel.slice(6) : [...barra.izquierda, ...barra.medio, ...barra.derecha, ...sueltas.map(s => s.id)].find(x => Catalogo.de(x)?.panel === panel) ?? ""; }
    function agrandar(id: string, n: int): void { retocar(id, { escala: Math.max(escalaMinima, Math.min(escalaMaxima, Math.round(((suelta(id)?.escala ?? 1) + n * pasoEscala) * 10) / 10)) }); }
    function lugar(panel: string): string { return zona(duena(panel)); }
    property var cajas: ({}) // dónde quedó cada suelta en la pantalla; lo anota Suelta.qml
    function caja(panel: string): var { return cajas[duena(panel)] ?? null; }
    function deFraccion(f: real, todo: real, suyo: real): real { return Math.round(margen + f * Math.max(0, todo - suyo - 2 * margen)); }
    function aFraccion(p: real, todo: real, suyo: real): real { return Math.max(0, Math.min(1, (p - margen) / Math.max(1, todo - suyo - 2 * margen))); }
}
