// SPDX-License-Identifier: GPL-3.0-only
// La primera vez que algo ocupa toda la pantalla, cómo volver: con el mouse no se puede. Nunca en un juego.
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.componentes
import qs.servicios

LazyLoader {
    id: raiz
    readonly property int msAsentar: 700 // que termine de agrandarse
    readonly property int msQueda: 6000
    readonly property bool toca: Motor.completa && !Motor.juego && !Motor.vista && !Motor.bloqueado && Motor.ajustes.sabeSalir !== true
    property bool seVe: false
    onTocaChanged: if (!toca) seVe = false
    active: toca
    PanelWindow {
        anchors.top: true
        margins.top: 24
        implicitWidth: fila.implicitWidth + 44
        implicitHeight: 48
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        mask: Region {}
        WlrLayershell.namespace: "horyzon-salida"
        WlrLayershell.layer: WlrLayer.Overlay
        visible: raiz.seVe
        BackgroundEffect.blurRegion: Region { item: caja; radius: caja.radius }
        Timer { interval: raiz.msAsentar; running: true; onTriggered: raiz.seVe = true }
        // Se anota recién cuando se pudo leer: si se salió antes, la próxima vez vuelve a aparecer.
        Timer { interval: raiz.msQueda; running: raiz.seVe; onTriggered: Motor.ajustar({ sabeSalir: true }) }
        Vidrio {
            id: caja
            anchors.fill: parent
            radius: height / 2
            Row {
                id: fila
                anchors.centerIn: parent
                spacing: 12
                Letra { anchors.verticalCenter: parent.verticalCenter; text: "Para salir de pantalla completa" }
                Teclas { anchors.verticalCenter: parent.verticalCenter; teclas: ["Windows", "Mayús", "F"] }
            }
        }
    }
}
