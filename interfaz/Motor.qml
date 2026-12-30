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
    property bool vista: false
    property bool tapaDock: false
    property bool juego: false
    property bool completa: false
    property var copias: []
    property var fichas: ({})
    property var sistema: ({})
    property var resultados: []
    property string panel: "" // buscador, copiado, avisos, sesion o nada
    property string textoInicial: ""
    property bool cafe: false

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
            break;
        case "estado":
            ventanas = m.ventanas; escritorios = m.escritorios; cajon = m.cajon; foco = m.foco;
            vista = m.vista; tapaDock = m.tapaDock; completa = m.completa; juego = m.juego;
            break;
        case "resultados": resultados = m.lista; break;
        case "fichas": fichas = m.lista.reduce((f, x) => { f[x.id] = x; return f; }, {}); break;
        case "copiado": copias = m.copias; break;
        case "sistema": sistema = m; break;
        case "mostrar": {
            const [que, ...texto] = m.que.split(" ");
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
    Timer { interval: 3000; repeat: true; triggeredOnStart: true; running: proceso.running && !raiz.completa; onTriggered: raiz.pedir("medir") }
}
