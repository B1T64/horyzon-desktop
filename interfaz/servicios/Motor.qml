// SPDX-License-Identifier: GPL-3.0-only
// Puente con el motor de C++: manda pedidos y guarda lo último que contó.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.servicios.equipo

Singleton {
    id: raiz
    property var ajustes: ({})
    property var curvas: ({})
    property var ventanas: []
    property var escritorios: []
    property var cajon: []
    property var foco: null
    property var actual: null // la última ventana usada del grupo en pantalla: sigue siendo esa aunque un panel tenga el teclado
    readonly property var ventanaActual: ventanas.find(v => v.id === actual) ?? null
    property int detallan: 0 // cuántas piezas muestran internet o programas: solo entonces se miden
    property string cerrada: "" // lo último que se cerró
    property var menu: null   // ver Menu.qml
    readonly property bool niri: ajustes.motor === "niri"
    property bool vista: false
    property bool lienzos: false // el motor de ventanas sabe de grupos sin bordes (Lienzo.qml)
    property var camara: null // qué parte del plano se ve. Llega aparte: cambia en cada cuadro mientras se mueve
    property bool juego: false
    property bool completa: false
    property var copias: []
    property var fichas: ({})
    property var sistema: ({})
    property var detalle: ({}) // red y programas, solo con el monitor abierto
    property var historia: []  // las últimas mediciones
    readonly property int mediciones: 60 // tres minutos
    property string terminado: ""
    property var miniaturas: ({}) // ventana -> { ruta, ancho, alto }
    property string captura: ""
    property var imagenes: [] // capturas fijadas en pantalla
    readonly property string temporal: Quickshell.env("XDG_RUNTIME_DIR") + "/horyzon-copias-" + Quickshell.env("WAYLAND_DISPLAY")
    function soltarImagen(ruta: string): void { imagenes = imagenes.filter(x => x !== ruta); }
    property var resultados: []
    signal calculado(string texto, string resultado) // la respuesta a "calcular"
    property bool miran: false // otro programa está viendo la pantalla
    property string panel: "" // buscador, copiado, avisos, control, notas, ajustes, sesion, musica, sistema, marcar o nada
    property string textoInicial: ""
    property bool esperando: false // se empezó a escribir en la vista y el buscador todavía no abrió
    property bool cafe: false
    // Si la interfaz se cayó con la pantalla bloqueada, arranca bloqueada (ver "iniciar").
    property bool bloqueado: Quickshell.env("HORYZON_BLOQUEADO") === "1"
    // Lo que se cae se deja afuera solo, por un rato (ver "iniciar"): un panel que falló dos veces, o todo menos lo básico.
    property var sin: (Quickshell.env("HORYZON_SIN") ?? "").split(" ").filter(x => x)
    readonly property int basico: Number(Quickshell.env("HORYZON_BASICO")) || 0 // minutos, o 0
    property bool dicho: false // una vez sola: el motor también vuelve a empezar cuando se cae él
    onEmpezo: if (basico && !dicho) { dicho = true; Avisos.nota("La barra se cayó varias veces", "Dejé lo básico y tus ventanas siguen igual. En " + basico + " minutos vuelve todo solo.", "dialog-warning-symbolic", true, null,
        [{ identifier: "volver", text: "Probar ahora", invoke: () => Qt.exit(raiz.empezarDeNuevo) }]); }
    // Los minutos de "basico". Con la paciencia de fábrica, 30 s, 2000 * 30 es un minuto justo; las pruebas la achican y esto se apura igual.
    Timer { interval: raiz.basico * 2000 * raiz.paciencia; repeat: true; running: raiz.basico > 0; onTriggered: if (!raiz.bloqueado && !raiz.panel && !raiz.completa) Qt.exit(raiz.empezarDeNuevo) }
    // Antes de abrir un panel queda anotado cuál es: si se cae todo, "iniciar" sabe por cuál fue.
    property string anotado: ""
    FileView { id: anotador; path: Quickshell.env("HORYZON_ANOTADO") ?? ""; blockWrites: true; atomicWrites: false; printErrors: false }
    onPanelChanged: {
        if (sin.includes(panel)) {
            const cual = panel; panel = "";
            Avisos.nota("Esto falló dos veces y lo dejé cerrado", "Lo demás sigue entero.", "dialog-warning-symbolic", true, null, [{ identifier: "probar", text: "Probar de nuevo", invoke: () => { sin = sin.filter(x => x !== cual); panel = cual; } }]);
            return;
        }
        if (anotador.path) anotador.setText(panel);
        anotado = panel;
    }
    property bool sinBloqueo: false
    function rota(parte: string): void { // la llama shell.qml
        if (parte === "Bloqueo") sinBloqueo = true;
        Qt.callLater(() => Avisos.nota("Una parte no abrió: " + parte, "Lo demás sigue funcionando.", "dialog-warning-symbolic", true));
    }
    property var alBloquear: null // comando para cuando ya está tapada: suspender
    readonly property string marca: Quickshell.env("XDG_RUNTIME_DIR") + "/horyzon-bloqueado-" + Quickshell.env("WAYLAND_DISPLAY")
    onBloqueadoChanged: {
        // Sin la pantalla de bloqueo no se puede hacer de cuenta que está bloqueada.
        if (bloqueado && sinBloqueo) { bloqueado = false; Avisos.nota("No pude bloquear la pantalla", "La pantalla de bloqueo no abrió. Cerrá la sesión si te vas.", "dialog-error-symbolic", true); return; }
        panel = ""; menu = null; Quickshell.execDetached(bloqueado ? ["touch", marca] : ["rm", "-f", marca]); }
    signal empezo
    signal saltoHora // la PC se despertó, o se corrigió el reloj
    readonly property int empezarDeNuevo: 3 // con este código "iniciar" levanta la interfaz entera, y no lo cuenta como caída

    property string alCapturar: "" // qué hacer con la captura que está por llegar: guardar o marcar
    function capturada(ruta: string, luego: string): void {
        captura = ruta;
        if (luego === "marcar") { panel = "marcar"; return; }
        const marcar = () => { captura = ruta; panel = "marcar"; }, fijar = { identifier: "fijar", text: "Fijar", invoke: () => { imagenes = [...imagenes.filter(x => x !== ruta), ruta]; } };
        const dibujar = { identifier: "marcar", text: "Dibujar", invoke: marcar };
        if (luego === "copiar") {
            Avisos.nota("Captura copiada", "Sin guardar: pegala donde quieras", "camera-photo-symbolic", false, marcar, [dibujar], ruta);
            return;
        }
        // Abre la carpeta con el archivo ya elegido, en el explorador que tenga la PC.
        const carpeta = { identifier: "carpeta", text: "Ver en la carpeta", invoke: () => Quickshell.execDetached([
            "dbus-send", "--type=method_call", "--dest=org.freedesktop.FileManager1", "/org/freedesktop/FileManager1",
            "org.freedesktop.FileManager1.ShowItems", "array:string:" + direccion(ruta), "string:"]) };
        Avisos.nota("Captura guardada", "También quedó copiada", "camera-photo-symbolic", false, marcar, [dibujar, fijar, carpeta], ruta);
    }

    function ajustar(parche: var): void { pedir("ajustar", { parche }); }
    function suspender(): void { alBloquear = ["systemctl", "suspend"]; if (bloqueado) { Quickshell.execDetached(alBloquear); alBloquear = null; } else bloqueado = true; }
    function correr(comando: var): void { panel = ""; Quickshell.execDetached(comando); }

    function pedir(hace: string, datos: var): void {
        proceso.write(JSON.stringify(Object.assign({ hace }, datos ?? {})) + "\n");
    }
    function alternarPanel(que: string): void {
        textoInicial = "";
        panel = panel === que ? "" : que;
    }
    // Los nombres de archivo llevan signos que en una dirección son otra cosa: "foto #1.jpg", "50%.png", "¿qué?.jpg".
    function direccion(ruta: string): string { return ruta ? "file://" + encodeURIComponent(ruta).replace(/%2F/g, "/") : ""; }
    function icono(nombre: string): string {
        if (!nombre) return Quickshell.iconPath("application-x-executable");
        return nombre.startsWith("/") ? direccion(nombre) : Quickshell.iconPath(nombre, "application-x-executable");
    }

    function porId(lista: var): var { return lista.reduce((f, x) => { f[x.id] = x; return f; }, {}); }
    // Qué se hace con cada cosa que cuenta el motor, por su "tipo". Uno que no está acá se ignora.
    readonly property var alLlegar: ({
        inicio: m => {
            ajustes = m.ajustes; curvas = m.curvas;
            pedir("fichas", { ids: m.ajustes.fijadas ?? [] });
            empezo();
        },
        estado: m => {
            ventanas = m.ventanas; escritorios = m.escritorios; cajon = m.cajon; foco = m.foco;
            cerrada = m.cerrada;
            if (foco !== null) actual = foco;
            else if (!seVe(ventanas.find(v => v.id === actual))) actual = null;
            lienzos = m.lienzos ?? false; camara = null;
            vista = m.vista; completa = m.completa; juego = m.juego; miran = m.miran;
        },
        camara: m => { camara = m.camara; },
        resultados: m => { resultados = m.lista; },
        calculo: m => calculado(m.texto, m.cuenta),
        fichas: m => { fichas = porId(m.lista); },
        copiado: m => { copias = m.copias; },
        sistema: m => {
            sistema = m;
            if (m.programas) detalle = m;
            historia = [...historia.slice(1 - mediciones), { cpu: m.cpu, placa: m.placa ?? 0, memoria: m.memoria, red: m.baja }];
        },
        terminado: m => { terminado = m.nombre; },
        rayas: m => { Sonido.rayas = Sonido.escuchar ? m.v : Sonido.nada; },
        miniaturas: m => { miniaturas = porId(m.lista); },
        captura: m => { if (m.ruta) capturada(m.ruta, alCapturar || "guardar"); alCapturar = ""; },
        nota: m => Avisos.nota(m.titulo, m.texto, m.icono, false),
        ordenado: m => ordenado(m.movidas),
        memoria: m => faltaMemoria(m.quedan, m.programa),
        noContesta: m => noContesta(m.proceso, m.titulo, m.icono),
        saltoHora: () => saltoHora(),
        sinLuz: () => { Noche.sirve = false; },
        complementos: m => Complementos.leer(m), complemento: m => Complementos.leer(m), permiso: m => Complementos.leer(m),
        pantallas: m => Pantallas.leer(m),
        teclados: m => Entrada.leer(m),
        mudanza: m => Mudanza.leer(m),
        mostrar: m => mostrar(String(m.que))
    })
    function leer(m: var): void { const hacer = alLlegar[m.tipo]; if (hacer) hacer(m); } // alLlegar[m.tipo]?.(m) no llama a nada en QML, y no avisa
    function seVe(v: var): bool { return !!v && !v.escondida && escritorios.some(e => e.id === v.escritorio && e.activo); }
    function ordenado(movidas: int): void {
        if (!movidas) { Avisos.nota("Ya estaba ordenado", "", "view-grid-symbolic", false); return; }
        Avisos.nota("Todo en su grupo", movidas === 1 ? "Moví una ventana" : "Moví " + movidas + " ventanas", "view-grid-symbolic", true, null, [{ identifier: "deshacer", text: "Dejar como estaba", invoke: () => pedir("deshacer") }]);
    }
    function faltaMemoria(quedan: real, programa: var): void {
        const gb = n => n.toFixed(1).replace(".", ",") + " GB";
        const cerrar = programa ? [{ identifier: "cerrar", text: "Cerrar " + programa.titulo, invoke: () => pedir("terminar", { nombre: programa.nombre, procesos: programa.procesos }) }] : [];
        const consejo = programa ? "Lo que más ocupa es " + programa.titulo + ", con " + gb(programa.mb / Catalogo.kb) + ". Guardá lo que tengas abierto ahí antes de cerrarlo." : "Cerrá algo que no uses.";
        Avisos.nota("Queda poca memoria: " + gb(quedan), consejo, programa?.icono || "dialog-warning-symbolic", true, null, cerrar);
    }
    function noContesta(proceso: int, titulo: string, icono: string): void { // nunca se fuerza solo
        Avisos.nota("No responde: " + titulo, "Le pediste que se cierre y no contesta. Forzar cierra el programa con todas sus ventanas, y perdés lo que no guardaste.", icono || "dialog-warning-symbolic", true, null,
            [{ identifier: "forzar", text: "Forzar", invoke: () => pedir("forzar", { proceso }) }, { identifier: "esperar", text: "Esperar", invoke: () => {} }]);
    }
    function musica(que: string): void {
        const m = Sonido.musica;
        if (que === "pausa") m?.togglePlaying();
        else if (que === "siguiente") m?.next();
        else if (que === "anterior") m?.previous();
    }
    function grabar(): void {
        if (Grabadora.grabando) Grabadora.alternar();
        else if (!bloqueado) { textoInicial = "video"; panel = "captura"; }
    }
    function mostrar(dicho: string): void { // "horyzon mostrar <panel> [texto]"
        const [que, ...texto] = dicho.split(" ");
        if (que === "musica" && texto.length) return musica(texto[0]);
        if (que === "bloqueo") { bloqueado = true; return; }
        if (que === "grabar") return grabar();
        if (bloqueado) return;
        textoInicial = texto.join(" ");
        panel = panel === que && !textoInicial ? "" : que;
    }

    Process {
        id: proceso
        running: true
        stdinEnabled: true
        command: [Quickshell.env("HORYZON_MOTOR") ?? "horyzon", "motor", Quickshell.env("HORYZON_AJUSTES") ?? Quickshell.shellPath("../datos/ajustes.json")]
        stdout: SplitParser {
            onRead: linea => { raiz.sinRespuesta = 0; raiz.leer(JSON.parse(linea)); }
        }
        stderr: SplitParser { onRead: linea => console.warn(linea) }
        onRunningChanged: raiz.sinRespuesta = 0
        onExited: (codigo, como) => { // sin esto, una caída del motor no dejaba rastro
            console.warn("horyzon: el motor se cerró " + (como === matado ? "por la señal " : "con código ") + codigo + "; lo levanto de nuevo");
            revivir.start();
        }
        readonly property int matado: 1 // QProcess.CrashExit
    }
    readonly property int msRevivir: 1500 // si se cae apenas arranca, que no sea sin parar
    Timer { id: revivir; interval: raiz.msRevivir; onTriggered: proceso.running = true }
    // Se vigilan entre los dos: si el motor se congela se lo cierra acá, y si se congela la interfaz la cierra él (motor.cpp).
    property int sinRespuesta: 0
    readonly property int preguntas: 6 // cuántas quedan sin respuesta antes de darlo por congelado; entre todas suman la paciencia
    readonly property int matar: 9 // SIGKILL: a uno congelado no le llega otra señal
    readonly property int paciencia: Number(Quickshell.env("HORYZON_PACIENCIA")) || 30 // segundos
    Timer {
        interval: raiz.paciencia * 1000 / raiz.preguntas; repeat: true; running: proceso.running
        onTriggered: { if (raiz.sinRespuesta++ >= raiz.preguntas) { console.warn("horyzon: el motor no contesta hace " + raiz.paciencia + " s: lo cierro"); proceso.signal(raiz.matar); } else raiz.pedir("vivo"); }
    }
    readonly property int msMedir: 3000 // más seguido gasta y no se nota
    // Con un juego en pantalla completa no se mide nada.
    Timer { interval: raiz.msMedir; repeat: true; triggeredOnStart: true; running: proceso.running && !raiz.completa && !raiz.bloqueado && raiz.panel !== "sistema"; onTriggered: raiz.pedir("medir", raiz.detallan > 0 ? { detalle: true } : {}) }
}
