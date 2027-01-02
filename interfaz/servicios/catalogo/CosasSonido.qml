// SPDX-License-Identifier: GPL-3.0-only
// Sonido y música. Qué quiere decir cada letra está en Catalogo.qml.
import QtQuick
import qs.servicios.equipo

QtObject {
    readonly property var cosas: ({
        sonido: { c: "sonido", n: "Sonido", i: "audio-volume-high-symbolic", barra: "BarraSonido", panel: "sonido", partes: ["volumen", "salidas", "mezclador", "microfono"] },
        volumen: { c: "sonido", n: "Barra de volumen", i: "audio-volume-medium-symbolic", tarjeta: "Volumenes", p: { que: "parlante" } },
        salidas: { c: "sonido", n: "Dónde se escucha", i: "audio-speakers-symbolic", tarjeta: "Volumenes", p: { que: "salidas" } },
        mezclador: { c: "sonido", n: "Volumen de cada programa", i: "multimedia-volume-control-symbolic", tarjeta: "Volumenes", p: { que: "programas" } },
        microfono: { c: "sonido", n: "Micrófono", i: "audio-input-microphone-symbolic", tarjeta: "Volumenes", p: { que: "micro" } },
        musica: { c: "sonido", n: "Lo que suena", i: "audio-x-generic-symbolic", barra: "BarraMusica", panel: "musica", partes: ["reproductor", "espectro"] },
        reproductor: { c: "sonido", n: "Reproductor", i: "multimedia-player-symbolic", tarjeta: "Reproductor" },
        espectro: { c: "sonido", n: "Rayas del sonido", i: "media-eq-symbolic", tarjeta: "Espectro", sinVidrio: true, barra: "BarraRayas" },
        anterior: { c: "sonido", n: "Canción anterior", i: "media-skip-backward-symbolic", f: () => Sonido.musica?.previous() },
        pausa: { c: "sonido", n: "Pausa", i: "media-playback-pause-symbolic", icono: () => Sonido.musica?.isPlaying ? "media-playback-pause-symbolic" : "media-playback-start-symbolic", f: () => Sonido.musica?.togglePlaying() },
        siguiente: { c: "sonido", n: "Canción siguiente", i: "media-skip-forward-symbolic", f: () => Sonido.musica?.next() },
        callar: { c: "sonido", n: "Callar todo", i: "audio-volume-muted-symbolic", on: () => Sonido.parlante?.audio?.muted ?? false, f: () => { const a = Sonido.parlante?.audio; if (a) a.muted = !a.muted; } },
        callarMicro: { c: "sonido", n: "Callar el micrófono", i: "microphone-sensitivity-muted-symbolic", on: () => Sonido.micro?.audio?.muted ?? false, f: () => { const a = Sonido.micro?.audio; if (a) a.muted = !a.muted; } }
    })
}
