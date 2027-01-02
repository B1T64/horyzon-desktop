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
    readonly property int aLaVez: 4 // con más, tapan media pantalla
    // Cuánto queda cada uno, en milisegundos. El que manda un programa puede decir otra cosa.
    readonly property int msComun: 6000
    readonly property int msCorto: 4500 // los propios que solo confirman algo
    readonly property int msLargo: 20000 // los propios que hay que leer, o que traen un botón
    readonly property int nombreMinimo: 4 // con menos letras, el nombre con que firma un programa coincide con cualquiera
    readonly property var lista: servidor.trackedNotifications.values.slice().reverse()
    // Avisos sin leer de un programa: por su identificador, o por el nombre con que firma ("Brave" es "Brave Web Browser").
    function cuantos(id: string, nombre: string): int {
        const n = nombre.toLowerCase();
        return lista.filter(a => { const f = (a.appName ?? "").toLowerCase(); return (a.desktopEntry && a.desktopEntry.replace(/\.desktop$/, "") === id) || (f.length >= nombreMinimo && n.startsWith(f)); }).length;
    }
    // Un <img> en el texto haría que el escritorio lo baje de internet: avisaría que se leyó, y desde dónde. Queda solo la letra.
    function sinImagenes(t: string): string { return t.replace(/<\s*img[^>]*>?/gi, "").replace(/<(?!\/?(b|i|u|a|br)(\s[^<]*|\/)?>)/gi, "&lt;"); }
    function sacar(n: var): void { emergentes = emergentes.filter(x => x !== n); }
    function usar(n: var): void {
        if (n.alTocar) { n.alTocar(); sacar(n); return; }
        const a = n.actions.find(x => x.identifier === "default");
        if (a) a.invoke(); else n.dismiss();
        sacar(n);
    }
    // Cartelito propio: no pasa por el sistema de avisos ni queda guardado.
    function nota(titulo: string, texto: string, icono: string, largo: bool, alTocar: var, botones: var, imagen: var): void {
        const n = { summary: titulo, body: texto, appIcon: icono, desktopEntry: "", image: imagen ? "file://" + encodeURI(imagen) : "", actions: botones ?? [], urgency: 1, expireTimeout: largo ? msLargo : msCorto, dismiss: () => sacar(n), alTocar };
        emergentes = [n, ...emergentes].slice(0, raiz.aLaVez);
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
            // niri avisa cada captura en inglés; ya hay un aviso propio que además deja marcarla.
            if (n.appName === "niri" && n.summary === "Screenshot captured") { n.dismiss(); return; }
            n.closed.connect(() => raiz.sacar(n));
            if (raiz.noMolestar || Motor.juego) return;
            raiz.emergentes = [n, ...raiz.emergentes].slice(0, raiz.aLaVez);
        }
    }
}
