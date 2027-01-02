// SPDX-License-Identifier: GPL-3.0-only
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.componentes
import qs.servicios

LazyLoader {
    active: Avisos.emergentes.length > 0
    PanelWindow {
        anchors { top: true; right: true }
        margins { top: 8; right: Diseno.margen }
        implicitWidth: 380
        implicitHeight: columna.implicitHeight
        color: "transparent"
        exclusionMode: ExclusionMode.Normal
        exclusiveZone: 0
        WlrLayershell.namespace: "horyzon-emergentes"
        WlrLayershell.layer: WlrLayer.Overlay
        BackgroundEffect.blurRegion: Region { item: columna; radius: Tema.radio }
        Column {
            id: columna
            width: parent.width
            spacing: 8
            Repeater {
                model: ScriptModel { values: Avisos.emergentes }
                Aviso {
                    id: globo
                    required property var modelData
                    aviso: modelData
                    width: columna.width
                    onCerrado: modelData.dismiss()
                    Mover on x { from: 120; to: 0; tipo: "abrir" }
                    Timer { interval: globo.modelData.expireTimeout > 0 ? globo.modelData.expireTimeout : Avisos.msComun; running: !globo.encima && globo.modelData.urgency !== 2; onTriggered: Avisos.sacar(globo.modelData) }
                }
            }
        }
    }
}
