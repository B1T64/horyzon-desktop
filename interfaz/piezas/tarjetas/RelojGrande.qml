// SPDX-License-Identifier: GPL-3.0-only
// Reloj sobre el fondo, con lo que suena dibujado abajo. IDEA de los widgets de KDE y de Caelestia y end-4.
import QtQuick
import Quickshell
import qs.componentes
import qs.servicios
import qs.servicios.equipo

Item {
    implicitWidth: 420
    implicitHeight: 230
    SystemClock { id: reloj; precision: SystemClock.Minutes }
    component Sobre: Letra { anchors.right: parent.right; style: Text.Raised; styleColor: Qt.alpha("black", 0.45) }
    Column {
        anchors { right: parent.right; bottom: parent.bottom }
        width: parent.width
        Sobre { text: reloj.date.toLocaleString(Qt.locale("es_AR"), "HH:mm"); tamano: 104; fuerte: true; lineHeight: 0.85 }
        Sobre { text: { const t = reloj.date.toLocaleString(Qt.locale("es_AR"), "dddd d 'de' MMMM"); return t[0].toUpperCase() + t.slice(1) + (Clima.ahora ? " · " + Clima.ahora.t + "°" : ""); } tamano: Tema.letraPanel }
        Item {
            width: parent.width; height: 56
            Rayas { visible: Sonido.suena; anchors { right: parent.right; bottom: parent.bottom } alto: 46; ancho: 10; espejo: true }
        }
    }
}
