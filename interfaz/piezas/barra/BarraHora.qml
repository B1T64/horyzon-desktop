// SPDX-License-Identifier: GPL-3.0-only
import QtQuick
import Quickshell
import qs.componentes
import qs.servicios
import qs.servicios.equipo

Boton {
    component Dato: Letra { anchors.verticalCenter: parent?.verticalCenter }
    SystemClock { id: reloj; precision: SystemClock.Minutes }
    activo: Motor.panel === "avisos"
    onTocado: Motor.alternarPanel("avisos")
    Row {
        spacing: 8
        Dato { text: reloj.date.toLocaleString(Qt.locale("es_AR"), "ddd d MMM  HH:mm") }
        Simbolo { visible: Clima.ahora !== null; nombre: (Clima.ahora?.icono ?? "weather-clear") + "-symbolic"; tinta: Tema.tenue }
        Dato { visible: Clima.ahora !== null; text: (Clima.ahora?.t ?? 0) + "°"; color: Tema.tenue }
        Rectangle { visible: Avisos.lista.length > 0; width: 7; height: width; radius: width / 2; color: Tema.segundo; anchors.verticalCenter: parent.verticalCenter }
    }
}
