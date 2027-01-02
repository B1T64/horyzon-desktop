// SPDX-License-Identifier: GPL-3.0-only
// Todo lo que se puede poner en la barra o suelto en el escritorio. Las listas de catalogo/ son datos: para sumar algo alcanza con un renglón.
// n nombre, i ícono, c categoría. Además, según qué sea:
//   barra: archivo de piezas/ para la barra. Si no está, es un botón con su ícono (y dato(), si hay).
//   tarjeta: archivo de piezas/ para el escritorio, con sus opciones en p. sinVidrio: se dibuja sin recuadro.
//     escribe: necesita el teclado. op: sus opciones, y tinta: true si se le puede elegir el color, o cuál es el de fábrica (ver Piezas.qml).
//   panel: el menú que abre. partes: lo que ese menú trae adentro, que se puede sacar afuera.
//   f: lo que hace al tocarlo. on: si está prendido (entonces es un interruptor). ajuste: prende y apaga ese ajuste; viene es cómo viene.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.UPower
import qs.servicios.catalogo
import qs.servicios.equipo

Singleton {
    id: raiz
    // Una categoría vacía no se muestra.
    readonly property var categorias: todas.filter(x => ["programas", "otros"].includes(x.c) || partes.some(p => Object.values(p.cosas).some(y => y.c === x.c)))
    readonly property var todas: [
        { c: "sonido", n: "Sonido y música", i: "audio-speakers-symbolic" },
        { c: "hora", n: "Hora y clima", i: "clock-symbolic" },
        { c: "salud", n: "Salud y ejercicio", i: "emote-love-symbolic" },
        { c: "anotar", n: "Anotar", i: "accessories-text-editor-symbolic" },
        { c: "estudiar", n: "Estudiar", i: "accessories-dictionary-symbolic" },
        { c: "juegos", n: "Juegos", i: "applications-games-symbolic" },
        { c: "cocina", n: "Cocina", i: "emoji-food-symbolic" },
        { c: "programar", n: "Programar", i: "utilities-terminal-symbolic" },
        { c: "pc", n: "La PC", i: "computer-symbolic" },
        { c: "llaves", n: "Prender y apagar", i: "system-shutdown-symbolic" },
        { c: "herramientas", n: "Herramientas", i: "applications-utilities-symbolic" },
        { c: "ventanas", n: "Ventanas y menús", i: "view-grid-symbolic" },
        { c: "programas", n: "Programas", i: "applications-other-symbolic" },
        { c: "carpetas", n: "Carpetas", i: "folder-symbolic" },
        { c: "sesion", n: "Apagar y salir", i: "system-lock-screen-symbolic" },
        { c: "adornos", n: "Adornos", i: "applications-graphics-symbolic" },
        { c: "otros", n: "Hechos por otros", i: "application-x-addon-symbolic" }
    ]
    // Segundos como en un reloj: 4:05. Con horas, 1:02:05; sin ellas los minutos siguen de largo, 62:05.
    function reloj(s: real, conHoras: bool): string {
        const dos = n => String(n).padStart(2, "0"), m = Math.floor(s / 60), h = conHoras ? Math.floor(m / 60) : 0;
        return (h ? h + ":" + dos(m % 60) : m) + ":" + dos(Math.floor(s % 60));
    }
    function pc(x: var): string { return Math.round((x ?? 0) * 100) + "%"; }
    // Desde cuándo un número de la PC se pone en rojo.
    readonly property int caliente: 80 // °C: todavía anda, pero ya sopla fuerte
    readonly property real memoriaLlena: 0.85
    readonly property real discoLleno: 0.9
    readonly property int kb: 1024 // bytes
    readonly property int mb: 1024 * kb
    function grados(x: var): string { return x ? Math.round(x) + "°" : ""; }
    function veloz(b: real): string { return b >= mb ? (b / mb).toFixed(1).replace(".", ",") + " MB/s" : b >= kb ? Math.round(b / kb) + " KB/s" : "0"; }

    readonly property var cable: Networking.devices.values.find(d => d.type === DeviceType.Wired && d.connected) ?? null
    readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var redWifi: wifi?.networks.values.find(r => r.connected) ?? null
    readonly property var azul: Bluetooth.defaultAdapter
    readonly property int azules: azul?.devices.values.filter(d => d.connected).length ?? 0
    readonly property int energia: PowerProfiles.profile
    readonly property bool sinInternet: Networking.connectivity === NetworkConnectivity.Limited || Networking.connectivity === NetworkConnectivity.Portal

    // Un archivo por categoría, en catalogo/. Un nombre no se puede repetir, ni entre archivos: con él se guarda dónde está cada pieza.
    readonly property list<QtObject> partes: [
        CosasSonido {},
        CosasHora {},
        CosasSalud {},
        CosasEstudiar {},
        CosasJuegos {},
        CosasCocina {},
        CosasProgramar {},
        CosasPc {},
        CosasLlaves {},
        CosasHerramientas {},
        CosasAnotar {},
        CosasVentanas {},
        CosasCarpetas {},
        CosasSesion {},
        CosasAdornos {}
    ]
    readonly property var cosas: Object.assign({}, ...partes.map(p => p.cosas))

    // "volumen", "app:brave-browser" o "nota:17…" (las que se repiten llevan un número atrás).
    function de(id: string): var {
        if (id.startsWith("app:")) {
            const a = DesktopEntries.byId(id.slice(4));
            return a ? { c: "programas", n: a.name, app: a.icon, f: () => Motor.pedir("abrir", { id: id.slice(4) }) } : null;
        }
        if (Complementos.es(id)) return Complementos.de(id);
        const c = cosas[id.split(":")[0]];
        if (!c) return null;
        if (c.ajuste) { const va = () => Motor.ajustes[c.ajuste] ?? c.viene; return Object.assign({ on: va, f: () => Motor.ajustar({ [c.ajuste]: !va() }) }, c); }
        return c.carpeta ? Object.assign({ f: () => Motor.correr(["sh", "-c", 'xdg-open "$(xdg-user-dir "$1")"', "horyzon", c.carpeta]) }, c) : c;
    }
    readonly property var programas: [...DesktopEntries.applications.values].filter(a => !a.noDisplay).sort((a, b) => a.name.localeCompare(b.name)).map(a => "app:" + a.id)
    function suyas(cat: string): var { return cat === "programas" ? programas : cat === "otros" ? Complementos.ids : Object.keys(cosas).filter(k => cosas[k].c === cat && (cosas[k].si?.() ?? true)); }
    function llano(t: string): string { return t.toLowerCase().replace(/[áéíóúü]/g, c => "aeiouu"["áéíóúü".indexOf(c)]); }
    function buscar(texto: string): var {
        const t = llano(texto.trim());
        return [...Object.keys(cosas).filter(k => cosas[k].si?.() ?? true), ...Complementos.ids, ...programas].filter(k => llano(de(k)?.n ?? "").includes(t));
    }
    function capturar(que: string): void { Motor.textoInicial = que; Motor.panel = "captura"; }
    function nuevo(id: string): string { return cosas[id]?.varias ? id + ":" + Date.now() : id; }
    function usar(id: string): void { const c = de(id); if (!c) return; if (c.f) c.f(); else Motor.alternarPanel(c.panel ?? "pieza:" + id); }
}
