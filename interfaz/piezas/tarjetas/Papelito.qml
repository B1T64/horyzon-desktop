// SPDX-License-Identifier: GPL-3.0-only
// Un papelito pegado en el escritorio. Se pueden poner los que quieras; cada uno guarda lo suyo.
import QtQuick
import qs.servicios

Rectangle {
    id: raiz
    property string pid
    property bool edita
    readonly property string puesto: Diseno.suelta(pid)?.texto ?? ""
    readonly property int margen: 16
    readonly property color tinta: "#3b3320"
    implicitWidth: 200
    implicitHeight: Math.max(150, papel.implicitHeight + 2 * margen)
    radius: 6
    color: "#f4e29a"
    onPuestoChanged: if (!papel.activeFocus) papel.text = puesto
    function guardar(): void { pronto.stop(); if (!edita && Diseno.suelta(pid) && papel.text !== puesto) Diseno.anotar(pid, { texto: papel.text }); }
    Timer { id: pronto; interval: Diseno.msGuardar; onTriggered: raiz.guardar() }
    TextEdit {
        id: papel
        anchors { fill: parent; margins: raiz.margen }
        wrapMode: TextEdit.Wrap
        textFormat: TextEdit.PlainText
        selectByMouse: true
        color: raiz.tinta
        selectionColor: "#c9a93a"
        font { family: Tema.letra; pixelSize: Tema.letraGrande }
        Component.onCompleted: text = raiz.puesto
        onTextChanged: if (activeFocus) pronto.restart()
        onActiveFocusChanged: if (!activeFocus) raiz.guardar()
        Text { visible: !papel.text; text: "Escribí acá"; color: Qt.alpha(raiz.tinta, 0.5); font: papel.font }
    }
}
