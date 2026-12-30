// SPDX-License-Identifier: GPL-3.0-only
// Cartelito al cambiar el volumen o silenciar el micrófono. Lo traen GNOME, KDE, Dux, Caelestia y end-4.
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import Quickshell.Wayland
import qs.componentes

Scope {
    id: raiz
    property string cual: ""
    property bool listo: false
    readonly property var parlante: Pipewire.defaultAudioSink?.audio ?? null
    readonly property var micro: Pipewire.defaultAudioSource?.audio ?? null
    readonly property real volumen: parlante?.volume ?? 0
    readonly property bool mudo: parlante?.muted ?? false
    readonly property bool microMudo: micro?.muted ?? false
    function avisar(que: string): void { if (!listo || Motor.panel === "control") return; cual = que; apagar.restart(); }
    onParlanteChanged: { listo = false; asentar.restart(); }
    onVolumenChanged: avisar("volumen")
    onMudoChanged: avisar("volumen")
    onMicroMudoChanged: avisar("micro")
    PwObjectTracker { objects: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource] }
    Timer { id: asentar; interval: 1500; running: true; onTriggered: raiz.listo = true } // al empezar no es un cambio
    Timer { id: apagar; interval: 1400; onTriggered: raiz.cual = "" }
    LazyLoader {
        active: raiz.cual !== ""
        PanelWindow {
            anchors.bottom: true
            margins.bottom: 110
            implicitWidth: 280
            implicitHeight: 48
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            mask: Region {}
            WlrLayershell.namespace: "tero-indicador"
            WlrLayershell.layer: WlrLayer.Overlay
            BackgroundEffect.blurRegion: Region { item: caja; radius: caja.radius }
            Vidrio {
                id: caja
                anchors.fill: parent
                radius: height / 2
                Simbolo { id: dibujo; x: 18; anchors.verticalCenter: parent.verticalCenter; implicitSize: 20; nombre: raiz.cual === "micro" ? (raiz.microMudo ? "microphone-sensitivity-muted-symbolic" : "microphone-sensitivity-high-symbolic") : raiz.mudo ? "audio-volume-muted-symbolic" : "audio-volume-high-symbolic" }
                Letra { visible: raiz.cual === "micro" || raiz.mudo; anchors { left: dibujo.right; leftMargin: 14; verticalCenter: parent.verticalCenter } text: raiz.cual === "micro" ? (raiz.microMudo ? "Micrófono apagado" : "Micrófono prendido") : "Sin sonido" }
                Rectangle {
                    visible: raiz.cual === "volumen" && !raiz.mudo
                    anchors { left: dibujo.right; leftMargin: 14; right: numero.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    height: 6; radius: 3; color: Qt.alpha(Tema.texto, 0.14)
                    Rectangle { height: 6; radius: 3; color: Tema.acento; width: parent.width * Math.min(1, raiz.volumen); Behavior on width { NumberAnimation { duration: 80 } } }
                }
                Letra { id: numero; visible: raiz.cual === "volumen" && !raiz.mudo; width: 26; horizontalAlignment: Text.AlignRight; anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter } text: Math.round(raiz.volumen * 100) }
            }
        }
    }
}
