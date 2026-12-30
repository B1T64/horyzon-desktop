// SPDX-License-Identifier: GPL-3.0-only
// Puente con el motor de C++: manda pedidos y guarda lo último que contó.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris

Singleton {
    id: raiz
    property var ajustes: ({})
    property var curvas: ({})
    property var ventanas: []
    property var escritorios: []
    property var cajon: []
    property var foco: null
    property bool vista: false
    property bool tapaDock: false
    property bool juego: false
    property bool completa: false
    property var copias: []
    property var fichas: ({})
    property var sistema: ({})
    property var resultados: []
    property bool miran: false // otro programa está viendo la pantalla
    property string panel: "" // buscador, copiado, avisos, control, notas, ajustes, sesion o nada
    property string textoInicial: ""
    property bool cafe: false
    // Si la interfaz se cayó con la pantalla bloqueada, arranca bloqueada (ver "iniciar").
    property bool bloqueado: Quickshell.env("TERO_BLOQUEADO") === "1"
    property var alBloquear: null // comando para cuando ya está tapada: suspender
    readonly property string marca: Quickshell.env("XDG_RUNTIME_DIR") + "/tero-bloqueado-" + Quickshell.env("WAYLAND_DISPLAY")
    onBloqueadoChanged: { panel = ""; Quickshell.execDetached(bloqueado ? ["touch", marca] : ["rm", "-f", marca]); }
    signal empezo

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
            vista = m.vista; tapaDock = m.tapaDock; completa = m.completa; juego = m.juego; miran = m.miran;
            break;
        case "resultados": resultados = m.lista; break;
        case "fichas": fichas = m.lista.reduce((f, x) => { f[x.id] = x; return f; }, {}); break;
        case "copiado": copias = m.copias; break;
        case "sistema": sistema = m; break;
        case "nota": Avisos.nota(m.titulo, m.texto, m.icono, false); break;
        case "sinLuz": Noche.sirve = false; break;
        case "mostrar": {
            const [que, ...texto] = m.que.split(" ");
            if (que === "musica") { const m = Mpris.players.values.find(x => x.isPlaying) ?? Mpris.players.values[0]; if (texto[0] === "pausa") m?.togglePlaying(); else if (texto[0] === "siguiente") m?.next(); else m?.previous(); break; }
            if (que === "bloqueo") { bloqueado = true; break; }
            if (que === "grabar") { Grabadora.alternar(); break; }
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
        command: [Quickshell.env("TERO_MOTOR") ?? "tero", "motor", Quickshell.env("TERO_AJUSTES") ?? Quickshell.shellPath("../datos/ajustes.json")]
        stdout: SplitParser {
            onRead: linea => raiz.leer(JSON.parse(linea))
        }
        stderr: SplitParser { onRead: linea => console.warn(linea) }
        onExited: revivir.start()
    }
    Timer { id: revivir; interval: 1500; onTriggered: proceso.running = true }
    // Con un juego en pantalla completa no se mide nada.
    Timer { interval: 3000; repeat: true; triggeredOnStart: true; running: proceso.running && !raiz.completa && !raiz.bloqueado; onTriggered: raiz.pedir("medir") }
}
