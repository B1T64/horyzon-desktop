// SPDX-License-Identifier: GPL-3.0-only
// Puente con el motor de C++: manda pedidos y guarda lo último que contó.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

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
    property bool tapaDock: false
    property bool juego: false
    property bool completa: false
    property var copias: []
    property var fichas: ({})
    property var sistema: ({})
    property var detalle: ({}) // red y programas, solo con el monitor abierto
    property var historia: []  // las últimas 60 mediciones
    property string terminado: ""
    property var miniaturas: ({}) // ventana -> { ruta, ancho, alto }
    property string captura: ""
    property var imagenes: [] // capturas fijadas en pantalla
    readonly property string temporal: Quickshell.env("XDG_RUNTIME_DIR") + "/horyzon-copias-" + Quickshell.env("WAYLAND_DISPLAY")
    function soltarImagen(ruta: string): void { imagenes = imagenes.filter(x => x !== ruta); }
    property var resultados: []
    property bool miran: false // otro programa está viendo la pantalla
    property string panel: "" // buscador, copiado, avisos, control, notas, ajustes, sesion, musica, sistema, marcar o nada
    property string textoInicial: ""
    property bool esperando: false // se empezó a escribir en la vista y el buscador todavía no abrió
    property bool cafe: false
    // Si la interfaz se cayó con la pantalla bloqueada, arranca bloqueada (ver "iniciar").
    property bool bloqueado: Quickshell.env("HORYZON_BLOQUEADO") === "1"
    property var alBloquear: null // comando para cuando ya está tapada: suspender
    readonly property string marca: Quickshell.env("XDG_RUNTIME_DIR") + "/horyzon-bloqueado-" + Quickshell.env("WAYLAND_DISPLAY")
    onBloqueadoChanged: { panel = ""; menu = null; Quickshell.execDetached(bloqueado ? ["touch", marca] : ["rm", "-f", marca]); }
    signal empezo

    property string alCapturar: "" // qué hacer con la captura que está por llegar: guardar o marcar
    function capturada(ruta: string, luego: string): void {
        captura = ruta;
        if (luego === "marcar") { panel = "marcar"; return; }
        const marcar = () => { captura = ruta; panel = "marcar"; }, fijar = { identifier: "fijar", text: "Fijar", invoke: () => { imagenes = [...imagenes.filter(x => x !== ruta), ruta]; } };
        Avisos.nota(luego === "copiar" ? "Captura copiada" : "Captura guardada", luego === "copiar" ? "Sin guardar: pegala donde quieras" : "También quedó copiada", "camera-photo-symbolic", false, marcar, [{ identifier: "marcar", text: "Dibujar", invoke: marcar }, ...(luego === "copiar" ? [] : [fijar, { identifier: "carpeta", text: "Ver en la carpeta", invoke: () => Quickshell.execDetached(["dbus-send", "--type=method_call", "--dest=org.freedesktop.FileManager1", "/org/freedesktop/FileManager1", "org.freedesktop.FileManager1.ShowItems", "array:string:file://" + encodeURI(ruta), "string:"]) }])], ruta);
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
    function icono(nombre: string): string {
        if (!nombre) return Quickshell.iconPath("application-x-executable");
        return nombre.startsWith("/") ? "file://" + nombre : Quickshell.iconPath(nombre, "application-x-executable");
    }

    function leer(m: var): void {
        switch (m.tipo) {
        case "inicio":
            ajustes = m.ajustes; curvas = m.curvas;
            pedir("fichas", { ids: m.ajustes.fijadas ?? [] });
            empezo();
            break;
        case "estado":
            ventanas = m.ventanas; escritorios = m.escritorios; cajon = m.cajon; foco = m.foco;
            cerrada = m.cerrada;
            if (foco !== null) actual = foco;
            else if (!ventanas.some(v => v.id === actual && !v.escondida && escritorios.some(e => e.id === v.escritorio && e.activo))) actual = null;
            vista = m.vista; tapaDock = m.tapaDock; completa = m.completa; juego = m.juego; miran = m.miran;
            break;
        case "resultados": resultados = m.lista; break;
        case "fichas": fichas = m.lista.reduce((f, x) => { f[x.id] = x; return f; }, {}); break;
        case "copiado": copias = m.copias; break;
        case "sistema":
            sistema = m;
            if (m.programas) detalle = m;
            historia = [...historia.slice(-59), { cpu: m.cpu, placa: m.placa ?? 0, memoria: m.memoria, red: m.baja }];
            break;
        case "terminado": terminado = m.nombre; break;
        case "rayas": Sonido.rayas = Sonido.escuchar ? m.v : Sonido.nada; break;
        case "miniaturas": miniaturas = m.lista.reduce((f, x) => { f[x.id] = x; return f; }, {}); break;
        case "captura": if (m.ruta) capturada(m.ruta, alCapturar || "guardar"); alCapturar = ""; break;
        case "nota": Avisos.nota(m.titulo, m.texto, m.icono, false); break;
        case "ordenado":
            if (m.movidas) Avisos.nota("Todo en su grupo", m.movidas === 1 ? "Moví una ventana" : "Moví " + m.movidas + " ventanas", "view-grid-symbolic", true, null, [{ identifier: "deshacer", text: "Dejar como estaba", invoke: () => pedir("deshacer") }]);
            else Avisos.nota("Ya estaba ordenado", "", "view-grid-symbolic", false);
            break;
        case "sinLuz": Noche.sirve = false; break;
        case "mostrar": {
            const [que, ...texto] = String(m.que).split(" ");
            if (que === "musica" && texto.length) { const m = Sonido.musica; if (texto[0] === "pausa") m?.togglePlaying(); else if (texto[0] === "siguiente") m?.next(); else if (texto[0] === "anterior") m?.previous(); break; }
            if (que === "bloqueo") { bloqueado = true; break; }
            if (que === "grabar") { if (Grabadora.grabando) Grabadora.alternar(); else if (!bloqueado) { textoInicial = "video"; panel = "captura"; } break; }
            if (bloqueado) break;
            textoInicial = texto.join(" ");
            panel = panel === que && !textoInicial ? "" : que;
            break;
        }
        }
    }

    Process {
        id: proceso
        running: true
        stdinEnabled: true
        command: [Quickshell.env("HORYZON_MOTOR") ?? "horyzon", "motor", Quickshell.env("HORYZON_AJUSTES") ?? Quickshell.shellPath("../datos/ajustes.json")]
        stdout: SplitParser {
            onRead: linea => raiz.leer(JSON.parse(linea))
        }
        stderr: SplitParser { onRead: linea => console.warn(linea) }
        onExited: revivir.start()
    }
    Timer { id: revivir; interval: 1500; onTriggered: proceso.running = true }
    // Con un juego en pantalla completa no se mide nada.
    Timer { interval: 3000; repeat: true; triggeredOnStart: true; running: proceso.running && !raiz.completa && !raiz.bloqueado && raiz.panel !== "sistema"; onTriggered: raiz.pedir("medir", raiz.detallan > 0 ? { detalle: true } : {}) }
}
