// SPDX-License-Identifier: GPL-3.0-only
import QtQuick
import qs.componentes
import qs.servicios.equipo

Item {
    readonly property bool hay: Sonido.suena
    implicitWidth: rayas.width + 12
    implicitHeight: Tema.altoPieza
    Rayas { id: rayas; anchors.centerIn: parent; alto: 20; espejo: true }
}
