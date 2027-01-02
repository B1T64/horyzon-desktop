// SPDX-License-Identifier: GPL-3.0-only
// Lo que avisa a una hora o cada tanto. Va aparte de las piezas porque con dos pantallas cada pieza está dos veces, y el aviso tiene que ser uno.
// Existe recién cuando se pone una pieza que lo usa.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Wayland

Singleton {
    id: raiz
    SystemClock { id: reloj; precision: SystemClock.Minutes }
    readonly property string hora: Qt.formatTime(reloj.date, "HH:mm")

    // Los remedios: { n: nombre, h: "08:00", tomado: "2027-01-02" }.
    readonly property var remedios: { const l = Piezas.suyo("remedios").lista; return Array.isArray(l) ? l.filter(r => typeof r?.n === "string" && /^\d\d:\d\d$/.test(r.h)).sort((a, b) => a.h.localeCompare(b.h)) : []; }
    property var avisados: ({}) // "nombre hora día": una vez cada uno, aunque no se marque
    function tomado(r: var, si: bool): void { Piezas.guardar("remedios", { lista: remedios.map(x => x.n === r.n && x.h === r.h ? { n: x.n, h: x.h, tomado: si ? Piezas.hoy : "" } : x) }); }
    onHoraChanged: mirar()
    onRemediosChanged: Qt.callLater(mirar) // recién puesta, la pieza todavía no figura en su lugar
    // Si la PC estaba apagada a esa hora, avisa al prenderla.
    function mirar(): void {
        if (Diseno.zona("remedios") === "") return;
        for (const r of remedios) {
            const k = [r.n, r.h, Piezas.hoy].join(" ");
            if (r.h > hora || r.tomado === Piezas.hoy || avisados[k]) continue;
            avisados[k] = true;
            Avisos.nota(r.n, r.h === hora ? "Es la hora: " + r.h : "Era a las " + r.h, "alarm-symbolic", true, null, [{ text: "Ya lo tomé", invoke: () => tomado(r, true) }]);
        }
    }

    // El descanso de la vista: cuenta solo mientras se usa la PC. Un rato sin tocarla ya es un descanso.
    readonly property bool descansa: Diseno.zona("descanso") !== ""
    readonly property int cada: Piezas.elegidas("descanso", Catalogo.de("descanso")).cada ?? 20 // minutos
    readonly property int alejado: 120 // segundos sin tocar nada
    property int llevo: 0 // minutos
    IdleMonitor { id: quieto; enabled: raiz.descansa; timeout: raiz.alejado; onIsIdleChanged: if (isIdle) raiz.llevo = 0 }
    Timer {
        interval: 60000; repeat: true; running: raiz.descansa && !quieto.isIdle && !Motor.bloqueado
        onTriggered: {
            if (++raiz.llevo < raiz.cada || Motor.juego) return; // jugando espera a que se termine
            raiz.llevo = 0;
            Avisos.nota("Descansá la vista", "Mirá algo lejos por 20 segundos", "view-reveal-symbolic", false);
        }
    }
}
