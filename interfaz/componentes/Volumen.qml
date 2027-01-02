// SPDX-License-Identifier: GPL-3.0-only
// El volumen de una salida, un micrófono o un programa: el ícono lo calla, la barra lo sube y la rueda también.
import QtQuick
import qs.servicios

Row {
    id: vol
    property var nodo
    property string icono: "audio-volume-high-symbolic"
    property int largo: Tema.anchoUtil
    readonly property int numero: 30
    readonly property int suelto: 2 // siempre sobraron dos píxeles al final; sacarlos corre la barra
    property string masDe // el panel que tiene el resto, si hay
    readonly property var audio: nodo?.audio ?? null
    function poner(v: real): void { if (audio) audio.volume = Math.max(0, Math.min(1, v)); }
    spacing: 10
    Boton { width: Tema.altoBoton; height: Tema.altoBoton; onTocado: if (vol.audio) vol.audio.muted = !vol.audio.muted; onRueda: p => vol.poner(vol.audio.volume + p * Muesca.paso); Simbolo { nombre: vol.audio?.muted ? (vol.icono.startsWith("audio-input") ? "microphone-sensitivity-muted-symbolic" : "audio-volume-muted-symbolic") : vol.icono } }
    Deslizador { width: vol.largo - vol.numero - vol.spacing - (vol.masDe ? 2 : 1) * (Tema.altoBoton + vol.spacing) - vol.suelto; anchors.verticalCenter: parent.verticalCenter; valor: vol.audio?.volume ?? 0; opacity: vol.audio?.muted ? 0.4 : 1; onCambiado: v => vol.poner(v) }
    Letra { width: vol.numero; horizontalAlignment: Text.AlignRight; anchors.verticalCenter: parent.verticalCenter; text: Math.round((vol.audio?.volume ?? 0) * 100) }
    Boton { visible: vol.masDe !== ""; width: Tema.altoBoton; height: Tema.altoBoton; onTocado: Motor.panel = vol.masDe; Simbolo { nombre: "go-next-symbolic"; implicitSize: 14 } }
}
