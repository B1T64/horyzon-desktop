// SPDX-License-Identifier: GPL-3.0-only
import QtQuick
import Quickshell
import qs.servicios

Column {
    id: raiz
    property int corrido: 0 // meses desde hoy
    readonly property date hoy: reloj.date
    readonly property date primero: new Date(hoy.getFullYear(), hoy.getMonth() + corrido, 1)
    readonly property int vacios: (primero.getDay() + 6) % 7 // la semana empieza el lunes
    readonly property int dias: new Date(primero.getFullYear(), primero.getMonth() + 1, 0).getDate()
    readonly property real celda: width / 7
    spacing: 6
    SystemClock { id: reloj; precision: SystemClock.Minutes }
    Item {
        width: parent.width; height: 30
        Boton { onTocado: raiz.corrido--; Simbolo { nombre: "go-previous-symbolic"; implicitSize: 14 } }
        Letra { anchors.centerIn: parent; tamano: 14; fuerte: true; text: raiz.primero.toLocaleString(Qt.locale("es_AR"), "MMMM yyyy") }
        MouseArea { anchors { fill: parent; leftMargin: 40; rightMargin: 40 } cursorShape: Qt.PointingHandCursor; onClicked: raiz.corrido = 0; onWheel: e => raiz.corrido += e.angleDelta.y > 0 ? -1 : 1 }
        Boton { anchors.right: parent.right; onTocado: raiz.corrido++; Simbolo { nombre: "go-next-symbolic"; implicitSize: 14 } }
    }
    Grid {
        columns: 7
        Repeater {
            model: ["L", "M", "M", "J", "V", "S", "D"]
            Letra { required property string modelData; width: raiz.celda; height: 22; horizontalAlignment: Text.AlignHCenter; text: modelData; tamano: 11; color: Tema.tenue }
        }
        Repeater {
            model: raiz.vacios + raiz.dias
            Item {
                id: dia
                required property int index
                readonly property int n: index - raiz.vacios + 1
                readonly property bool esHoy: raiz.corrido === 0 && n === raiz.hoy.getDate()
                width: raiz.celda; height: 28
                Rectangle { visible: dia.esHoy; anchors.centerIn: parent; width: 26; height: 26; radius: 13; color: Tema.acento }
                Letra { visible: dia.n > 0; anchors.centerIn: parent; text: dia.n; fuerte: dia.esHoy; color: dia.esHoy ? Tema.fondo : dia.index % 7 > 4 ? Tema.tenue : Tema.texto }
            }
        }
    }
}
