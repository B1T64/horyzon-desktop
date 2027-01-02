// SPDX-License-Identifier: GPL-3.0-only
// A qué hora sale y se pone el sol, y por dónde va. Usa la ciudad del clima; la cuenta se hace acá, sin internet.
import QtQuick
import Quickshell
import qs.componentes
import qs.servicios
import qs.servicios.equipo

Column {
    id: raiz
    property var o: ({})
    property color tinta: Tema.acento
    readonly property var lugar: Clima.lugar
    readonly property var hoy: lugar ? Cielo.sol(reloj.date, lugar.lat, lugar.lon) : null
    readonly property bool polar: hoy?.siempre !== undefined
    readonly property real minutos: hoy && !polar ? (hoy.pone - hoy.sale) / 60000 : 0
    readonly property real quedan: hoy && !polar ? (hoy.pone - reloj.date) / 60000 : 0
    readonly property bool esDia: hoy !== null && (polar ? hoy.siempre : reloj.date > hoy.sale && quedan > 0)
    readonly property real parteDelDia: (reloj.hours * 60 + reloj.minutes) / 1440
    function hora(f: var): string { return f.toLocaleString(Qt.locale("es_AR"), "HH:mm"); }
    function largo(m: real): string { return Math.floor(m / 60) + " h " + Math.floor(m % 60) + " min"; }
    width: 250
    spacing: 6
    SystemClock { id: reloj; precision: SystemClock.Minutes }
    Boton { visible: !raiz.lugar; onTocado: Motor.panel = "ajustes"; Letra { text: "Elegir ciudad para ver el sol"; color: Tema.tenue } }
    Letra { visible: raiz.hoy !== null; text: raiz.polar ? (raiz.esDia ? "Hoy el sol no se pone" : "Hoy el sol no sale") : raiz.esDia ? "Quedan " + raiz.largo(raiz.quedan) + " de sol" : raiz.quedan > 0 ? "Sale a las " + raiz.hora(raiz.hoy.sale) : "Ya se puso el sol"; tamano: Tema.letraGrande; fuerte: true }
    Canvas {
        id: arco
        readonly property int cielo: 46 // píxeles de alto, del mediodía a la medianoche
        readonly property int radioSol: 6
        visible: raiz.hoy !== null && !raiz.polar
        width: parent.width; height: cielo + 2 * radioSol
        // Repinta solo si el sol se corrió un píxel, o si cambió un color.
        readonly property string pinta: [Math.round(raiz.parteDelDia * width), raiz.hoy?.sale, raiz.tinta, Tema.texto].join()
        onPintaChanged: requestPaint()
        function lugarDe(f: var): real { return (f.getHours() * 60 + f.getMinutes()) / 1440 * width; }
        onPaint: {
            if (!raiz.hoy) return; // sin ciudad elegida
            const g = getContext("2d"), h = raiz.hoy, medio = lugarDe(h.sube), y = px => radioSol + cielo / 2 - cielo / 2 * Math.cos((px - medio) / width * 2 * Math.PI), suelo = y(lugarDe(h.sale)), ahora = raiz.parteDelDia * width;
            g.reset();
            const curva = (a, b) => { g.beginPath(); for (let px = a; px <= b; px += 2) px === a ? g.moveTo(px, y(px)) : g.lineTo(px, y(px)); };
            curva(0, width); g.lineWidth = 2; g.strokeStyle = Qt.alpha(Tema.texto, 0.18); g.stroke();
            curva(lugarDe(h.sale), lugarDe(h.pone)); g.strokeStyle = raiz.tinta; g.stroke(); g.closePath(); g.fillStyle = Qt.alpha(raiz.tinta, 0.14); g.fill();
            g.fillStyle = Qt.alpha(Tema.texto, 0.22); g.fillRect(0, suelo, width, 1);
            g.beginPath(); g.arc(Math.max(radioSol, Math.min(width - radioSol, ahora)), y(ahora), radioSol, 0, 2 * Math.PI); g.fillStyle = raiz.esDia ? "#ffd166" : Qt.tint(Tema.fondo, Qt.alpha(Tema.texto, 0.45)); g.fill();
        }
    }
    Item {
        visible: arco.visible
        width: parent.width; height: Tema.altoPieza - 8
        Row { spacing: Tema.juntas; Simbolo { nombre: "daytime-sunrise-symbolic"; tinta: raiz.tinta } Letra { text: raiz.hoy?.sale ? raiz.hora(raiz.hoy.sale) : "" } }
        Row { anchors.right: parent.right; spacing: Tema.juntas; Simbolo { nombre: "daytime-sunset-symbolic"; tinta: raiz.tinta } Letra { text: raiz.hoy?.pone ? raiz.hora(raiz.hoy.pone) : "" } }
    }
    Letra { visible: arco.visible && raiz.o.largo !== "no"; text: (raiz.lugar?.nombre ?? "") + " · " + raiz.largo(raiz.minutos) + " de luz"; tamano: Tema.letraChica; color: Tema.tenue }
}
