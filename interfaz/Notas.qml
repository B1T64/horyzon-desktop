// SPDX-License-Identifier: GPL-3.0-only
// Un papel para anotar rápido. Se guarda solo, en un archivo de texto común.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.componentes

Panel {
    nombre: "notas"
    ancho: 460
    lado: Qt.AlignRight
    Column {
        id: raiz
        padding: 16
        spacing: 10
        focus: true
        property bool cargado: false
        readonly property string ruta: (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/horyzon/notas.txt"
        Component.onDestruction: guardar()
        function guardar(): void { if (cargado && papel.text !== archivo.text()) archivo.setText(papel.text); }
        FileView {
            id: archivo
            path: raiz.ruta
            blockLoading: true
            blockWrites: true
            printErrors: false
            Component.onCompleted: { papel.text = text(); raiz.cargado = true; papel.cursorPosition = papel.length; papel.forceActiveFocus(); }
        }
        Timer { id: pronto; interval: 600; onTriggered: raiz.guardar() }
        Item {
            width: 428; height: 26
            Letra { text: "Notas"; tamano: 15; fuerte: true; anchors.verticalCenter: parent.verticalCenter }
            Boton { anchors.right: parent.right; onTocado: { raiz.guardar(); Motor.correr(["xdg-open", raiz.ruta]); } Letra { text: "Abrir como archivo"; color: Tema.tenue } }
        }
        Rectangle {
            width: 428; height: 380; radius: 11
            color: Qt.alpha(Tema.superficie, 0.7)
            Flickable {
                id: rollo
                anchors { fill: parent; margins: 12 }
                clip: true
                contentHeight: papel.implicitHeight
                function seguir(r: rect): void { if (contentY > r.y) contentY = r.y; else if (contentY + height < r.y + r.height) contentY = r.y + r.height - height; }
                TextEdit {
                    id: papel
                    width: rollo.width
                    height: Math.max(implicitHeight, rollo.height)
                    wrapMode: TextEdit.Wrap
                    textFormat: TextEdit.PlainText
                    selectByMouse: true
                    color: Tema.texto
                    selectionColor: Tema.acento
                    font { family: Tema.letra; pixelSize: 14 }
                    onTextChanged: if (raiz.cargado) pronto.restart()
                    onCursorRectangleChanged: rollo.seguir(cursorRectangle)
                }
            }
            Letra { visible: !papel.text; x: 12; y: 12; text: "Escribí lo que quieras recordar"; color: Tema.tenue; tamano: 14 }
        }
    }
}
