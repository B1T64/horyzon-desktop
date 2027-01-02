// SPDX-License-Identifier: GPL-3.0-only
// Las partes del menú de sonido, cada una por separado: que = parlante, salidas, programas o micro.
import QtQuick
import Quickshell.Services.Pipewire
import qs.componentes
import qs.servicios
import qs.servicios.equipo

Column {
    id: todo
    property string que
    property bool edita
    property string donde
    readonly property var nodos: Pipewire.nodes.values.filter(n => n.audio && n.name !== "horyzon-rayas")
    readonly property var salidas: nodos.filter(n => !n.isStream && n.isSink)
    readonly property var micros: nodos.filter(n => !n.isStream && !n.isSink)
    readonly property var programas: nodos.filter(n => n.isStream && n.isSink)
    readonly property var escuchan: nodos.filter(n => n.isStream && !n.isSink)
    readonly property bool hay: donde !== "menu" || (que === "programas" ? programas.length > 0 : que === "micro" ? micros.length > 0 : true)
    // Con nombres que se entienden: "Monitor PHL 221V8" y no "Renoir/Cezanne HDMI/DP Audio Controller Estéreo digital (HDMI)".
    function aparato(n: var): string {
        const p = n?.properties ?? {}, camino = p["api.alsa.path"] ?? "", completo = n?.description || n?.nickname || n?.name || "";
        if (/^hdmi:/.test(camino)) return ("Monitor " + (n.nickname || "").replace(/^HDMI.*/, "")).trim();
        if (/^front:/.test(camino) && /\.pci-/.test(n.name)) return n.isSink ? "Parlantes o auriculares" : "Micrófono con cable";
        return completo.replace(/ (Mono|Estéreo analógico|Analog Stereo)$/, "");
    }
    function programa(n: var): string { return n.properties["application.name"] || aparato(n); }
    spacing: Tema.juntas
    PwObjectTracker { objects: todo.nodos }
    component Titulo: Letra { color: Tema.tenue; tamano: Tema.letraChica; leftPadding: 10; topPadding: todo.donde === "menu" ? 8 : 0 }

    Volumen { visible: todo.que === "parlante"; nodo: Sonido.parlante }

    Titulo { visible: todo.que === "salidas"; text: "Dónde se escucha" }
    Repeater {
        model: todo.que === "salidas" ? todo.salidas : []
        Fila { required property var modelData; icono: "audio-speakers-symbolic"; texto: todo.aparato(modelData); activo: modelData === Sonido.parlante; onTocado: Pipewire.preferredDefaultAudioSink = modelData }
    }

    Titulo { visible: todo.que === "programas"; text: "Cada programa" }
    Letra { visible: todo.que === "programas" && !todo.programas.length; leftPadding: 10; width: Tema.anchoUtil; text: "Ninguno suena ahora"; color: Tema.tenue }
    Repeater {
        model: todo.que === "programas" ? todo.programas : []
        Column {
            required property var modelData
            Letra { leftPadding: 42; width: Tema.anchoUtil; text: todo.programa(parent.modelData); tamano: Tema.letraChica }
            Volumen { nodo: parent.modelData }
        }
    }

    Titulo { visible: todo.que === "micro"; text: "Micrófono" }
    Volumen { visible: todo.que === "micro"; nodo: Sonido.micro; icono: "audio-input-microphone-symbolic" }
    Repeater {
        model: todo.que === "micro" && todo.micros.length > 1 ? todo.micros : []
        Fila { required property var modelData; icono: "audio-input-microphone-symbolic"; texto: todo.aparato(modelData); activo: modelData === Sonido.micro; detalle: Sonido.microPedido === modelData && !activo ? "Nada enchufado" : ""; onTocado: Pipewire.preferredDefaultAudioSource = modelData }
    }
    Letra { visible: todo.que === "micro" && todo.escuchan.length > 0; leftPadding: 10; width: Tema.anchoUtil; color: Tema.alerta; tamano: Tema.letraChica; text: "Lo usa: " + todo.escuchan.map(todo.programa).join(", ") }
}
