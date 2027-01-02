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
    // Temperatura de la luz, en kelvin: menos es más naranja.
    readonly property int deDia: 6500 // la de la pantalla sin tocar
    readonly property int menosCalida: 6000 // las dos puntas de lo que se elige en Ajustes
    readonly property int masCalida: 2000
    readonly property int salto: 50 // de a cuánto cambia: más fino no se ve y son más pedidos
    property bool sirve: true
    readonly property bool activa: modo === "si" || (modo === "horario" && (desde > hasta ? reloj.hours >= desde || reloj.hours < hasta : reloj.hours >= desde && reloj.hours < hasta))
    // De a poco, para que no se note el salto.
    property real kelvin: activa ? calida : deDia
    Behavior on kelvin { NumberAnimation { duration: raiz.msCambio } }
    readonly property int msCambio: 1500
    readonly property int paso: Math.round(kelvin / salto) * salto
    property bool _mandado: false
    function mandar(): void { if (paso < deDia || _mandado) { Motor.pedir("luz", { kelvin: paso }); _mandado = paso < deDia; } }
    onPasoChanged: mandar()
    Connections { target: Motor; function onEmpezo(): void { raiz.mandar(); } }
    SystemClock { id: reloj; precision: SystemClock.Minutes }
    function alternar(): void { Motor.ajustar({ noche: { modo: activa ? "no" : "si" } }); }
}
