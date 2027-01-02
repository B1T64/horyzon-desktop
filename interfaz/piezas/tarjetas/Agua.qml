// SPDX-License-Identifier: GPL-3.0-only
// Los vasos de agua de hoy. Se toca uno para anotarlo; mañana empieza de nuevo.
import QtQuick
import Quickshell
import qs.componentes
import qs.servicios

Column {
    id: raiz
    property string pid
    property var o: ({})
    property color tinta: Tema.acento
    readonly property int meta: o.vasos ?? 8
    readonly property int van: Math.min(maximo, Number(Piezas.deHoy(pid, "van", 0)) || 0)
    readonly property int maximo: 24 // vasos: lo que entra en la tarjeta
    readonly property int porRenglon: 6
    function poner(n: int): void { Piezas.guardar(pid, { dia: Piezas.hoy, van: Math.max(0, n) }); }
    width: porRenglon * 32 - 10
    spacing: 10
    Item {
        width: parent.width; height: Tema.altoPieza
        Letra { anchors.verticalCenter: parent.verticalCenter; text: raiz.van >= raiz.meta ? "¡Listo por hoy!" : raiz.van + " de " + raiz.meta + " vasos"; tamano: Tema.letraGrande; fuerte: true }
        Letra { anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: (raiz.van * (raiz.o.mide ?? 250) / 1000).toFixed(2).replace(/0$/, "").replace(".", ",") + " L"; color: Tema.tenue }
    }
    Grid {
        columns: raiz.porRenglon
        columnSpacing: 10; rowSpacing: 8
        Repeater {
            model: Math.max(raiz.meta, raiz.van)
            // El vaso: más angosto abajo, y el agua hasta cerca del borde.
            Item {
                id: vaso
                required property int index
                readonly property bool lleno: index < raiz.van
                width: 22; height: 34
                Rectangle { anchors.fill: parent; radius: 7; topLeftRadius: 1; topRightRadius: 1; color: zona.containsMouse ? Tema.sobre : "transparent"; border { width: 2; color: vaso.lleno ? raiz.tinta : Qt.alpha(Tema.texto, 0.25) } }
                Rectangle { anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 4 } height: vaso.lleno ? 21 : 0; radius: 4; topLeftRadius: 0; topRightRadius: 0; color: raiz.tinta; opacity: 0.75; Behavior on height { NumberAnimation { duration: 260 /* ms */; easing.type: Easing.OutCubic } } }
                MouseArea { id: zona; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: raiz.poner(vaso.index + 1 === raiz.van ? vaso.index : vaso.index + 1) }
            }
        }
    }
}
