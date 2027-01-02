// SPDX-License-Identifier: GPL-3.0-only
import QtQuick
import Quickshell.Services.Pipewire
import qs.componentes
import qs.servicios
import qs.servicios.equipo

Boton {
    id: raiz
    readonly property var audio: Sonido.parlante?.audio ?? null
    PwObjectTracker { objects: [Sonido.parlante] }
    activo: Motor.panel === "sonido"
    onTocado: b => { if (b === Qt.LeftButton) Motor.alternarPanel("sonido"); else if (audio) audio.muted = !audio.muted; }
    onRueda: p => { if (audio) audio.volume = Math.max(0, Math.min(1, audio.volume + p * Muesca.paso)); }
    Row {
        spacing: Tema.juntas
        readonly property real v: raiz.audio?.volume ?? 0
        readonly property bool mudo: raiz.audio?.muted ?? true
        Rayas { visible: Sonido.suena && !parent.mudo; anchors.verticalCenter: parent.verticalCenter }
        Simbolo { nombre: "audio-volume-" + (parent.mudo ? "muted" : parent.v < 0.34 ? "low" : parent.v < 0.67 ? "medium" : "high") + "-symbolic" }
        Letra { anchors.verticalCenter: parent.verticalCenter; visible: !parent.mudo; text: Math.round(parent.v * 100) }
    }
}
