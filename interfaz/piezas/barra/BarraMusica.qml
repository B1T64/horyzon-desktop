// SPDX-License-Identifier: GPL-3.0-only
import QtQuick
import qs.componentes
import qs.servicios
import qs.servicios.equipo

Boton {
    id: raiz
    readonly property var musica: Sonido.musica?.isPlaying ? Sonido.musica : null
    readonly property bool hay: musica !== null
    activo: Motor.panel === "musica"
    onTocado: b => b === Qt.RightButton ? musica.next() : b === Qt.MiddleButton ? musica.togglePlaying() : Motor.alternarPanel("musica")
    Row {
        spacing: Tema.juntas
        Simbolo { nombre: "audio-x-generic-symbolic"; tinta: Tema.segundo }
        Letra { anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, 160); text: raiz.musica?.trackTitle ?? "" }
    }
}
