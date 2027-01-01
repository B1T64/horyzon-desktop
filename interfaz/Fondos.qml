// SPDX-License-Identifier: GPL-3.0-only
// Los fondos que hay, el cambio automático y los colores sacados de la imagen.
// IDEA de Wallpaper Slideshow y User Accent Colors (GNOME), y de Dux, Caelestia y end-4, que tiñen todo según el fondo.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower

Singleton {
    id: raiz
    property var lista: []
    property var alLeer: null

    // El fondo propio, "horizonte": un lugar nuevo en cada sesión, con el cielo de verdad de esta hora. Lo dibuja la placa de video (fondo/horizonte.cpp).
    // Mientras tanto, o si no hay placa, va una de las seis fotos ya hechas: la que toca según dónde está el sol.
    readonly property string dibujos: Quickshell.shellDir.replace(/[^/]+\/?$/, "fondo/")
    readonly property var momentos: [[20, "dia"], [4, "tarde"], [-0.5, "puesta"], [-3.5, "arrebol"], [-7, "crepusculo"], [-90, "noche"]] // desde qué altura del sol, en grados
    property var zona: null // { lat, lon } de la zona horaria: no pregunta nada a internet
    property string momento: "noche"
    function imagen(f: string): string { return f ? "file://" + (f === "horizonte" ? dibujada || dibujos + momento + ".jpg" : f) : ""; }
    function alturaSol(cuando: var, lat: real, lon: real): real {
        const r = Math.PI / 180, dia = cuando.getTime() / 86400000 - 10957.5, g = (357.529 + 0.98560028 * dia) * r;
        const l = (280.459 + 0.98564736 * dia + 1.915 * Math.sin(g) + 0.02 * Math.sin(2 * g)) * r, e = 23.439 * r;
        const hora = (18.697374558 + 24.06570982441908 * dia) * 15 * r + lon * r - Math.atan2(Math.cos(e) * Math.sin(l), Math.cos(l));
        return Math.asin(Math.sin(lat * r) * Math.sin(e) * Math.sin(l) + Math.cos(lat * r) * Math.cos(Math.asin(Math.sin(e) * Math.sin(l))) * Math.cos(hora)) / r;
    }
    readonly property var lugar: Motor.ajustes.clima ?? zona ?? { lat: 0, lon: -new Date().getTimezoneOffset() / 4 }
    function mirarSol(): void {
        const alto = alturaSol(new Date(), lugar.lat, lugar.lon);
        momento = momentos.find(m => alto >= m[0])[1];
    }
    onZonaChanged: mirarSol()

    // La carpeta se borra sola al cerrar la sesión: por eso cada sesión estrena lugar, y reiniciar solo la barra no lo cambia.
    readonly property string carpeta: Quickshell.env("XDG_RUNTIME_DIR") + "/horyzon-fondo/"
    readonly property bool propio: Motor.ajustes.fondo === "horizonte"
    property string dibujada: ""
    property int semilla: 0
    property real ultima: 0
    function nuevo(): void { semilla = 1 + Math.floor(Math.random() * 2e9); dibujar(0.3); }
    function dibujar(descanso: real): void {
        if (pincel.running) return;
        const s = [...Quickshell.screens].map(x => [Math.round(x.width * x.devicePixelRatio), Math.round(x.height * x.devicePixelRatio)]).sort((a, b) => b[0] * b[1] - a[0] * a[1])[0];
        if (!s) return;
        ultima = Date.now();
        pincel.archivo = carpeta + semilla + "-" + Math.floor(ultima / 1000) + ".ppm";
        // Queda solo la última: la anterior ya está cargada.
        pincel.command = ["sh", "-c", 'd=$1; n=$2; shift 2; mkdir -p "$d" && timeout 120 nice -n 19 "$@" && find "$d" -maxdepth 1 -type f -name "*.ppm*" ! -path "$n" -delete', "sh", carpeta, pincel.archivo,
            (Quickshell.env("HORYZON_MOTOR") ?? dibujos + "../bin/horyzon") + "-fondo", pincel.archivo, "ancho=" + s[0], "alto=" + s[1], "lat=" + lugar.lat, "lon=" + lugar.lon,
            "cuando=" + Math.floor(ultima / 1000), "semilla=" + semilla, "muestras=" + (s[0] * s[1] > 3e6 ? 16 : 24), "descanso=" + descanso];
        pincel.running = true;
    }
    Process {
        id: pincel
        property string archivo: ""
        environment: ({ HORYZON_DIBUJO: raiz.dibujos + "dibujo", LC_ALL: "C" })
        onExited: codigo => { if (codigo === 0) raiz.dibujada = archivo; if (archivo && !archivo.includes("/" + raiz.semilla + "-")) raiz.dibujar(0.3); } // pediste otro mientras dibujaba
    }
    // El sol, la luna y las estrellas se mueven. Con algo en pantalla completa no se ve: espera.
    Timer {
        running: raiz.propio && ultimo.leido && !Motor.juego && !Motor.completa
        repeat: true; interval: 30000; triggeredOnStart: true
        onTriggered: if (!raiz.semilla) raiz.nuevo(); else if (Math.abs(Date.now() - raiz.ultima) > (UPower.onBattery ? 1800000 : 600000)) raiz.dibujar(1.5)
    }
    Process {
        id: ultimo
        property bool leido: false
        running: true
        command: ["sh", "-c", 'ls -t "$0" 2>/dev/null | grep -m1 "ppm$"; :', raiz.carpeta]
        stdout: StdioCollector { onStreamFinished: { const m = /^(\d+)-(\d+)\.ppm/.exec(text); if (m) { raiz.semilla = +m[1]; raiz.ultima = m[2] * 1000; raiz.dibujada = raiz.carpeta + m[0]; } ultimo.leido = true; } }
    }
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
        if (propio) { Motor.ajustar({ fondoUltimo: Date.now() }); nuevo(); return; }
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
