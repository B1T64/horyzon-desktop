// SPDX-License-Identifier: GPL-3.0-only
import QtQuick
import qs.componentes
import qs.servicios

Boton {
    id: raiz
    readonly property int anchoMaximo: 420
    readonly property int anchoMinimo: 40 // con menos entran dos letras: mejor nada
    property real libre: anchoMaximo
    readonly property var actual: Motor.ventanaActual
    readonly property bool hay: actual !== null && libre > anchoMinimo
    activo: Motor.panel === "acomodar"
    onTocado: b => { if (b === Qt.MiddleButton) Motor.pedir("cerrar", { id: actual.id }); else Motor.alternarPanel("acomodar"); }
    onRueda: p => Motor.pedir("andar", { dato: p > 0 ? "izquierda" : "derecha" })
    Letra { width: Math.min(implicitWidth, raiz.anchoMaximo, Math.max(0, raiz.libre)); color: Tema.tenue; text: raiz.actual?.titulo ?? "" }
}
