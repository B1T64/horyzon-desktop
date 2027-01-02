// SPDX-License-Identifier: GPL-3.0-only
// Una planta que crece sola, un poco por día desde que la pusiste. Cada una sale de un número: la misma semilla da siempre la misma planta.
// No es un dibujo guardado: cada rama se parte en otras más finas y más cortas, torcidas al azar, y busca la luz.
import QtQuick
import qs.componentes
import qs.servicios

Item {
    id: raiz
    property string pid
    property var o: ({})
    property bool edita
    property color tinta: Tema.acento // las flores
    readonly property var suyo: Piezas.suyo(pid)
    readonly property int semilla: Number(suyo.semilla) || 1
    readonly property int dias: !pid.includes(":") ? adulta : suyo.desde ? Math.max(0, Math.round((Piezas.fecha(Piezas.hoy) - Piezas.fecha(String(suyo.desde))) / Cielo.msDia)) : 0
    readonly property int adulta: 40 // días; en el catálogo, que todavía no es ninguna, se ve ya crecida
    readonly property int florece: 21
    readonly property real edad: Math.min(1, (dias + asoma) / (adulta + asoma)) // recién puesta ya tiene sus primeras hojas
    readonly property int asoma: 6
    readonly property bool flores: o.clase === "flores"
    implicitWidth: 230; implicitHeight: 240
    // La primera vez guarda qué día se plantó, y una semilla suya.
    Component.onCompleted: Qt.callLater(() => { if (pid && !edita && !suyo.desde) plantar(); }) // después: recién creada todavía no sabe cuál es
    function plantar(): void { Piezas.guardar(pid, { desde: Piezas.hoy, semilla: 1 + Math.floor(Math.random() * 99999) }); }
    HoverHandler { id: encima }
    Canvas {
        id: lienzo
        anchors.fill: parent
        readonly property string cambia: [raiz.semilla, raiz.edad, raiz.flores, raiz.tinta].join()
        onCambiaChanged: requestPaint()
        // Números al azar que se repiten igual con la misma semilla (mulberry32).
        function azar(s: int): var { return () => { s = (s + 0x6D2B79F5) | 0; let t = Math.imul(s ^ (s >>> 15), 1 | s); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; }; }
        onPaint: {
            const g = getContext("2d"), r = azar(raiz.semilla * 7919), e = raiz.edad, tallo = raiz.flores ? "#5f9e58" : "#8a6448", verdes = ["#4f9a5b", "#6dbb63", "#86cf74", "#3f8450"], hondo = raiz.flores ? 3 : 7, suelo = height - 52;
            g.reset(); g.lineCap = "round";
            const hojas = [];
            const rama = (x, y, a, largo, n) => {
                // Cada rama nace cuando su madre ya creció: las puntas son lo último en salir.
                const nace = n / (hondo + 1), va = Math.max(0, Math.min(1, (e - nace * 0.75) / 0.3)), azares = [r(), r(), r(), r(), r(), r()];
                const dobla = (azares[0] - 0.5) * 0.5, l = largo * (0.8 + 0.4 * azares[1]);
                if (va > 0) {
                    const mx = x + Math.cos(a) * l * va * 0.5, my = y + Math.sin(a) * l * va * 0.5, b = a + dobla - 0.12 * Math.sign(Math.cos(a)) * Math.abs(Math.cos(a)), fx = mx + Math.cos(b) * l * va * 0.5, fy = my + Math.sin(b) * l * va * 0.5;
                    g.beginPath(); g.moveTo(x, y); g.quadraticCurveTo(mx, my, fx, fy);
                    g.lineWidth = Math.max(0.8, (raiz.flores ? 3.2 : 11) * Math.pow(0.66, n) * (0.35 + 0.65 * e)); g.strokeStyle = tallo; g.stroke();
                    x = fx; y = fy; a = b;
                }
                if (n >= hondo - 3 && va > 0.25) hojas.push({ x, y, a, v: verdes[Math.floor(azares[2] * verdes.length)], t: va * (raiz.flores ? 11 : 8) * (0.7 + 0.6 * azares[3]), f: n === hondo && azares[4] < (raiz.flores ? 1 : 0.35) });
                // La punta que todavía no se partió lleva sus hojas: una planta chica no es un palo.
                else if (va > 0 && e < ((n + 1) / (hondo + 1)) * 0.75 + 0.06) hojas.push({ x, y, a, v: verdes[Math.floor(azares[2] * verdes.length)], t: 11 * Math.max(0.5, va), f: false });
                if (n === hondo) return;
                const abre = 0.3 + 0.35 * azares[5];
                rama(x, y, a - abre, largo * 0.77, n + 1);
                if (!raiz.flores || n) rama(x, y, a + abre, largo * 0.77, n + 1);
            };
            if (raiz.flores) for (let i = 0; i < 5; ++i) rama(width / 2 + (i - 2) * 11, suelo + 4, -Math.PI / 2 + (i - 2) * 0.13, 52, 0);
            else rama(width / 2, suelo + 4, -Math.PI / 2, 41, 0);
            for (const h of hojas) for (const s of [-1, 1]) {
                const b = h.a + s * 0.9, x = h.x + Math.cos(b) * h.t, y = h.y + Math.sin(b) * h.t, cx = Math.cos(b + 1.57) * h.t * 0.42, cy = Math.sin(b + 1.57) * h.t * 0.42;
                g.beginPath(); g.moveTo(h.x, h.y); g.quadraticCurveTo((h.x + x) / 2 + cx, (h.y + y) / 2 + cy, x, y); g.quadraticCurveTo((h.x + x) / 2 - cx, (h.y + y) / 2 - cy, h.x, h.y); g.fillStyle = h.v; g.fill();
            }
            const abiertas = Math.max(0, Math.min(1, (raiz.dias - raiz.florece + 1) / 7));
            if (abiertas) for (const h of hojas.filter(h => h.f)) {
                const t = (raiz.flores ? 5.5 : 3) * abiertas;
                for (let k = 0; k < 5; ++k) { const b = h.a + k * 2 * Math.PI / 5; g.beginPath(); g.arc(h.x + Math.cos(b) * t, h.y + Math.sin(b) * t, t * 0.78, 0, 7); g.fillStyle = Qt.lighter(raiz.tinta, 1 + 0.06 * (k % 2)); g.fill(); }
                g.beginPath(); g.arc(h.x, h.y, t * 0.6, 0, 7); g.fillStyle = "#ffd98a"; g.fill();
            }
            // La maceta, con la luz desde la izquierda.
            const m = width / 2, luz = g.createLinearGradient(m - 34, 0, m + 34, 0); luz.addColorStop(0, "#c9785a"); luz.addColorStop(0.35, "#b9654a"); luz.addColorStop(1, "#7d3f30");
            g.fillStyle = "#3a2a22"; g.beginPath(); g.ellipse(m - 29, suelo - 4, 58, 12); g.fill();
            g.fillStyle = luz; g.beginPath(); g.moveTo(m - 29, suelo + 8); g.lineTo(m + 29, suelo + 8); g.lineTo(m + 21, height - 6); g.quadraticCurveTo(m, height, m - 21, height - 6); g.closePath(); g.fill();
            g.beginPath(); g.moveTo(m - 34, suelo + 1); g.quadraticCurveTo(m, suelo + 9, m + 34, suelo + 1); g.lineTo(m + 33, suelo + 12); g.quadraticCurveTo(m, suelo + 20, m - 33, suelo + 12); g.closePath(); g.fill();
        }
    }
    Row {
        visible: encima.hovered && !raiz.edita
        anchors { top: parent.top; horizontalCenter: parent.horizontalCenter }
        Letra { anchors.verticalCenter: parent.verticalCenter; text: raiz.dias ? "Día " + (raiz.dias + 1) : "Recién plantada"; tamano: Tema.letraChica; color: Tema.tenue }
        Boton { onTocado: raiz.plantar(); Letra { text: "Plantar otra"; tamano: Tema.letraChica } }
    }
}
