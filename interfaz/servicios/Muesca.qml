// SPDX-License-Identifier: GPL-3.0-only
// Los mouse finos y los paneles táctiles parten cada muesca de la rueda en varios eventos: esto los junta.
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: raiz
    property int resto: 0
    readonly property int entera: 120 // lo que Qt manda por una muesca: octavos de grado, y son 15
    readonly property real paso: 0.05 // lo que una muesca sube o baja el volumen y las barras que se arrastran, de 0 a 1
    readonly property int msJuntar: 400 // después de esto ya es otro movimiento
    Timer { id: olvidar; interval: raiz.msJuntar; onTriggered: raiz.resto = 0 }
    // Muescas completas: positivas hacia arriba, casi siempre 0, 1 o -1.
    function sumar(delta: int): int {
        if (resto * delta < 0) resto = 0;
        resto += delta;
        const n = Math.trunc(resto / entera);
        resto -= n * entera;
        olvidar.restart();
        return n;
    }
}
