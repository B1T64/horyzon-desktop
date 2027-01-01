// SPDX-License-Identifier: GPL-3.0-only
// Ícono de un solo color del tema del sistema, pintado con el color que haga falta.
import QtQuick
import Qt5Compat.GraphicalEffects
import Quickshell
import Quickshell.Widgets
import qs.servicios

IconImage {
    id: raiz
    property string nombre
    property color tinta: Tema.texto
    source: Quickshell.iconPath(nombre, "image-missing-symbolic")
    implicitSize: 17
    layer.enabled: true
    layer.effect: ColorOverlay { color: raiz.tinta }
}
