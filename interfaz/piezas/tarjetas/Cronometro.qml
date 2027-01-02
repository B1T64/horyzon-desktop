// SPDX-License-Identifier: GPL-3.0-only
import QtQuick
import qs.componentes
import qs.servicios

Row {
    spacing: 8
    Letra { anchors.verticalCenter: parent.verticalCenter; width: Math.max(implicitWidth, 80); text: Cronos.texto; tamano: 26; fuerte: true; color: Cronos.va ? Tema.acento : Tema.texto }
    Boton { implicitHeight: Tema.altoFila; anchors.verticalCenter: parent.verticalCenter; activo: Cronos.va; onTocado: Cronos.alternar(); Simbolo { nombre: Cronos.va ? "media-playback-pause-symbolic" : "media-playback-start-symbolic" } }
    Boton { implicitHeight: Tema.altoFila; anchors.verticalCenter: parent.verticalCenter; onTocado: Cronos.cero(); Simbolo { nombre: "edit-undo-symbolic"; tinta: Tema.tenue } }
}
