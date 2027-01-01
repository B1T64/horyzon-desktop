// SPDX-License-Identifier: GPL-3.0-only
// Animación con el mismo resorte que usa niri para las ventanas (la curva la calcula nucleo/src/base/resorte.hpp).
import QtQuick
import qs.servicios

NumberAnimation {
    property string tipo: "mover"
    readonly property var _c: Motor.curvas[tipo]
    duration: _c?.ms ?? 250
    easing.type: _c ? Easing.BezierSpline : Easing.OutCubic
    easing.bezierCurve: _c?.curva ?? [0, 0, 1, 1, 1, 1]
}
