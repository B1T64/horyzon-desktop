// SPDX-License-Identifier: GPL-3.0-only
// Recibe los avisos y decide cuáles se muestran. Con un juego en pantalla completa se guardan sin interrumpir.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications

Singleton {
    id: raiz
    property bool noMolestar: false
    property var emergentes: []
    readonly property var lista: servidor.trackedNotifications.values.slice().reverse()
    function sacar(n: var): void { emergentes = emergentes.filter(x => x !== n); }
    function usar(n: var): void {
        const a = n.actions.find(x => x.identifier === "default");
        if (a) a.invoke(); else n.dismiss();
        sacar(n);
    }
    function vaciar(): void { emergentes = []; for (const n of servidor.trackedNotifications.values.slice()) n.dismiss(); }
    NotificationServer {
        id: servidor
        actionsSupported: true
        bodyMarkupSupported: true
        imageSupported: true
        persistenceSupported: true
        onNotification: n => {
            n.tracked = !n.transient || !(raiz.noMolestar || Motor.juego);
            if (!n.tracked) return;
            n.closed.connect(() => raiz.sacar(n));
            if (raiz.noMolestar || Motor.juego) return;
            raiz.emergentes = [n, ...raiz.emergentes].slice(0, 4);
        }
    }
}
