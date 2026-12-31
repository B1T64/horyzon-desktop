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

    // El fondo propio: el mismo mar a seis horas del día (los dibuja fondo/horizonte.cpp). "horizonte" pone el que toca según dónde está el sol ahora.
    readonly property string dibujos: Quickshell.shellDir.replace(/[^/]+\/?$/, "fondo/")
    readonly property var momentos: [[20, "dia"], [4, "tarde"], [-0.5, "puesta"], [-3.5, "arrebol"], [-7, "crepusculo"], [-90, "noche"]] // desde qué altura del sol, en grados
    property var zona: null // { lat, lon } de la zona horaria: no pregunta nada a internet
    property string momento: "noche"
    function imagen(f: string): string { return f ? "file://" + (f === "horizonte" ? dibujos + momento + ".jpg" : f) : ""; }
    function alturaSol(cuando: var, lat: real, lon: real): real {
        const r = Math.PI / 180, dia = cuando.getTime() / 86400000 - 10957.5, g = (357.529 + 0.98560028 * dia) * r;
        const l = (280.459 + 0.98564736 * dia + 1.915 * Math.sin(g) + 0.02 * Math.sin(2 * g)) * r, e = 23.439 * r;
        const hora = (18.697374558 + 24.06570982441908 * dia) * 15 * r + lon * r - Math.atan2(Math.cos(e) * Math.sin(l), Math.cos(l));
        return Math.asin(Math.sin(lat * r) * Math.sin(e) * Math.sin(l) + Math.cos(lat * r) * Math.cos(Math.asin(Math.sin(e) * Math.sin(l))) * Math.cos(hora)) / r;
    }
    function mirarSol(): void {
        const ahora = new Date(), z = Motor.ajustes.clima ?? zona ?? { lat: 0, lon: -ahora.getTimezoneOffset() / 4 }, alto = alturaSol(ahora, z.lat, z.lon);
        momento = momentos.find(m => alto >= m[0])[1];
    }
    onZonaChanged: mirarSol()
    Timer { running: !Motor.juego; repeat: true; interval: 120000; triggeredOnStart: true; onTriggered: raiz.mirarSol() }
    Process {
        running: true
        command: ["sh", "-c", 'awk -F"\t" -v z="$(readlink -f /etc/localtime | sed "s|.*/zoneinfo/||")" \'$3 == z { print $2 }\' /usr/share/zoneinfo/zone.tab']
        stdout: StdioCollector {
            onStreamFinished: {
                const m = /^([+-])(\d\d)(\d\d)(?:\d\d)?([+-])(\d{3})(\d\d)/.exec(text);
                if (m) raiz.zona = { lat: (m[1] + 1) * (+m[2] + m[3] / 60), lon: (m[4] + 1) * (+m[5] + m[6] / 60) };
            }
        }
    }
    readonly property int cada: Motor.ajustes.fondoCada ?? 0 // minutos; 0 = nunca
    readonly property bool tenir: Motor.ajustes.coloresDelFondo ?? false

    function leer(f: var): void { alLeer = f ?? null; buscar.running = true; }
    Process {
        id: buscar
        command: ["sh", "-c", 'find "$(xdg-user-dir PICTURES)/Fondos" "$0" /usr/share/backgrounds /usr/share/wallpapers -maxdepth 3 -type f \\( -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.png" \\) 2>/dev/null | sort', dibujos]
        stdout: StdioCollector { onStreamFinished: { raiz.lista = ["horizonte", ...text.trim().split("\n").filter(x => x)]; if (raiz.alLeer) raiz.alLeer(); raiz.alLeer = null; } }
    }
    function otro(): void {
        leer(() => {
            // Si pusiste fondos tuyos, rota solo entre esos.
            const mios = lista.filter(x => x !== "horizonte" && !x.startsWith("/usr/") && !x.startsWith(dibujos)), de = (mios.length > 1 ? mios : lista).filter(x => x !== Motor.ajustes.fondo);
            Motor.ajustar({ fondoUltimo: Date.now(), fondo: de.length ? de[Math.floor(Math.random() * de.length)] : Motor.ajustes.fondo });
        });
    }
    readonly property real falta: cada ? Math.max(3000, (Motor.ajustes.fondoUltimo ?? 0) + cada * 60000 - Date.now()) : 0
    Timer { running: raiz.cada > 0 && !Motor.juego && !Motor.bloqueado; interval: raiz.falta; onTriggered: raiz.otro() }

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
    function aplicar(): void {
        const vivos = [...paleta.colors].filter(c => c.hslLightness > 0.12 && c.hslLightness < 0.92).sort((x, y) => y.hslSaturation * (1 - Math.abs(y.hslLightness - 0.55)) - x.hslSaturation * (1 - Math.abs(x.hslLightness - 0.55)));
        if (!vivos.length) { pendiente = true; return; }
        const h = Math.max(0, vivos[0].hslHue), s = Math.max(0.65, Math.min(0.95, vivos[0].hslSaturation));
        const lejos = x => { const d = Math.abs(x.hslHue - h); return Math.min(d, 1 - d); };
        const otro = vivos.find(c => lejos(c) > 0.12);
        const h2 = otro ? otro.hslHue : (h + 0.42) % 1;
        const tema = { acento: String(Qt.hsla(h, s, 0.76, 1)), segundo: String(Qt.hsla(h2, Math.max(0.55, s * 0.8), 0.72, 1)), fondo: String(Qt.hsla(h, 0.3, 0.13, 1)), superficie: String(Qt.hsla(h, 0.28, 0.21, 1)) };
        if (tema.acento !== String(Tema.acento) || tema.segundo !== String(Tema.segundo)) Motor.ajustar({ tema });
    }
}
