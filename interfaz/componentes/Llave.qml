// SPDX-License-Identifier: GPL-3.0-only
// Botón grande de encendido y apagado, con un renglón que cuenta cómo está.
import QtQuick
import qs.servicios

Rectangle {
    id: raiz
    property string icono
    property string titulo
    property string detalle
    property bool prendido
    property bool puede: true
    signal tocado
    implicitWidth: 184
    implicitHeight: 54
    radius: Tema.radioTarjeta
    opacity: puede ? 1 : 0.45
    color: prendido ? Qt.alpha(Tema.acento, zona.containsMouse ? 0.42 : 0.32) : zona.containsMouse ? Tema.superficie : Tema.tarjeta
    Behavior on color { ColorAnimation { duration: Tema.msSuave } }
    Simbolo { id: dibujo; nombre: raiz.icono; tinta: raiz.prendido ? Tema.acento : Tema.texto; implicitSize: 19; x: 14; anchors.verticalCenter: parent.verticalCenter }
    Column {
        anchors { left: dibujo.right; leftMargin: 11; right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
        Letra { width: parent.width; text: raiz.titulo; fuerte: true }
        Letra { width: parent.width; visible: text; text: raiz.detalle; tamano: Tema.letraMini; color: Tema.tenue }
    }
    MouseArea { id: zona; anchors.fill: parent; enabled: raiz.puede; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: raiz.tocado(); onDoubleClicked: {} /* uno solo, ver Boton */ }
}
