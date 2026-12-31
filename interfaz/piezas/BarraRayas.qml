// SPDX-License-Identifier: GPL-3.0-only
import QtQuick
import qs
import qs.componentes

Item {
    readonly property bool hay: Sonido.suena
    implicitWidth: rayas.width + 12
    implicitHeight: 28
    Rayas { id: rayas; anchors.centerIn: parent; alto: 20; espejo: true }
}
