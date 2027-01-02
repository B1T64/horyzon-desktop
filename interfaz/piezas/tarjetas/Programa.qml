// SPDX-License-Identifier: GPL-3.0-only
// Un programa suelto en el escritorio.
import QtQuick
import qs.componentes
import qs.servicios

Item {
    id: raiz
    property var c: null
    implicitWidth: 92
    implicitHeight: 88
    Rectangle { anchors.fill: parent; radius: Tema.radioTarjeta; color: Qt.alpha(Tema.texto, toque.containsMouse ? 0.12 : 0) }
    Icono { anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 6 } nombre: raiz.c?.app ?? ""; implicitSize: 52; scale: toque.pressed ? 0.92 : 1 }
    Letra { anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 5 } horizontalAlignment: Text.AlignHCenter; text: raiz.c?.n ?? ""; tamano: Tema.letraChica; style: Text.Raised; styleColor: Qt.alpha("black", 0.6) }
    MouseArea { id: toque; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: raiz.c.f(); onDoubleClicked: {} /* uno solo, ver Boton */ }
}
