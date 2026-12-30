// SPDX-License-Identifier: GPL-3.0-only
// Los mouse finos y los paneles táctiles parten cada muesca de la rueda en varios eventos: esto los junta.
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: raiz
    property int resto: 0
    Timer { id: olvidar; interval: 400; onTriggered: raiz.resto = 0 }
    // Muescas completas: positivas hacia arriba, casi siempre 0, 1 o -1.
    function sumar(delta: int): int {
        if (resto * delta < 0) resto = 0;
        resto += delta;
        const n = Math.trunc(resto / 120);
        resto -= n * 120;
        olvidar.restart();
        return n;
    }
}
