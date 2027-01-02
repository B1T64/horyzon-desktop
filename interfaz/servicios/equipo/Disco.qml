// SPDX-License-Identifier: GPL-3.0-only
// Cuánto lugar queda en el disco. Se mira cada 5 minutos, y solo si alguna pieza lo muestra.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.servicios

Singleton {
    id: raiz
    property double total: 0
    property double libre: 0
    readonly property int msMirar: 5 * 60 * 1000
    readonly property double gbBytes: 1e9 // de mil, como los cuenta quien vende el disco
    readonly property double tbBytes: 1e12
    function gb(b: double): string { return b >= tbBytes ? (b / tbBytes).toFixed(1).replace(".", ",") + " TB" : Math.round(b / gbBytes) + " GB"; }
    Process {
        id: df
        command: ["df", "-B1", "--output=size,avail", Quickshell.env("HOME")]
        stdout: StdioCollector { onStreamFinished: { const [t, l] = (text.trim().split("\n")[1] ?? "").trim().split(/\s+/).map(Number); if (t > 0) { raiz.total = t; raiz.libre = l; } } }
    }
    Timer { interval: raiz.msMirar; repeat: true; running: true; triggeredOnStart: true; onTriggered: if (!Motor.juego) df.running = true }
}
