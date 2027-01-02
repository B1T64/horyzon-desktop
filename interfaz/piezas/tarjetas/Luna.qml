// SPDX-License-Identifier: GPL-3.0-only
// La luna como se ve esta noche, y cuándo es la próxima llena. Se dibuja calculando la luz sobre una esfera, con los mares en su lugar.
import QtQuick
import Quickshell
import qs.componentes
import qs.servicios
import qs.servicios.equipo

Column {
    id: raiz
    property var o: ({})
    readonly property real angulo: Cielo.angulo(reloj.date)
    readonly property date llena: Cielo.proxima(180, reloj.date)
    readonly property date nueva: Cielo.proxima(0, reloj.date)
    // Desde el sur se la ve cabeza abajo. Sin una ciudad elegida, se supone por el idioma de la PC.
    readonly property var paisesSur: ["AR", "UY", "PY", "CL", "BO", "PE", "BR", "AU", "NZ", "ZA"]
    readonly property bool sur: o.desde ? o.desde === "sur" : Clima.lugar ? Clima.lugar.lat < 0 : paisesSur.includes(Qt.locale().name.slice(-2))
    function cuando(f: date): string { return f.toLocaleString(Qt.locale("es_AR"), "ddd d/M"); }
    width: 190
    spacing: 6
    SystemClock { id: reloj; precision: SystemClock.Hours }
    Canvas {
        id: disco
        readonly property int lado: 132
        // Latitud, longitud, cuánto ocupa (en partes del radio) y cuánto oscurece. Son los mares que se ven a simple vista.
        readonly property var mares: [[33, -16, 0.30, 1], [28, 17, 0.20, 1], [8, 31, 0.24, 1], [17, 59, 0.12, 1], [-4, 51, 0.17, 0.8], [-15, 35, 0.10, 0.8], [-21, -17, 0.20, 0.8], [-24, -39, 0.12, 1], [18, -57, 0.36, 0.9], [-10, -23, 0.17, 0.8], [56, 1, 0.13, 0.6], [56, 25, 0.11, 0.5], [13, 4, 0.09, 0.7]]
        readonly property var crateres: [[-43, -11, 0.05, 0.5], [10, -20, 0.045, 0.3], [8, -38, 0.03, 0.3], [24, -47, 0.03, 0.4]] // Tycho, Copérnico, Kepler y Aristarco: claros y con rayos
        readonly property bool dadaVuelta: raiz.sur
        readonly property int paso: Math.round(raiz.angulo)
        anchors.horizontalCenter: parent.horizontalCenter
        width: lado; height: lado
        onPasoChanged: requestPaint()
        onDadaVueltaChanged: requestPaint()
        function punto(m: var): var { const a = Cielo.rad(m[0]), b = Cielo.rad(m[1]); return [Math.cos(a) * Math.sin(b), Math.sin(a), Math.cos(a) * Math.cos(b), m[2], m[3]]; }
        function ruido(x: int, y: int): real { let n = (x * 374761393 + y * 668265263) | 0; n = Math.imul(n ^ (n >>> 13), 1274126177); return ((n ^ (n >>> 16)) >>> 0) / 4294967295; }
        function suave(x: real, y: real): real {
            const i = Math.floor(x), j = Math.floor(y), u = x - i, v = y - j, a = u * u * (3 - 2 * u), b = v * v * (3 - 2 * v);
            return (ruido(i, j) * (1 - a) + ruido(i + 1, j) * a) * (1 - b) + (ruido(i, j + 1) * (1 - a) + ruido(i + 1, j + 1) * a) * b;
        }
        onPaint: {
            const g = getContext("2d"), W = canvasSize.width, H = canvasSize.height, im = g.createImageData(W, H), r = W / 2 - 1;
            const a = Cielo.rad(raiz.angulo), lx = Math.sin(a), lz = -Math.cos(a), ms = mares.map(punto), cs = crateres.map(punto), lado = dadaVuelta ? -1 : 1;
            for (let j = 0; j < H; ++j) for (let i = 0; i < W; ++i) {
                const x = lado * (i + 0.5 - W / 2) / r, y = -lado * (j + 0.5 - H / 2) / r, d = x * x + y * y;
                if (d > 1.03) continue;
                const z = Math.sqrt(Math.max(0, 1 - d)), grano = suave(x * 9 + 40, y * 9 + 40) * 0.6 + suave(x * 24 + 90, y * 24 + 90) * 0.4;
                let claro = 0.86 + 0.2 * (grano - 0.5);
                for (const m of ms) { const e = Math.hypot(x - m[0], y - m[1], z - m[2]) / m[3] + 0.5 * (grano - 0.5); if (e < 1.15) claro -= 0.34 * m[4] * Math.min(1, (1.15 - e) * 3) * 0.75; }
                for (const c of cs) { const e = Math.hypot(x - c[0], y - c[1], z - c[2]) / c[3]; if (e < 9) claro += c[4] * (e < 1 ? 0.5 : 0.28 * (1 - e / 9) * suave(Math.atan2(y - c[1], x - c[0]) * 5 + 60, 7)); }
                // La luna es áspera: casi no se oscurece hacia los bordes, al revés que una pelota lisa.
                const sol = x * lx + z * lz, luz = Math.pow(Math.max(0, Math.min(1, sol * 5 + 0.12)), 0.8) * (0.72 + 0.28 * Math.max(0, sol)), b = Math.min(1, claro) * (0.045 + 0.955 * luz), k = 4 * (j * W + i);
                im.data[k] = 255 * Math.min(1, b * 1.02); im.data[k + 1] = 255 * b * 0.985; im.data[k + 2] = 255 * Math.min(1, b * 0.93 + 0.012); im.data[k + 3] = 255 * Math.max(0, Math.min(1, (1 - Math.sqrt(d)) * r + 0.5));
            }
            g.putImageData(im, 0, 0, 0, 0, W, H); // con las medidas: sin ellas Qt no dibuja nada
        }
    }
    Letra { anchors.horizontalCenter: parent.horizontalCenter; text: Cielo.nombre(raiz.angulo); tamano: Tema.letraGrande; fuerte: true }
    Letra { anchors.horizontalCenter: parent.horizontalCenter; text: "Se ve el " + Catalogo.pc(Cielo.luz(raiz.angulo)); tamano: Tema.letraChica; color: Tema.tenue }
    Letra { visible: raiz.o.fechas !== "no"; anchors.horizontalCenter: parent.horizontalCenter; text: "Llena " + raiz.cuando(raiz.llena) + " · nueva " + raiz.cuando(raiz.nueva); tamano: Tema.letraMini; color: Tema.tenue }
}
