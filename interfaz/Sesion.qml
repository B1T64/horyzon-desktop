// SPDX-License-Identifier: GPL-3.0-only
import QtQuick
import Quickshell
import qs.componentes

Panel {
    nombre: "sesion"
    ancho: 220
    lado: Qt.AlignRight
    Column {
        padding: 6
        Repeater {
            model: [
                { t: "Suspender", i: "weather-clear-night-symbolic", c: ["systemctl", "suspend"] },
                { t: "Cerrar sesión", i: "system-log-out-symbolic", c: ["niri", "msg", "action", "quit", "--skip-confirmation"] },
                { t: "Reiniciar", i: "system-reboot-symbolic", c: ["systemctl", "reboot"] },
                { t: "Apagar", i: "system-shutdown-symbolic", c: ["systemctl", "poweroff"] }
            ]
            Boton {
                id: opcion
                required property var modelData
                // Se toca dos veces: la primera pregunta, la segunda lo hace.
                property bool seguro: false
                width: 208
                height: 40
                radius: 10
                activo: seguro
                fondoActivo: Qt.alpha(Tema.alerta, 0.3)
                onTocado: { if (!seguro) { seguro = true; return; } Motor.panel = ""; Quickshell.execDetached(modelData.c); }
                Row {
                    spacing: 12
                    width: 180
                    Simbolo { nombre: opcion.modelData.i }
                    Text { text: opcion.seguro ? "¿" + opcion.modelData.t + "?" : opcion.modelData.t; color: Tema.texto; font { family: Tema.letra; pixelSize: 14 } }
                }
            }
        }
    }
}
