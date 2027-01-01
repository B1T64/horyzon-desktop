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
    readonly property int nivel: hay ? Math.round(d.percentage * 100) : 0
    readonly property bool enchufada: hay && !UPower.onBattery
    readonly property bool cargando: hay && d.state === UPowerDeviceState.Charging
    readonly property bool poca: hay && !enchufada && nivel <= 20
    readonly property string icono: "battery-level-" + Math.round(nivel / 10) * 10 + (nivel >= 95 && enchufada ? "-plugged-in" : cargando ? "-charging" : enchufada ? "-plugged-in" : "") + "-symbolic"
    function rato(s: real): string { const m = Math.round(s / 60), h = Math.floor(m / 60); return h ? h + " h" + (m % 60 ? " " + m % 60 + " min" : "") : m + " min"; }
    readonly property string estado: !hay ? "" : cargando ? (d.timeToFull > 0 ? "Llena en " + rato(d.timeToFull) : "Cargando") : enchufada ? "Enchufada" : d.timeToEmpty > 0 ? "Alcanza para " + rato(d.timeToEmpty) : "Usando la batería"

    // Un aviso por escalón, y de nuevo recién después de enchufarla.
    property int avisado: 100
    onEnchufadaChanged: if (enchufada) avisado = 100
    readonly property int escalon: !hay || enchufada ? 100 : nivel <= 5 ? 5 : nivel <= 10 ? 10 : nivel <= 20 ? 20 : 100
    onEscalonChanged: avisar.restart()
    Timer { // un respiro: al arrancar, el nivel llega antes que el enchufe
        id: avisar
        interval: 800
        onTriggered: {
            if (raiz.escalon >= raiz.avisado) return;
            raiz.avisado = raiz.escalon;
            Avisos.nota(raiz.escalon <= 5 ? "Se apaga en cualquier momento" : "Queda poca batería", "Queda " + raiz.nivel + "%. " + (raiz.escalon <= 5 ? "Guardá lo que estés haciendo y enchufala." : raiz.estado + "."), raiz.escalon <= 10 ? "battery-caution-symbolic" : "battery-low-symbolic", true);
        }
    }
}
