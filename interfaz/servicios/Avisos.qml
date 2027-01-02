// SPDX-License-Identifier: GPL-3.0-only
// Recibe los avisos y decide cuáles se muestran. Con un juego en pantalla completa se guardan sin interrumpir.
// Los guardados sobreviven a una caída de la interfaz: van a la carpeta de la sesión, que está en la memoria y se borra al apagar. Nunca al disco.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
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
    readonly property int masGuardados: 50
    readonly property int letrasGuardadas: 1000 // de cada texto: un programa puede mandar cualquier cosa
    readonly property int msJuntar: 200 // si llegan varios seguidos se escribe una vez
    property var todos: [] // el más nuevo primero; también los propios y los de antes de una caída
    readonly property var lista: todos.filter(a => !a.propio) // los de los programas: los que se cuentan en la barra, el dock y el bloqueo
    // Avisos sin leer de un programa: por su identificador, o por el nombre con que firma ("Brave" es "Brave Web Browser").
    function cuantos(id: string, nombre: string): int {
        const n = nombre.toLowerCase();
        return lista.filter(a => { const f = (a.appName ?? "").toLowerCase(); return (a.desktopEntry && a.desktopEntry.replace(/\.desktop$/, "") === id) || (f.length >= nombreMinimo && n.startsWith(f)); }).length;
    }
    // Un <img> en el texto haría que el escritorio lo baje de internet: avisaría que se leyó, y desde dónde. Queda solo la letra.
    function sinImagenes(t: string): string { return t.replace(/<\s*img[^>]*>?/gi, "").replace(/<(?!\/?(b|i|u|a|br)(\s[^<]*|\/)?>)/gi, "&lt;"); }
    function sacar(n: var): void {
        if (!emergentes.includes(n)) return; // ya se cerró
        emergentes = emergentes.filter(x => x !== n);
        if (n.transient) n.expire(); // pasajero: no queda en ningún lado
    }
    function mostrar(n: var): void {
        const r = [n, ...emergentes];
        emergentes = r.slice(0, aLaVez);
        for (const x of r.slice(aLaVez)) if (x.transient) x.expire();
    }
    function anotar(n: var): void {
        const r = [n, ...todos];
        todos = r.slice(0, masGuardados);
        for (const x of r.slice(masGuardados)) x.dismiss();
    }
    function olvidar(n: var): void {
        emergentes = emergentes.filter(x => x !== n);
        if (todos.includes(n)) todos = todos.filter(x => x !== n);
    }
    // Uno que no es de un programa vivo: propio, o de antes de una caída.
    function suelto(datos: var): var { const n = Object.assign({ desktopEntry: "", image: "", actions: [], urgency: 1 }, datos); n.dismiss = () => olvidar(n); return n; }
    function guardar(): void {
        if (!archivo.leido) return;
        const corto = t => String(t ?? "").slice(0, letrasGuardadas);
        archivo.setText(JSON.stringify(todos.map(a => ({ propio: !!a.propio, appName: corto(a.appName), desktopEntry: corto(a.desktopEntry), appIcon: corto(a.appIcon), image: a.propio ? corto(a.image) : "", summary: corto(a.summary), body: corto(a.body), urgency: a.urgency }))));
    }
    onTodosChanged: juntar.restart()
    Timer { id: juntar; interval: raiz.msJuntar; onTriggered: raiz.guardar() }
    FileView {
        id: archivo
        property bool leido: false
        blockWrites: true
        printErrors: false
        onLoaded: {
            if (leido) return;
            let antes = [];
            try { antes = JSON.parse(text()).filter(a => typeof a.summary === "string" && typeof a.body === "string"); } catch (e) {} // vacío la primera vez
            leido = true;
            raiz.todos = [...raiz.todos, ...antes.map(a => raiz.suelto(a))].slice(0, raiz.masGuardados);
        }
    }
    // Nace legible solo para el usuario; después, al escribirlo, conserva el permiso.
    Process {
        readonly property string ruta: Quickshell.env("XDG_RUNTIME_DIR") + "/horyzon-avisos-" + Quickshell.env("WAYLAND_DISPLAY")
        running: true
        command: ["sh", "-c", "umask 077; [ -e \"$1\" ] || : > \"$1\"; chmod 600 \"$1\"", "sh", ruta]
        onExited: archivo.path = ruta
    }
    function usar(n: var): void {
        if (n.alTocar) { n.alTocar(); n.dismiss(); return; }
        const a = n.actions.find(x => x.identifier === "default");
        if (a) a.invoke(); else n.dismiss();
        sacar(n);
    }
    // Cartelito propio: no pasa por el sistema de avisos, y queda en la lista.
    function nota(titulo: string, texto: string, icono: string, largo: bool, alTocar: var, botones: var, imagen: var): void {
        const n = suelto({ propio: true, summary: titulo, body: texto, appIcon: icono, image: imagen ? "file://" + encodeURI(imagen) : "", expireTimeout: largo ? msLargo : msCorto, alTocar });
        // En la lista queda sin botones: "Deshacer" o "Cerrar" un rato después harían otra cosa.
        const guardado = suelto(n);
        n.actions = botones ?? [];
        n.dismiss = () => { olvidar(n); guardado.dismiss(); };
        anotar(guardado);
        mostrar(n);
    }
    function vaciar(): void {
        const estaban = new Set([...emergentes, ...todos]);
        emergentes = []; todos = [];
        for (const n of estaban) n.dismiss();
        guardar();
    }
    NotificationServer {
        id: servidor
        keepOnReload: false // al recargar la interfaz vuelven del archivo, como después de una caída
        actionsSupported: true
        bodyMarkupSupported: true
        imageSupported: true
        persistenceSupported: true
        onNotification: n => {
            n.tracked = !n.transient || !(raiz.noMolestar || Motor.juego);
            if (!n.tracked) return;
            // niri avisa cada captura en inglés; ya hay un aviso propio que además deja marcarla.
            if (n.appName === "niri" && n.summary === "Screenshot captured") { n.dismiss(); return; }
            n.closed.connect(() => raiz.olvidar(n));
            if (!n.transient) raiz.anotar(n);
            if (raiz.noMolestar || Motor.juego) return;
            raiz.mostrar(n);
        }
    }
}
