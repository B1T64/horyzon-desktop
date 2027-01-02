// SPDX-License-Identifier: GPL-3.0-only
// El fondo propio, "horizonte": un lugar inventado, con el cielo de verdad. Lo dibuja la placa de video (fondo/horizonte.cpp).
// Dibujar lleva segundos, y en una PC vieja muchos más: por eso queda hecho de antes uno para cada momento del día, y al entrar
// solo se muestra el que toca. El que se usó se repone después, de a uno. Si todavía no hay ninguno, va una de las seis fotos ya hechas.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: raiz
    readonly property string dibujos: Quickshell.shellDir.replace(/[^/]+\/?$/, "fondo/")
    readonly property string imagen: dibujada || (cada < 0 || dibujando ? dibujos + momento + ".jpg" : "") // la foto de repuesto, solo si hay que esperar: si no, se vería un instante antes que el de verdad
    readonly property int cada: Motor.ajustes.fondo === "horizonte" ? Motor.ajustes.fondoCada ?? 180 : -1 // minutos que dura cada lugar; 0 = hasta que cierres la sesión; -1 = no es el fondo elegido

    // El de esta sesión. La carpeta se borra sola al cerrarla: por eso cada sesión estrena lugar, y reiniciar solo la barra no lo cambia.
    readonly property string carpeta: Quickshell.env("XDG_RUNTIME_DIR") + "/horyzon-fondo/"
    property string dibujada: ""
    property real hecha: 0 // desde cuándo está puesto
    // Los que esperan su turno: momento → archivo.
    readonly property string reserva: (Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache") + "/horyzon/fondos/"
    property var listos: ({})
    property bool dibujando: false // no había ninguno listo para ahora
    property bool falta: false // pediste otro y justo se estaba dibujando
    property bool anda: true // sin placa no se insiste

    readonly property int minuto: 60000
    readonly property int esperaMirar: 30000        // ms: cada cuánto se fija si toca cambiar
    readonly property int tope: 180                 // segundos: si dibujar tarda más, se corta y queda el que estaba
    readonly property int puntosMuchos: 3e6         // desde ahí (más que 1440p no; 4K sí) alcanza con menos vueltas: los puntos son más chicos
    readonly property int vueltas: 20
    readonly property int vueltasMenos: 14
    readonly property real descanso: 0.3            // cuánto para entre pedazo y pedazo, respecto de lo que tardó: más alto, más lento y menos calor

    function nuevo(): void {
        mirarSol();
        const listo = listos[momento];
        falta = !listo && pincel.running; if (falta) return;
        hecha = Date.now();
        const archivo = carpeta + semilla() + "-" + Math.floor(hecha / 1000) + ".jpg";
        dibujando = !listo;
        if (!listo) { pintar(archivo, hecha, ""); return; }
        listos = Object.assign({}, listos, { [momento]: undefined });
        mudanza.archivo = archivo;
        mudanza.exec(["sh", "-c", 'd=$1; n=$2; mkdir -p "$d" && mv "$3" "$n" && ' + limpiar, "sh", carpeta, archivo, listo]);
    }
    // Queda solo la última: la anterior ya está cargada.
    readonly property string limpiar: 'find "$d" -maxdepth 1 -type f ! -path "$n" -delete'
    Process { id: mudanza; property string archivo: ""; onExited: codigo => { if (codigo === 0) raiz.dibujada = archivo; else raiz.nuevo(); } }

    function reponer(): void {
        const m = momentos.map(x => x[1]).find(x => !listos[x] && proxima(x)); if (!m) return;
        const cuando = proxima(m);
        pintar(reserva + m + "-" + semilla() + "-" + Math.floor(cuando / 1000) + ".jpg", cuando, m);
    }
    function semilla(): int { return 1 + Math.floor(Math.random() * 2e9); }
    function pintar(archivo: string, cuando: real, para: string): void {
        const s = [...Quickshell.screens].map(x => [Math.round(x.width * x.devicePixelRatio), Math.round(x.height * x.devicePixelRatio)]).sort((a, b) => b[0] * b[1] - a[0] * a[1])[0];
        if (!s) return;
        pincel.archivo = archivo; pincel.para = para;
        pincel.command = ["sh", "-c", 'd=$1; n=$2; p=$3; t=$4; shift 4; mkdir -p "$d" && timeout "$t" nice -n 19 "$p" "$n" "$@" && { [ -n "$0" ] || ' + limpiar + '; }', para, archivo.replace(/[^/]+$/, ""), archivo, (Quickshell.env("HORYZON_MOTOR") ?? dibujos + "../bin/horyzon") + "-fondo", tope,
            "ancho=" + s[0], "alto=" + s[1], "lat=" + lugar.lat, "lon=" + lugar.lon, "cuando=" + Math.floor(cuando / 1000), "semilla=" + /(\d+)-\d+\.jpg$/.exec(archivo)[1], "muestras=" + (s[0] * s[1] > puntosMuchos ? vueltasMenos : vueltas), "descanso=" + descanso];
        pincel.running = true;
    }
    Process {
        id: pincel
        stderr: SplitParser { onRead: linea => console.warn(linea) }
        property string archivo: ""
        property string para: "" // para qué momento; vacío: para ponerlo ya
        environment: ({ HORYZON_DIBUJO: raiz.dibujos + "dibujo", LC_ALL: "C" })
        onExited: codigo => {
            raiz.anda = codigo === 0;
            if (raiz.anda && para) raiz.listos = Object.assign({}, raiz.listos, { [para]: archivo }); else if (raiz.anda) raiz.dibujada = archivo;
            if (raiz.falta) raiz.nuevo();
        }
    }
    // Mira la hora cada tanto en vez de esperar tres horas seguidas: así también cuenta el tiempo suspendida. Con algo en pantalla completa no se ve, y espera.
    Timer {
        running: raiz.cada >= 0 && inicio.leido && !Motor.juego && !Motor.completa
        repeat: true; interval: Number(Quickshell.env("HORYZON_FONDO_CADA")) || raiz.esperaMirar; triggeredOnStart: true
        onTriggered: if (!raiz.hecha || raiz.cada && Math.abs(Date.now() - raiz.hecha) >= raiz.cada * raiz.minuto) raiz.nuevo(); else if (raiz.anda && !pincel.running) raiz.reponer()
    }
    // Todo lo que hay que saber antes de mostrar algo, de una sola vez: qué hay puesto, qué hay listo y dónde estamos, según la zona horaria (no pregunta nada a internet).
    Process {
        id: inicio
        property bool leido: false
        running: true
        command: ["sh", "-c", 'rm -f "$1"*.nuevo; ls -t "$0" "$1" 2>/dev/null; awk -F"\t" -v z="$(readlink -f /etc/localtime | sed "s|.*/zoneinfo/||")" \'$3 == z { print $2 }\' /usr/share/zoneinfo/zone.tab', raiz.carpeta, raiz.reserva]
        stdout: StdioCollector {
            onStreamFinished: {
                const puesta = /^\d+-(\d+)\.jpg$/m.exec(text), z = /^([+-])(\d\d)(\d\d)(?:\d\d)?([+-])(\d{3})(\d\d)/m.exec(text), hay = {};
                for (const f of text.split("\n")) if (/^[a-z]+-\d+-\d+\.jpg$/.test(f)) hay[f.split("-")[0]] = raiz.reserva + f;
                raiz.listos = hay;
                if (z) raiz.zona = { lat: (z[1] + 1) * (+z[2] + z[3] / 60), lon: (z[4] + 1) * (+z[5] + z[6] / 60) };
                if (puesta) { raiz.hecha = puesta[1] * 1000; raiz.dibujada = raiz.carpeta + puesta[0]; }
                inicio.leido = true;
            }
        }
    }

    // ---- Dónde está el sol
    readonly property var momentos: [[20, "dia"], [4, "tarde"], [-0.5, "puesta"], [-3.5, "arrebol"], [-7, "crepusculo"], [-90, "noche"]] // desde qué altura del sol, en grados
    // La cuenta corta del Almanaque Astronómico: se equivoca en centésimas de grado. Días desde el 1-1-2000 a mediodía; ángulos en grados, la hora en horas.
    function alturaSol(cuando: var, lat: real, lon: real): real {
        const r = Math.PI / 180, dia = cuando.getTime() / 86400000 - 10957.5, g = (357.529 + 0.98560028 * dia) * r;
        const l = (280.459 + 0.98564736 * dia + 1.915 * Math.sin(g) + 0.02 * Math.sin(2 * g)) * r, e = 23.439 * r;
        const hora = (18.697374558 + 24.06570982441908 * dia) * 15 * r + lon * r - Math.atan2(Math.cos(e) * Math.sin(l), Math.cos(l));
        return Math.asin(Math.sin(lat * r) * Math.sin(e) * Math.sin(l) + Math.cos(lat * r) * Math.cos(Math.asin(Math.sin(e) * Math.sin(l))) * Math.cos(hora)) / r;
    }
    readonly property int minutosPorGrado: 4 // lo que tarda la Tierra en girar un grado
    readonly property var lugar: Motor.ajustes.clima ?? zona ?? { lat: 0, lon: -new Date().getTimezoneOffset() / minutosPorGrado }
    function momentoDe(cuando: var): string { const alto = alturaSol(cuando, lugar.lat, lugar.lon); return momentos.find(m => alto >= m[0])[1]; }
    function mirarSol(): void { momento = momentoDe(new Date()); }
    readonly property int cadaRato: 4 // minutos
    // Algún rato de las próximas 24 horas en que sea ese momento; 0 si no hay, como la noche en el verano del polo.
    function proxima(cual: string): real {
        const ratos = Array.from({ length: 24 * 60 / cadaRato }, (x, i) => Date.now() + i * cadaRato * minuto).filter(t => momentoDe(new Date(t)) === cual);
        return ratos.length ? ratos[Math.floor(Math.random() * ratos.length)] : 0;
    }
    onZonaChanged: mirarSol()
    property var zona: null // { lat, lon }
    property string momento: "noche"
    Timer { running: !Motor.juego; repeat: true; interval: 2 * raiz.minuto; triggeredOnStart: true; onTriggered: raiz.mirarSol() }
}
