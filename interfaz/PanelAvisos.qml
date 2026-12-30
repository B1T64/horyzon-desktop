// SPDX-License-Identifier: GPL-3.0-only
import QtQuick
import qs.componentes

Panel {
    nombre: "avisos"
    ancho: 760
    Row {
        padding: 16
        spacing: 20
        Column {
            id: izquierda
            width: 300
            spacing: 14
            Calendario { width: parent.width }
            Rectangle { width: parent.width; height: 1; color: Tema.borde }
            Column {
                width: parent.width
                spacing: 8
                visible: Clima.dias.length > 0
                Row {
                    spacing: 10
                    Simbolo { nombre: (Clima.ahora?.icono ?? "weather-clear") + "-symbolic"; implicitSize: 36; tinta: Tema.segundo }
                    Column { Letra { text: (Clima.ahora?.t ?? 0) + "° · " + (Clima.ahora?.texto ?? ""); tamano: 15; fuerte: true } Letra { text: Clima.lugar?.nombre ?? ""; tamano: 12; color: Tema.tenue } }
                }
                Row {
                    Repeater {
                        model: Clima.dias
                        Column {
                            required property var modelData
                            width: izquierda.width / 5
                            spacing: 2
                            Letra { anchors.horizontalCenter: parent.horizontalCenter; text: parent.modelData.dia; tamano: 11; color: Tema.tenue }
                            Simbolo { anchors.horizontalCenter: parent.horizontalCenter; nombre: parent.modelData.icono + "-symbolic"; implicitSize: 20 }
                            Letra { anchors.horizontalCenter: parent.horizontalCenter; text: parent.modelData.max + "° " + parent.modelData.min + "°"; tamano: 11 }
                        }
                    }
                }
            }
            Boton { visible: Clima.lugar === null; onTocado: Motor.panel = "ajustes"; Letra { text: "Elegir ciudad para ver el clima"; color: Tema.tenue } }
            Row {
                spacing: 4
                Simbolo { nombre: "alarm-symbolic"; tinta: Tema.tenue; anchors.verticalCenter: parent.verticalCenter }
                Repeater {
                    model: Cuenta.falta > 0 ? [] : [5, 15, 25, 60]
                    Boton { required property int modelData; onTocado: Cuenta.empezar(modelData); Letra { text: parent.parent.modelData + " min" } }
                }
                Letra { visible: Cuenta.falta > 0; leftPadding: 6; anchors.verticalCenter: parent.verticalCenter; text: "Faltan " + Cuenta.texto; fuerte: true }
                Boton { visible: Cuenta.falta > 0; onTocado: Cuenta.parar(); Letra { text: "Parar"; color: Tema.tenue } }
            }
        }
        Rectangle { width: 1; height: izquierda.height; color: Tema.borde }
        Item {
            width: 386
            height: Math.max(izquierda.height, Math.min(lista.contentHeight + 40, 620))
            Letra { x: 8; y: 5; text: "Avisos"; tamano: 15; fuerte: true }
            Row {
                anchors.right: parent.right
                spacing: 4
                Boton { activo: Avisos.noMolestar; onTocado: Avisos.noMolestar = !Avisos.noMolestar; Letra { text: "No molestar" } }
                Boton { onTocado: Avisos.vaciar(); Letra { text: "Vaciar"; color: Tema.tenue } }
            }
            Letra { visible: !lista.count; anchors.centerIn: parent; text: "No hay avisos"; color: Tema.tenue }
            ListView {
                id: lista
                anchors { fill: parent; topMargin: 38 }
                model: Avisos.lista
                clip: true
                spacing: 6
                delegate: Aviso { required property var modelData; aviso: modelData; width: lista.width; onCerrado: modelData.dismiss() }
            }
        }
    }
}
