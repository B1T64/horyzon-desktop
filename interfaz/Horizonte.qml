// SPDX-License-Identifier: GPL-3.0-only
// El fondo propio, "horizonte": un lugar inventado, con el cielo de verdad de la hora en que se hizo. Lo dibuja la placa de video (fondo/horizonte.cpp).
// Mientras tanto, o si no hay placa, va una de las seis fotos ya hechas: la que toca según dónde está el sol.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: raiz
    readonly property string dibujos: Quickshell.shellDir.replace(/[^/]+\/?$/, "fondo/")
    readonly property string imagen: dibujada || dibujos + momento + ".jpg"
    readonly property int cada: Motor.ajustes.fondo === "horizonte" ? Motor.ajustes.fondoCada ?? 180 : -1 // minutos que dura cada lugar; 0 = hasta que cierres la sesión; -1 = no es el fondo elegido

    // La carpeta se borra sola al cerrar la sesión: por eso cada sesión estrena lugar, y reiniciar solo la barra no lo cambia.
    readonly property string carpeta: Quickshell.env("XDG_RUNTIME_DIR") + "/horyzon-fondo/"
    property string dibujada: ""
    property real hecha: 0 // cuándo
    property bool falta: false // pediste otro mientras dibujaba
    function nuevo(): void {
        falta = pincel.running; if (falta) return;
        const s = [...Quickshell.screens].map(x => [Math.round(x.width * x.devicePixelRatio), Math.round(x.height * x.devicePixelRatio)]).sort((a, b) => b[0] * b[1] - a[0] * a[1])[0];
        if (!s) return;
        hecha = Date.now();
        const semilla = 1 + Math.floor(Math.random() * 2e9), cuando = Math.floor(hecha / 1000);
        pincel.archivo = carpeta + semilla + "-" + cuando + ".ppm";
        // Queda solo la última: la anterior ya está cargada.
        pincel.command = ["sh", "-c", 'd=$1; n=$2; shift 2; mkdir -p "$d" && timeout 120 nice -n 19 "$@" && find "$d" -maxdepth 1 -type f -name "*.ppm*" ! -path "$n" -delete', "sh", carpeta, pincel.archivo,
            (Quickshell.env("HORYZON_MOTOR") ?? dibujos + "../bin/horyzon") + "-fondo", pincel.archivo, "ancho=" + s[0], "alto=" + s[1], "lat=" + lugar.lat, "lon=" + lugar.lon,
            "cuando=" + cuando, "semilla=" + semilla, "muestras=" + (s[0] * s[1] > 3e6 ? 16 : 24), "descanso=0.3"];
        pincel.running = true;
    }
    Process {
        id: pincel
        property string archivo: ""
        environment: ({ HORYZON_DIBUJO: raiz.dibujos + "dibujo", LC_ALL: "C" })
        onExited: codigo => { if (codigo === 0) raiz.dibujada = archivo; if (raiz.falta) raiz.nuevo(); }
    }
    // Mira la hora cada tanto en vez de esperar tres horas seguidas: así también cuenta el tiempo suspendida. Con algo en pantalla completa no se ve, y espera.
    Timer {
        running: raiz.cada >= 0 && ultimo.leido && !Motor.juego && !Motor.completa
        repeat: true; interval: 30000; triggeredOnStart: true
        onTriggered: if (!raiz.hecha || raiz.cada && Math.abs(Date.now() - raiz.hecha) >= raiz.cada * 60000) raiz.nuevo()
    }
    Process {
        id: ultimo
        property bool leido: false
        running: true
        command: ["sh", "-c", 'ls -t "$0" 2>/dev/null | grep -m1 "ppm$"; :', raiz.carpeta]
        stdout: StdioCollector { onStreamFinished: { const m = /^\d+-(\d+)\.ppm/.exec(text); if (m) { raiz.hecha = m[1] * 1000; raiz.dibujada = raiz.carpeta + m[0]; } ultimo.leido = true; } }
    }

    // ---- Dónde está el sol
    readonly property var momentos: [[20, "dia"], [4, "tarde"], [-0.5, "puesta"], [-3.5, "arrebol"], [-7, "crepusculo"], [-90, "noche"]] // desde qué altura del sol, en grados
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
    property var zona: null // { lat, lon } de la zona horaria: no pregunta nada a internet
    property string momento: "noche"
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
}
