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
        Foco {}
        Vidrio {
            id: caja
            readonly property int margen: 6
            readonly property int borde: 8 // lo menos que queda entre el menú y el borde de la pantalla
            width: 270
            height: columna.height + 2 * margen
            x: Math.max(borde, Math.min(ventana.width - width - borde, Motor.menu?.x ?? 0))
            y: Math.max(borde, Math.min(ventana.height - height - borde, Motor.menu?.y ?? 0))
            focus: true
            Keys.onEscapePressed: Motor.menu = null
            NumberAnimation on opacity { from: 0; to: 1; duration: Tema.msRapido }
            Column {
                id: columna
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: caja.margen }
                Repeater {
                    model: Motor.menu?.lista ?? []
                    Boton {
                        id: opcion
                        required property var modelData
                        width: columna.width
                        height: Tema.altoFila
                        radius: Tema.radioFila
                        onTocado: { const f = modelData.f; Motor.menu = null; f(); }
                        Row {
                            width: columna.width - 24; height: 20
                            spacing: 12
                            Simbolo { nombre: opcion.modelData.i; anchors.verticalCenter: parent.verticalCenter }
                            Letra { width: parent.width - 30 /* el ícono y el aire */; text: opcion.modelData.t; anchors.verticalCenter: parent.verticalCenter }
                        }
                    }
                }
            }
        }
    }
}
