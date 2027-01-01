// SPDX-License-Identifier: GPL-3.0-only
// Menú donde está el mouse. Se abre con Motor.menu = { pantalla, x, y, lista: [{ t: texto, i: ícono, f: función }] }.
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.componentes
import qs.servicios

LazyLoader {
    active: Motor.menu !== null && !Motor.bloqueado
    PanelWindow {
        id: ventana
        screen: Motor.menu?.pantalla ?? null
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.namespace: "horyzon-menu"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        BackgroundEffect.blurRegion: Region { item: caja; radius: Tema.radio }
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: Motor.menu = null }
        Vidrio {
            id: caja
            width: 270
            height: columna.height + 12
            x: Math.max(8, Math.min(ventana.width - width - 8, Motor.menu?.x ?? 0))
            y: Math.max(8, Math.min(ventana.height - height - 8, Motor.menu?.y ?? 0))
            focus: true
            Keys.onEscapePressed: Motor.menu = null
            NumberAnimation on opacity { from: 0; to: 1; duration: 90 }
            Column {
                id: columna
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 6 }
                Repeater {
                    model: Motor.menu?.lista ?? []
                    Boton {
                        id: opcion
                        required property var modelData
                        width: columna.width
                        height: 34
                        radius: 10
                        onTocado: { const f = modelData.f; Motor.menu = null; f(); }
                        Row {
                            width: columna.width - 24; height: 20
                            spacing: 12
                            Simbolo { nombre: opcion.modelData.i; anchors.verticalCenter: parent.verticalCenter }
                            Letra { width: parent.width - 30; text: opcion.modelData.t; anchors.verticalCenter: parent.verticalCenter }
                        }
                    }
                }
            }
        }
    }
}
