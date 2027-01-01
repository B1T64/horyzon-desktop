// SPDX-License-Identifier: GPL-3.0-only
// Línea de los últimos minutos. valores: de 0 a 1.
import QtQuick
import qs.servicios

Canvas {
    property var valores: []
    property color tinta: Tema.acento
    onValoresChanged: requestPaint()
    onTintaChanged: requestPaint()
    onPaint: {
        const c = getContext("2d"), n = valores.length;
        c.reset();
        if (n < 2) return;
        const x = i => width - (n - 1 - i) * width / 59, y = i => height - 1 - Math.max(0, Math.min(1, valores[i])) * (height - 3);
        c.beginPath();
        c.moveTo(x(0), y(0));
        for (let i = 1; i < n; i++) c.lineTo(x(i), y(i));
        c.lineWidth = 2; c.strokeStyle = tinta; c.stroke();
        c.lineTo(x(n - 1), height); c.lineTo(x(0), height); c.closePath();
        c.fillStyle = Qt.alpha(tinta, 0.18); c.fill();
    }
}
