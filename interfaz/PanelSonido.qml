// SPDX-License-Identifier: GPL-3.0-only
// Todo lo del sonido, en su ícono: volumen, por dónde sale, micrófono y cada programa. IDEA de Sound Device Chooser y Volume Mixer (GNOME) y del de Plasma.
import QtQuick
import Quickshell.Services.Pipewire
import qs.componentes

Panel {
    nombre: "sonido"
    ancho: 412
    lado: Qt.AlignRight
    Flickable {
        implicitHeight: todo.implicitHeight
        contentHeight: todo.implicitHeight
        clip: true
        Column {
            id: todo
            readonly property var nodos: Pipewire.nodes.values.filter(n => n.audio && n.name !== "tero-rayas")
            readonly property var salidas: nodos.filter(n => !n.isStream && n.isSink)
            readonly property var micros: nodos.filter(n => !n.isStream && !n.isSink)
            readonly property var programas: nodos.filter(n => n.isStream && n.isSink)
            readonly property var escuchan: nodos.filter(n => n.isStream && !n.isSink)
            function aparato(n: var): string { return n?.description || n?.nickname || n?.name || ""; }
            function programa(n: var): string { return n.properties["application.name"] || aparato(n); }
            padding: 16
            spacing: 6
            PwObjectTracker { objects: todo.nodos }

            component Titulo: Letra { color: Tema.tenue; tamano: 12; leftPadding: 10; topPadding: 8 }

            Letra { text: "Sonido"; tamano: 15; fuerte: true; leftPadding: 10 }
            Volumen { nodo: Sonido.parlante }
            Titulo { text: "Dónde se escucha" }
            Repeater {
                model: todo.salidas
                Fila { required property var modelData; icono: "audio-speakers-symbolic"; texto: todo.aparato(modelData); activo: modelData === Sonido.parlante; onTocado: Pipewire.preferredDefaultAudioSink = modelData }
            }
            Titulo { visible: todo.programas.length > 0; text: "Cada programa" }
            Repeater {
                model: todo.programas
                Column {
                    required property var modelData
                    Letra { leftPadding: 42; width: 380; text: todo.programa(parent.modelData); tamano: 12 }
                    Volumen { nodo: parent.modelData }
                }
            }
            Titulo { visible: todo.micros.length > 0; text: "Micrófono" }
            Volumen { visible: todo.micros.length > 0; nodo: Pipewire.defaultAudioSource; icono: "audio-input-microphone-symbolic" }
            Repeater {
                model: todo.micros.length > 1 ? todo.micros : []
                Fila { required property var modelData; icono: "audio-input-microphone-symbolic"; texto: todo.aparato(modelData); activo: modelData === Pipewire.defaultAudioSource; onTocado: Pipewire.preferredDefaultAudioSource = modelData }
            }
            Letra { visible: todo.escuchan.length > 0; leftPadding: 10; width: 380; color: Tema.alerta; tamano: 12; text: "Lo usa: " + todo.escuchan.map(todo.programa).join(", ") }
        }
    }
}
