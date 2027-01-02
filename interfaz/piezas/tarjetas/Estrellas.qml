// SPDX-License-Identifier: GPL-3.0-only
// El cielo de esta hora visto desde tu ciudad, como si te acostaras a mirarlo: el borde es el horizonte y el medio, lo que está justo arriba.
// Las estrellas son las de verdad (las más brillantes del catálogo Hipparcos); dónde está cada una se calcula acá, sin internet.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.componentes
import qs.servicios
import qs.servicios.equipo

Canvas {
    id: raiz
    property var o: ({})
    property color tinta: Tema.acento
    property var todas: [] // [ascensión recta, declinación, brillo, nombre]: grados, en 2027. Brillo: cuanto más chico, más brilla
    readonly property var lugar: Clima.lugar
    readonly property int cadaMinutos: 10 // el cielo gira 2,5 grados
    readonly property string cambia: [todas.length, Math.floor(reloj.minutes / cadaMinutos), reloj.hours, lugar?.lat, lugar?.lon, tinta, Tema.texto, o.nombres].join()
    implicitWidth: 230; implicitHeight: 230
    onCambiaChanged: requestPaint()
    SystemClock { id: reloj; precision: SystemClock.Minutes }
    FileView { path: Quickshell.shellPath("../datos/piezas/estrellas.json"); onLoaded: { raiz.todas = JSON.parse(text()); } }
    // Altura sobre el horizonte y rumbo, en radianes.
    function altura(ar: real, dec: real, hora: real, lat: real): var {
        const h = Cielo.rad(hora - ar), d = Cielo.rad(dec), f = Cielo.rad(lat), alto = Math.asin(Math.sin(d) * Math.sin(f) + Math.cos(d) * Math.cos(f) * Math.cos(h));
        return [alto, Math.atan2(-Math.cos(d) * Math.sin(h), Math.sin(d) * Math.cos(f) - Math.cos(d) * Math.sin(f) * Math.cos(h))];
    }
    onPaint: {
        const g = getContext("2d"), c = width / 2, R = c - 14;
        g.reset();
        const fondo = g.createRadialGradient(c, c, 0, c, c, R); fondo.addColorStop(0, "#0b1030"); fondo.addColorStop(0.8, "#121a44"); fondo.addColorStop(1, "#26305f");
        g.beginPath(); g.arc(c, c, R, 0, 7); g.fillStyle = fondo; g.fill();
        if (!lugar || !todas.length) return;
        const hora = Cielo.vuelta(280.46061837 + 360.98564736629 * Cielo.dias(reloj.date) + lugar.lon); // qué parte del cielo está pasando por arriba
        // Mirando para arriba, el este queda a la izquierda.
        const punto = (ar, dec) => { const [alto, rumbo] = altura(ar, dec, hora, lugar.lat), q = R * (1 - alto / (Math.PI / 2)); return alto > 0 ? [c - q * Math.sin(rumbo), c - q * Math.cos(rumbo)] : null; };
        // La Vía Láctea: el círculo del plano de la galaxia, más claro hacia el centro, en Sagitario.
        g.save(); g.beginPath(); g.arc(c, c, R, 0, 7); g.clip();
        for (let l = 0; l < 360; l += 5) {
            const s = Cielo.rad(l - 32.93), i = Cielo.rad(62.87), dec = Math.asin(Math.sin(s) * Math.sin(i)), ar = Math.atan2(Math.sin(s) * Math.cos(i), Math.cos(s)) * 180 / Math.PI + 282.86, p = punto(ar, dec * 180 / Math.PI);
            if (!p) continue;
            const t = 17, b = 0.05 + 0.1 * Math.pow((1 + Math.cos(Cielo.rad(l))) / 2, 2), n = g.createRadialGradient(p[0], p[1], 0, p[0], p[1], t); n.addColorStop(0, Qt.rgba(0.8, 0.84, 1, b)); n.addColorStop(1, Qt.rgba(0.8, 0.84, 1, 0)); g.fillStyle = n; g.fillRect(p[0] - t, p[1] - t, 2 * t, 2 * t);
        }
        g.restore();
        for (const [ar, dec, m] of todas) { const p = punto(ar, dec); if (!p) continue; g.beginPath(); g.arc(p[0], p[1], Math.max(0.7, 2.9 - 0.75 * m), 0, 7); g.fillStyle = Qt.rgba(1, 1, 1, Math.max(0.45, Math.min(1, 1.1 - 0.16 * m))); g.fill(); }
        if (o.nombres !== "no") {
            g.font = Tema.letraMini + "px '" + Tema.letra + "'"; g.fillStyle = Qt.rgba(1, 1, 1, 0.75);
            const puestos = []; // de la más brillante a la menos: el nombre que pisaría a otro no se escribe
            for (const e of todas) {
                const p = e[3] && e[2] < 1.4 ? punto(e[0], e[1]) : null;
                if (!p) continue;
                const w = g.measureText(e[3]).width, x = Math.hypot(p[0] + w + 8 - c, p[1] - c) > R ? p[0] - w - 6 : p[0] + 6;
                if (puestos.some(q => Math.abs(q[1] - p[1]) < Tema.letraMini + 2 && x < q[0] + q[2] + 4 && q[0] < x + w + 4)) continue;
                puestos.push([x, p[1], w]); g.fillText(e[3], x, p[1] + 4);
            }
        }
        g.beginPath(); g.arc(c, c, R, 0, 7); g.lineWidth = 1.5; g.strokeStyle = tinta; g.stroke();
        g.font = "bold " + Tema.letraMini + "px '" + Tema.letra + "'"; g.textAlign = "center"; g.textBaseline = "middle"; g.fillStyle = tinta;
        for (const [t, x, y] of [["N", 0, -1], ["S", 0, 1], ["E", -1, 0], ["O", 1, 0]]) g.fillText(t, c + x * (R + 8), c + y * (R + 8));
    }
    Boton { visible: !raiz.lugar; anchors.centerIn: parent; onTocado: Motor.panel = "ajustes"; Letra { text: "Elegir ciudad"; color: Tema.tenue } }
}
