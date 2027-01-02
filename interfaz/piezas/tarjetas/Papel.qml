// SPDX-License-Identifier: GPL-3.0-only
// Un papel para anotar rápido. Se guarda solo, en un archivo de texto común. El menú y el suelto son el mismo papel.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.componentes
import qs.servicios

Column {
    id: raiz
    property bool edita
    property string donde
    readonly property real ancho: donde === "fondo" ? 300 : 428
    property bool cargado: false
    readonly property string ruta: (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/horyzon/notas.txt"
    spacing: 10
    property bool fallo: false // no hay dónde escribirlo: disco lleno o sin permiso
    // Al cerrarlo sin haber podido guardar, lo escrito queda en lo copiado: es lo único que no necesita disco.
    Component.onDestruction: { guardar(); if (fallo) Motor.pedir("copiar", { texto: papel.text }); }
    function guardar(): void {
        pronto.stop();
        if (!cargado || edita || papel.text === archivo.text()) return;
        archivo.setText(papel.text);
        archivo.reload(); // con el disco lleno, Quickshell 0.3.2 dice que guardó: se mira si quedó
        const mal = archivo.text() !== papel.text;
        if (mal && !fallo) Avisos.nota("No pude guardar las notas", "¿Está lleno el disco? Lo que escribiste queda en lo copiado al cerrarlas.", "dialog-warning-symbolic", true);
        fallo = mal;
    }
    FileView {
        id: archivo
        path: raiz.ruta
        blockAllReads: true // con blockLoading, lo releído llegaba tarde
        blockWrites: true
        printErrors: false
        watchChanges: true
        onFileChanged: { reload(); if (!pronto.running && text() !== papel.text) papel.text = text(); }
        Component.onCompleted: { papel.text = text(); raiz.cargado = true; papel.cursorPosition = papel.length; Qt.callLater(() => { if (raiz.donde !== "fondo" && !raiz.edita) papel.forceActiveFocus(); }); } // después: recién creada todavía no sabe dónde está
    }
    Timer { id: pronto; interval: Diseno.msGuardar; onTriggered: raiz.guardar() }
    Item {
        width: raiz.ancho; height: 26
        Letra { text: "Notas"; tamano: Tema.letraGrande; fuerte: true; anchors.verticalCenter: parent.verticalCenter }
        Boton { anchors.right: parent.right; onTocado: { raiz.guardar(); Motor.correr(["xdg-open", raiz.ruta]); } Letra { text: raiz.donde === "fondo" ? "Abrir" : "Abrir como archivo"; color: Tema.tenue } }
    }
    Rectangle {
        width: raiz.ancho; height: raiz.donde === "fondo" ? 220 : 380; radius: Tema.radioCampo
        color: Tema.tarjeta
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
                font { family: Tema.letra; pixelSize: Tema.letraMedia }
                onTextChanged: if (raiz.cargado && activeFocus) pronto.restart()
                onCursorRectangleChanged: rollo.seguir(cursorRectangle)
            }
        }
        Letra { visible: !papel.text; x: 12; y: 12; text: "Escribí lo que quieras recordar"; color: Tema.tenue; tamano: Tema.letraMedia }
    }
}
