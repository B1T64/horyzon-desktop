// SPDX-License-Identifier: GPL-3.0-only
// Luz nocturna. IDEA de GNOME y Night Theme Switcher; el cambio de color lo hace nucleo/src/equipo/luz.cpp.
pragma Singleton
import QtQuick
import Quickshell
import qs.servicios

Singleton {
    id: raiz
    readonly property var _a: Motor.ajustes.noche ?? ({})
    readonly property string modo: _a.modo ?? "no" // no, si, horario
    readonly property int calida: _a.kelvin ?? 4000
    readonly property int desde: _a.desde ?? 20
    readonly property int hasta: _a.hasta ?? 7
    property bool sirve: true
    readonly property bool activa: modo === "si" || (modo === "horario" && (desde > hasta ? reloj.hours >= desde || reloj.hours < hasta : reloj.hours >= desde && reloj.hours < hasta))
    // De a poco, para que no se note el salto.
    property real kelvin: activa ? calida : 6500
    Behavior on kelvin { NumberAnimation { duration: 1500 } }
    readonly property int paso: Math.round(kelvin / 50) * 50
    property bool _mandado: false
    function mandar(): void { if (paso < 6500 || _mandado) { Motor.pedir("luz", { kelvin: paso }); _mandado = paso < 6500; } }
    onPasoChanged: mandar()
    Connections { target: Motor; function onEmpezo(): void { raiz.mandar(); } }
    SystemClock { id: reloj; precision: SystemClock.Minutes }
    function alternar(): void { Motor.ajustar({ noche: { modo: activa ? "no" : "si" } }); }
}
