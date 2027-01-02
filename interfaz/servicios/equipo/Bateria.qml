// SPDX-License-Identifier: GPL-3.0-only
// La batería de una notebook. En una PC de escritorio "hay" es falso y no se ve nada.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.UPower
import qs.servicios

Singleton {
    id: raiz
    readonly property var d: UPower.displayDevice
    readonly property bool hay: (d?.ready ?? false) && d.isLaptopBattery && d.isPresent
    // Los tres avisos, en porcentaje.
    readonly property int nivelPoco: 20
    readonly property int nivelBajo: 10
    readonly property int nivelCritico: 5
    readonly property int llena: 95 // muchas no pasan de acá aunque digan que terminaron
    readonly property int sinAviso: 100
    readonly property int nivel: hay ? Math.round(d.percentage * 100) : 0
    readonly property bool enchufada: hay && !UPower.onBattery
    readonly property bool cargando: hay && d.state === UPowerDeviceState.Charging
    readonly property bool poca: hay && !enchufada && nivel <= nivelPoco
    readonly property string icono: "battery-level-" + Math.round(nivel / 10) * 10 + (nivel >= llena && enchufada ? "-plugged-in" : cargando ? "-charging" : enchufada ? "-plugged-in" : "") + "-symbolic"
    function rato(s: real): string { const m = Math.round(s / 60), h = Math.floor(m / 60); return h ? h + " h" + (m % 60 ? " " + m % 60 + " min" : "") : m + " min"; }
    readonly property string estado: !hay ? "" : cargando ? (d.timeToFull > 0 ? "Llena en " + rato(d.timeToFull) : "Cargando") : enchufada ? "Enchufada" : d.timeToEmpty > 0 ? "Alcanza para " + rato(d.timeToEmpty) : "Usando la batería"

    // Un aviso por escalón, y de nuevo recién después de enchufarla.
    property int avisado: sinAviso
    onEnchufadaChanged: if (enchufada) avisado = sinAviso
    readonly property int escalon: !hay || enchufada ? sinAviso : [nivelCritico, nivelBajo, nivelPoco].find(n => nivel <= n) ?? sinAviso
    onEscalonChanged: avisar.restart()
    readonly property int msRespiro: 800 // al arrancar, el nivel llega antes que el enchufe
    Timer {
        id: avisar
        interval: raiz.msRespiro
        onTriggered: {
            if (raiz.escalon >= raiz.avisado) return;
            raiz.avisado = raiz.escalon;
            const critico = raiz.escalon <= raiz.nivelCritico;
            Avisos.nota(critico ? "Se apaga en cualquier momento" : "Queda poca batería",
                "Queda " + raiz.nivel + "%. " + (critico ? "Guardá lo que estés haciendo y enchufala." : raiz.estado + "."),
                raiz.escalon <= raiz.nivelBajo ? "battery-caution-symbolic" : "battery-low-symbolic", true);
        }
    }
}
