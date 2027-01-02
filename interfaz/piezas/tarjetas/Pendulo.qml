// SPDX-License-Identifier: GPL-3.0-only
// Un péndulo doble: dos palos atados, y nunca repite el mismo camino. Es la física de verdad, sin rozamiento, resuelta de a pasitos (Runge-Kutta de orden 4).
// Se mueve solo un rato al tocarlo y después se queda quieto, para no gastar.
import QtQuick
import qs.componentes
import qs.servicios

Canvas {
    id: raiz
    property var o: ({})
    property color tinta: Tema.acento
    property var e: [2.2, 2.6, 0, 0] // los dos ángulos y sus velocidades
    property var estela: []
    property real queda: 0 // segundos
    readonly property real dura: o.dura ?? 30
    readonly property int puntos: 260
    readonly property real gravedad: 9.8
    readonly property real brazo: 0.5 // metros, los dos iguales; también pesan lo mismo
    readonly property real paso: 0.005 // segundos: en medio minuto la energía cambia una diezmilésima; con el doble, treinta veces más
    readonly property real cuadros: 1 / 30
    implicitWidth: 220; implicitHeight: 220
    function derivada(e: var): var {
        const [a, b, u, v] = e, d = a - b, s = Math.sin(d), c = Math.cos(d), g = gravedad / brazo, k = 2 - c * c;
        return [u, v, (-s * (v * v + u * u * c) - g * (2 * Math.sin(a) - Math.sin(b) * c)) / k, (s * (2 * u * u + v * v * c) + 2 * g * (Math.sin(a) * c - Math.sin(b))) / k];
    }
    function avanzar(h: real): void {
        const mas = (x, d, f) => x.map((v, i) => v + d[i] * f), k1 = derivada(e), k2 = derivada(mas(e, k1, h / 2)), k3 = derivada(mas(e, k2, h / 2)), k4 = derivada(mas(e, k3, h));
        e = e.map((v, i) => v + h / 6 * (k1[i] + 2 * k2[i] + 2 * k3[i] + k4[i]));
    }
    function punta(): var { const l = width / 4 - 6, c = width / 2, x = c + l * Math.sin(e[0]), y = c + l * Math.cos(e[0]); return [x, y, x + l * Math.sin(e[1]), y + l * Math.cos(e[1])]; }
    Timer {
        interval: 1000 * raiz.cuadros; repeat: true; running: raiz.queda > 0 && !Motor.juego && !Motor.bloqueado
        onTriggered: { for (let t = 0; t < raiz.cuadros; t += raiz.paso) raiz.avanzar(raiz.paso); raiz.queda -= raiz.cuadros; const p = raiz.punta(); raiz.estela = [...raiz.estela.slice(1 - raiz.puntos), [p[2], p[3]]]; raiz.requestPaint(); }
    }
    onTintaChanged: requestPaint()
    onPaint: {
        const g = getContext("2d"), [x, y, a, b] = punta(), c = width / 2, n = estela.length, tramo = 20;
        g.reset(); g.lineCap = "round"; g.lineJoin = "round";
        for (let i = 0; i + 1 < n; i += tramo) { g.beginPath(); g.moveTo(...estela[i]); for (let j = i + 1; j <= Math.min(n - 1, i + tramo); ++j) g.lineTo(...estela[j]); g.strokeStyle = Qt.alpha(tinta, 0.08 + 0.8 * i / n); g.lineWidth = 1.5; g.stroke(); }
        g.beginPath(); g.moveTo(c, c); g.lineTo(x, y); g.lineTo(a, b); g.strokeStyle = Tema.texto; g.lineWidth = 2.5; g.stroke();
        for (const [px, py, t, k] of [[c, c, 3, Tema.tenue], [x, y, 6, Tema.texto], [a, b, 8, tinta]]) { g.beginPath(); g.arc(px, py, t, 0, 7); g.fillStyle = k; g.fill(); }
    }
    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { if (raiz.queda > 0) { raiz.queda = 0; return; } raiz.estela = []; raiz.e = [1.6 + 1.4 * Math.random(), 1.6 + 2.6 * Math.random(), 0, 0]; raiz.queda = raiz.dura; } }
    Letra { visible: !raiz.estela.length; anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter } text: "Tocalo para soltarlo"; tamano: Tema.letraChica; color: Tema.tenue }
}
