// SPDX-License-Identifier: GPL-3.0-only
// En la vista de ventanas, escribir busca. Así es en GNOME; en niri lo hace el complemento "niri-overview-launcher".
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.componentes
import qs.servicios

LazyLoader {
    active: ((Motor.vista && Motor.panel === "") || Motor.esperando) && !Motor.bloqueado
    PanelWindow {
        anchors.top: true
        implicitWidth: 1
        implicitHeight: 1
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "horyzon-vista"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        Foco {}
        Item {
            focus: true
            anchors.fill: parent
            // Con el teclado acá, las teclas propias de la vista hay que devolvérselas a niri.
            readonly property var flechas: ({ [Qt.Key_Left]: "izquierda", [Qt.Key_Right]: "derecha", [Qt.Key_Up]: "arriba", [Qt.Key_Down]: "abajo" })
            Keys.onPressed: e => {
                if (Motor.esperando && !e.text.trim()) return;
                if (flechas[e.key]) Motor.pedir("andar", { dato: flechas[e.key] });
                else if (e.key === Qt.Key_Escape || e.key === Qt.Key_Return || e.key === Qt.Key_Enter) Motor.pedir("vista");
                else if (e.text.trim() && !(e.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))) {
                    // Hasta que el buscador tenga el teclado, las letras siguen llegando acá.
                    if (Motor.esperando) { Motor.textoInicial += e.text; e.accepted = true; return; }
                    Motor.esperando = true;
                    Motor.pedir("vista");
                    Motor.textoInicial = e.text;
                    Motor.panel = "buscador";
                }
                else return;
                e.accepted = true;
            }
        }
    }
}
