// SPDX-License-Identifier: GPL-3.0-only
// Tapa los ajustes mientras hay un cambio de pantalla a prueba. Si no se ve nada no hay que hacer nada: vuelve solo, o antes con Escape.
import QtQuick
import qs.componentes
import qs.servicios
import qs.servicios.equipo

Rectangle {
    visible: Pantallas.quedan > 0
    color: Tema.fondo
    radius: Tema.radio
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onWheel: e => e.accepted = true }
    Column {
        anchors.centerIn: parent
        spacing: Tema.entrePartes
        Letra { anchors.horizontalCenter: parent.horizontalCenter; text: "¿Se ve bien?"; tamano: Tema.letraPanel; fuerte: true }
        Letra { anchors.horizontalCenter: parent.horizontalCenter; text: Pantallas.quedan === 1 ? "Vuelve como estaba en 1 segundo" : "Vuelve como estaba en " + Pantallas.quedan + " segundos"; tamano: Tema.letraMedia; color: Tema.tenue }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Tema.juntas
            Boton { implicitHeight: Tema.altoGrande; relleno: true; onTocado: Pantallas.volver(); Letra { text: "Volver (Esc)"; tamano: Tema.letraMedia } }
            Boton { implicitHeight: Tema.altoGrande; activo: true; onTocado: Pantallas.dejar(); Letra { text: "Dejarla así"; tamano: Tema.letraMedia } }
        }
    }
}
