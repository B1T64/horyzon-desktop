// SPDX-License-Identifier: GPL-3.0-only
import QtQuick
import qs.componentes
import qs.servicios
import qs.servicios.equipo

Boton {
    readonly property bool hay: Bateria.hay
    activo: Motor.panel === "pieza:bateria"
    onTocado: Motor.alternarPanel("pieza:bateria")
    Row {
        spacing: Tema.juntas
        Simbolo { anchors.verticalCenter: parent.verticalCenter; nombre: Bateria.icono; tinta: Bateria.poca ? Tema.alerta : Bateria.enchufada ? Tema.segundo : Tema.texto }
        Letra { anchors.verticalCenter: parent.verticalCenter; text: Bateria.nivel + "%"; color: Bateria.poca ? Tema.alerta : Tema.texto }
    }
}
