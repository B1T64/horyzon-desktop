// SPDX-License-Identifier: GPL-3.0-only
// Una foto en el escritorio. Un clic elige cuál.
import QtQuick
import Quickshell.Io
import qs.componentes
import qs.servicios

Rectangle {
    id: raiz
    property string pid
    readonly property string ruta: Diseno.suelta(pid)?.ruta ?? ""
    readonly property bool lista: imagen.status === Image.Ready
    readonly property int marco: 4
    implicitWidth: 260
    implicitHeight: lista ? Math.round((implicitWidth - 2 * marco) * imagen.implicitHeight / Math.max(1, imagen.implicitWidth)) + 2 * marco : 180
    radius: 10
    color: Tema.vidrio
    Image { id: imagen; anchors { fill: parent; margins: raiz.marco } source: raiz.ruta ? "file://" + raiz.ruta : ""; asynchronous: true; fillMode: Image.PreserveAspectFit; sourceSize.width: 2 * raiz.implicitWidth; mipmap: true }
    Letra { visible: !raiz.lista; anchors.centerIn: parent; text: elegir.running ? "Eligiendo…" : raiz.ruta ? "No encuentro la foto" : "Tocá para elegir una foto"; color: Tema.tenue }
    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: elegir.running = true }
    Process {
        id: elegir
        command: ["zenity", "--file-selection", "--title=Elegí una foto", "--file-filter=Fotos | *.jpg *.jpeg *.png *.webp *.gif *.JPG *.PNG"]
        stdout: StdioCollector { onStreamFinished: if (text.trim()) Diseno.anotar(raiz.pid, { ruta: text.trim() }) }
    }
}
