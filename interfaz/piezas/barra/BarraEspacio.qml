// SPDX-License-Identifier: GPL-3.0-only
import QtQuick
import qs.servicios

Item {
    property bool edita
    implicitWidth: Tema.altoPieza; implicitHeight: Tema.altoPieza
    Rectangle { visible: parent.edita; anchors.fill: parent; radius: 8; color: Qt.alpha(Tema.texto, 0.08); border { width: 1; color: Qt.alpha(Tema.texto, 0.25) } }
}
