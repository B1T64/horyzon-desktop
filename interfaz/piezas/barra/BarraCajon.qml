// SPDX-License-Identifier: GPL-3.0-only
// Los programas que bajan desde arriba (Discord, Spotify, la terminal).
import QtQuick
import Quickshell
import qs.componentes
import qs.servicios

Row {
    readonly property bool hay: Motor.cajon.length > 0
    spacing: 2
    Repeater {
        model: ScriptModel { values: Motor.cajon; objectProp: "nombre" }
        Boton {
            required property var modelData
            activo: modelData.visible
            onTocado: Motor.pedir("cajon", { dato: modelData.nombre })
            Icono { nombre: parent.parent.modelData.icono; implicitSize: 20; opacity: parent.parent.modelData.abierta ? 1 : 0.55 }
            Rectangle { visible: parent.parent.modelData.urgente || Avisos.cuantos(parent.parent.modelData.nombre, parent.parent.modelData.titulo ?? "") > 0; x: 14; width: 7; height: width; radius: width / 2; color: Tema.alerta }
        }
    }
}
