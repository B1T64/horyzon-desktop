// SPDX-License-Identifier: GPL-3.0-only
import QtQuick
import qs.componentes
import qs.servicios

Boton {
    activo: Motor.panel === "sistema"
    onTocado: Motor.alternarPanel("sistema")
    Row {
        id: fila
        readonly property var s: Motor.sistema
        readonly property real grados: Math.max(s.temp ?? 0, s.tempPlaca ?? 0)
        spacing: 10
        Letra { anchors.verticalCenter: parent.verticalCenter; text: Catalogo.pc(fila.s.cpu) }
        Letra { anchors.verticalCenter: parent.verticalCenter; text: (fila.s.memoriaGB ?? 0).toFixed(1).replace(".", ",") + " GB"; color: (fila.s.memoria ?? 0) > Catalogo.memoriaLlena ? Tema.alerta : Tema.texto }
        Letra { anchors.verticalCenter: parent.verticalCenter; text: Math.round(fila.grados) + "°"; color: fila.grados > Catalogo.caliente ? Tema.alerta : Tema.segundo }
    }
}
