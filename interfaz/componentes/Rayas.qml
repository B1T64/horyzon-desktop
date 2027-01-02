// SPDX-License-Identifier: GPL-3.0-only
import QtQuick
import qs.servicios
import qs.servicios.equipo

Row {
    id: raiz
    property int alto: 16
    property int ancho: 2
    property bool espejo: false // graves al medio, agudos a los costados
    readonly property int bandas: Sonido.nada.length
    spacing: ancho
    height: alto
    Repeater {
        model: raiz.espejo ? 2 * raiz.bandas : raiz.bandas
        Rectangle {
            required property int index
            readonly property int banda: !raiz.espejo ? index : index < raiz.bandas ? raiz.bandas - 1 - index : index - raiz.bandas
            anchors.verticalCenter: parent.verticalCenter
            width: raiz.ancho
            radius: width / 2
            height: Math.max(width, Math.round(raiz.alto * Sonido.rayas[banda] / Sonido.rayaLlena))
            color: Qt.tint(Tema.segundo, Qt.alpha(Tema.acento, banda / (raiz.bandas - 1)))
        }
    }
}
