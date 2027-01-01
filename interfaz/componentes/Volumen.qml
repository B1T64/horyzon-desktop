// SPDX-License-Identifier: GPL-3.0-only
// El volumen de una salida, un micrófono o un programa: el ícono lo calla, la barra lo sube y la rueda también.
import QtQuick
import qs.servicios

Row {
    id: vol
    property var nodo
    property string icono: "audio-volume-high-symbolic"
    property int largo: 380
    property string masDe // el panel que tiene el resto, si hay
    readonly property var audio: nodo?.audio ?? null
    function poner(v: real): void { if (audio) audio.volume = Math.max(0, Math.min(1, v)); }
    spacing: 10
    Boton { width: 32; height: 32; onTocado: if (vol.audio) vol.audio.muted = !vol.audio.muted; onRueda: p => vol.poner(vol.audio.volume + p * 0.05); Simbolo { nombre: vol.audio?.muted ? (vol.icono.startsWith("audio-input") ? "microphone-sensitivity-muted-symbolic" : "audio-volume-muted-symbolic") : vol.icono } }
    Deslizador { width: vol.largo - (vol.masDe ? 126 : 84); anchors.verticalCenter: parent.verticalCenter; valor: vol.audio?.volume ?? 0; opacity: vol.audio?.muted ? 0.4 : 1; onCambiado: v => vol.poner(v) }
    Letra { width: 30; horizontalAlignment: Text.AlignRight; anchors.verticalCenter: parent.verticalCenter; text: Math.round((vol.audio?.volume ?? 0) * 100) }
    Boton { visible: vol.masDe !== ""; width: 32; height: 32; onTocado: Motor.panel = vol.masDe; Simbolo { nombre: "go-next-symbolic"; implicitSize: 14 } }
}
