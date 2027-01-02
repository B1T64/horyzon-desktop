// SPDX-License-Identifier: GPL-3.0-only
// Aparecen solo cuando pasa algo: grabando, cuenta regresiva, cronómetro, el micrófono en uso, alguien mirando la pantalla, pantalla que no se apaga, avisos callados.
import QtQuick
import Quickshell.Services.Pipewire
import qs.componentes
import qs.servicios
import qs.servicios.equipo

Row {
    id: raiz
    readonly property var escuchan: Pipewire.nodes.values.filter(n => n.audio && n.isStream && !n.isSink && n.name !== "horyzon-rayas")
    readonly property bool miran: Motor.miran && !Grabadora.grabando
    readonly property bool hay: Grabadora.grabando || Cuenta.falta > 0 || escuchan.length > 0 || miran || Motor.cafe || Avisos.noMolestar
    spacing: 2
    Boton { visible: Grabadora.grabando; activo: true; fondoActivo: Qt.alpha(Tema.alerta, 0.3); onTocado: Grabadora.alternar(); Row { spacing: Tema.juntas; Simbolo { nombre: "media-record-symbolic"; tinta: Tema.alerta } Letra { anchors.verticalCenter: parent.verticalCenter; text: Grabadora.texto } } }
    Boton { visible: Cuenta.falta > 0; activo: Motor.panel === "tiempo"; onTocado: Motor.alternarPanel("tiempo"); Row { spacing: Tema.juntas; Simbolo { nombre: "alarm-symbolic"; tinta: Tema.segundo } Letra { anchors.verticalCenter: parent.verticalCenter; text: Cuenta.texto } } }
    Boton { visible: raiz.escuchan.length > 0; onTocado: Motor.alternarPanel("sonido"); Simbolo { nombre: "audio-input-microphone-symbolic"; tinta: Tema.alerta } }
    Boton { visible: raiz.miran; Simbolo { nombre: "screen-shared-symbolic"; tinta: Tema.alerta } }
    Boton { visible: Motor.cafe; onTocado: Motor.cafe = false; Simbolo { nombre: "preferences-desktop-screensaver-symbolic"; tinta: Tema.acento } }
    Boton { visible: Avisos.noMolestar; onTocado: Avisos.noMolestar = false; Simbolo { nombre: "notifications-disabled-symbolic"; tinta: Tema.acento } }
}
