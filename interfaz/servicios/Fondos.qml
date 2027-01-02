// SPDX-License-Identifier: GPL-3.0-only
// Los fondos que hay, el cambio automático y los colores sacados de la imagen.
// IDEA de Wallpaper Slideshow y User Accent Colors (GNOME), y de Dux, Caelestia y end-4, que tiñen todo según el fondo.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: raiz
    property var lista: []
    property var alLeer: null

    readonly property bool propio: Motor.ajustes.fondo === "horizonte"
    function imagen(f: string): string { const i = f === "horizonte" ? Horizonte.imagen : f; return i ? "file://" + i : ""; }

    readonly property int cada: propio ? Horizonte.cada : Math.max(0, parseInt(Motor.ajustes.fondoCada) || 0) // minutos; 0 = nunca
    readonly property bool tenir: Motor.ajustes.coloresDelFondo ?? false

    function leer(f: var): void { alLeer = f ?? null; buscar.running = true; }
    Process {
        id: buscar
        command: ["sh", "-c", 'find "$(xdg-user-dir PICTURES)/Fondos" "$0" /usr/share/backgrounds /usr/share/wallpapers -maxdepth 3 -type f \\( -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.png" \\) 2>/dev/null | sort', Horizonte.dibujos]
        stdout: StdioCollector { onStreamFinished: { raiz.lista = ["horizonte", ...text.trim().split("\n").filter(x => x)]; if (raiz.alLeer) raiz.alLeer(); raiz.alLeer = null; } }
    }
    function otro(): void {
        if (propio) { Horizonte.nuevo(); return; }
        leer(() => {
            // Si pusiste fondos tuyos, rota solo entre esos.
            const mios = lista.filter(x => x !== "horizonte" && !x.startsWith("/usr/") && !x.startsWith(Horizonte.dibujos)), de = (mios.length > 1 ? mios : lista).filter(x => x !== Motor.ajustes.fondo);
            Motor.ajustar({ fondoUltimo: Date.now(), fondo: de.length ? de[Math.floor(Math.random() * de.length)] : Motor.ajustes.fondo });
        });
    }
    readonly property int esperaMin: 3000 // ms: al entrar ya vencido, que primero termine de abrir todo
    readonly property int minuto: 60000
    readonly property real falta: cada ? Math.max(esperaMin, (Motor.ajustes.fondoUltimo ?? 0) + cada * minuto - Date.now()) : 0
    Timer { running: raiz.cada > 0 && !raiz.propio && !Motor.juego && !Motor.bloqueado; interval: raiz.falta; onTriggered: raiz.otro() }

    property bool pendiente: false
    readonly property string puesto: Tema.fondoPantalla
    onPuestoChanged: if (tenir) pendiente = true
    onTenirChanged: if (tenir) aplicar()
    ColorQuantizer {
        id: paleta
        source: raiz.puesto
        depth: 4
        rescaleSize: 64
        onColorsChanged: if (raiz.pendiente) { raiz.pendiente = false; raiz.aplicar(); }
    }
    // Todo de 0 a 1. Se busca el color más vivo que no sea casi negro ni casi blanco, y se lo lleva a una claridad en la que el texto se lee.
    readonly property real oscuroMin: 0.12
    readonly property real claroMax: 0.92
    readonly property real claridadIdeal: 0.55
    readonly property real vivoMin: 0.65
    readonly property real vivoMax: 0.95
    readonly property real otroTono: 0.12           // cuánto tiene que alejarse en la rueda de colores para contar como otro
    readonly property real saltoTono: 0.42          // y si no hay otro, a cuánto se pone el segundo: casi el opuesto
    readonly property var claridad: ({ acento: 0.76, segundo: 0.72, fondo: 0.13, superficie: 0.21 })
    function aplicar(): void {
        const interes = c => c.hslSaturation * (1 - Math.abs(c.hslLightness - claridadIdeal));
        const vivos = [...paleta.colors].filter(c => c.hslLightness > oscuroMin && c.hslLightness < claroMax).sort((x, y) => interes(y) - interes(x));
        if (!vivos.length) { pendiente = true; return; }
        const h = Math.max(0, vivos[0].hslHue), s = Math.max(vivoMin, Math.min(vivoMax, vivos[0].hslSaturation));
        const lejos = x => { const d = Math.abs(x.hslHue - h); return Math.min(d, 1 - d); };
        const otro = vivos.find(c => lejos(c) > otroTono);
        const h2 = otro ? otro.hslHue : (h + saltoTono) % 1;
        const tema = { acento: String(Qt.hsla(h, s, claridad.acento, 1)), segundo: String(Qt.hsla(h2, Math.max(0.55, s * 0.8), claridad.segundo, 1)), fondo: String(Qt.hsla(h, 0.3, claridad.fondo, 1)), superficie: String(Qt.hsla(h, 0.28, claridad.superficie, 1)) };
        if (tema.acento !== String(Tema.acento) || tema.segundo !== String(Tema.segundo)) Motor.ajustar({ tema });
    }
}
