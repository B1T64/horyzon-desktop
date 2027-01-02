// SPDX-License-Identifier: GPL-3.0-only
// Para las ventanas que casi no cambian (el dock, el reloj). Al cambiar la resolución, Qt les cambia el tamaño o el lugar pero eso
// recién se ve con el dibujo siguiente: el dock quedaba aplastado y el reloj desaparecía hasta el otro minuto. Esto pide ese dibujo.
import QtQuick

Item {
    id: raiz
    required property var mira // lo que, al cambiar, pide otro dibujo
    onMiraChanged: { cuadros.faltan = 3; cuadros.restart(); }
    Timer { id: cuadros; property int faltan: 0; interval: 60; repeat: true; running: false; onTriggered: { punto.visible = !punto.visible; if (--faltan <= 0) stop(); } }
    Rectangle { id: punto; width: 1; height: 1; color: Qt.rgba(0, 0, 0, 0.004) }
}
