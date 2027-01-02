// SPDX-License-Identifier: GPL-3.0-only
import QtQuick
import qs.componentes
import qs.servicios
import qs.servicios.equipo

Column {
    id: raiz
    width: 300
    spacing: 8
    Row {
        visible: Clima.dias.length > 0
        spacing: 10
        Simbolo { nombre: (Clima.ahora?.icono ?? "weather-clear") + "-symbolic"; implicitSize: 36; tinta: Tema.segundo }
        Column { Letra { text: (Clima.ahora?.t ?? 0) + "° · " + (Clima.ahora?.texto ?? ""); tamano: Tema.letraGrande; fuerte: true } Letra { text: Clima.lugar?.nombre ?? ""; tamano: Tema.letraChica; color: Tema.tenue } }
    }
    Row {
        visible: Clima.dias.length > 0
        Repeater {
            model: Clima.dias
            Column {
                required property var modelData
                width: raiz.width / Clima.dias.length
                spacing: 2
                Letra { anchors.horizontalCenter: parent.horizontalCenter; text: parent.modelData.dia; tamano: Tema.letraMini; color: Tema.tenue }
                Simbolo { anchors.horizontalCenter: parent.horizontalCenter; nombre: parent.modelData.icono + "-symbolic"; implicitSize: 20 }
                Letra { anchors.horizontalCenter: parent.horizontalCenter; text: parent.modelData.max + "° " + parent.modelData.min + "°"; tamano: Tema.letraMini }
            }
        }
    }
    Boton { visible: Clima.lugar === null; onTocado: Motor.panel = "ajustes"; Letra { text: "Elegir ciudad para ver el clima"; color: Tema.tenue } }
    Letra { visible: Clima.lugar !== null && !Clima.dias.length; text: Clima.error || "Buscando el clima…"; color: Tema.tenue }
}
