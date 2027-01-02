// SPDX-License-Identifier: GPL-3.0-only
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    readonly property var _t: Motor.ajustes.tema ?? ({})
    readonly property color fondo: _t.fondo ?? "#1b1830"
    readonly property color superficie: _t.superficie ?? "#2a2545"
    readonly property color texto: _t.texto ?? "#eeeaff"
    readonly property color tenue: _t.tenue ?? "#a49dc4"
    readonly property color acento: _t.acento ?? "#b48cff"
    readonly property color segundo: _t.segundo ?? "#5fd7c4"
    readonly property color alerta: _t.alerta ?? "#ff7b9c"
    readonly property string pedida: _t.letra ?? "Ubuntu Sans"
    // Es la misma letra con su nombre anterior, que es el que tiene en Arch.
    readonly property string letra: pedida === "Ubuntu Sans" && !Qt.fontFamilies().includes(pedida) ? "Ubuntu" : pedida
    readonly property int radio: _t.radio ?? 16
    readonly property string fondoPantalla: Fondos.imagen(Motor.ajustes.fondo ?? "")
    readonly property color vidrio: Qt.alpha(fondo, 0.78)
    readonly property color borde: Qt.alpha(texto, 0.09)
}
