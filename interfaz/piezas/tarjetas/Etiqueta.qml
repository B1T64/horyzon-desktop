// SPDX-License-Identifier: GPL-3.0-only
// Un texto grande sobre el fondo: un título para una parte del escritorio, una frase, un nombre.
import QtQuick
import qs.servicios

TextEdit {
    id: raiz
    property string pid
    property var o: ({})
    property bool edita
    property color tinta: Tema.texto
    readonly property string puesto: String(Piezas.suyo(pid).texto ?? "")
    readonly property int anchoMayor: 900
    onPuestoChanged: if (!activeFocus) text = puesto
    Component.onCompleted: text = puesto
    function guardar(): void { pronto.stop(); if (!edita && text !== puesto) Piezas.guardar(pid, { texto: text }); }
    Timer { id: pronto; interval: Diseno.msGuardar; onTriggered: raiz.guardar() }
    onTextChanged: if (activeFocus) pronto.restart()
    onActiveFocusChanged: if (!activeFocus) guardar()
    width: Math.min(anchoMayor, Math.max(60, implicitWidth, fantasma.visible ? fantasma.implicitWidth : 0))
    wrapMode: TextEdit.Wrap
    textFormat: TextEdit.PlainText
    horizontalAlignment: o.lado === "derecha" ? TextEdit.AlignRight : o.lado === "medio" ? TextEdit.AlignHCenter : TextEdit.AlignLeft
    color: tinta
    selectionColor: Tema.acento
    font { family: Tema.letra; pixelSize: raiz.o.tamano ?? 40; weight: raiz.o.letra === "fina" ? Font.Light : raiz.o.letra === "gruesa" ? Font.Black : Font.DemiBold }
    Text { id: fantasma; visible: !raiz.text; text: "Escribí acá"; color: Qt.alpha(Tema.texto, 0.45); font: raiz.font }
}
