// SPDX-License-Identifier: GPL-3.0-only
import QtQuick
import Quickshell
import qs.servicios

Column {
    id: raiz
    property int corrido: 0 // meses desde hoy
    readonly property date hoy: reloj.date
    readonly property date primero: new Date(hoy.getFullYear(), hoy.getMonth() + corrido, 1)
    readonly property int semana: 7
    readonly property int vacios: (primero.getDay() + semana - 1) % semana // la semana empieza el lunes
    readonly property int dias: new Date(primero.getFullYear(), primero.getMonth() + 1, 0).getDate()
    readonly property real celda: width / semana
    spacing: Tema.juntas
    SystemClock { id: reloj; precision: SystemClock.Minutes }
    Item {
        width: parent.width; height: 30
        Boton { seguido: true; onTocado: raiz.corrido--; Simbolo { nombre: "go-previous-symbolic"; implicitSize: 14 } }
        Letra { anchors.centerIn: parent; tamano: Tema.letraMedia; fuerte: true; text: raiz.primero.toLocaleString(Qt.locale("es_AR"), "MMMM yyyy") }
        MouseArea { anchors { fill: parent; leftMargin: 40; rightMargin: 40 /* las flechas */ } cursorShape: Qt.PointingHandCursor; onClicked: raiz.corrido = 0; onWheel: e => raiz.corrido += e.angleDelta.y > 0 ? -1 : 1 }
        Boton { anchors.right: parent.right; seguido: true; onTocado: raiz.corrido++; Simbolo { nombre: "go-next-symbolic"; implicitSize: 14 } }
    }
    Grid {
        columns: raiz.semana
        Repeater {
            model: ["L", "M", "M", "J", "V", "S", "D"]
            Letra { required property string modelData; width: raiz.celda; height: 22; horizontalAlignment: Text.AlignHCenter; text: modelData; tamano: Tema.letraMini; color: Tema.tenue }
        }
        Repeater {
            model: raiz.vacios + raiz.dias
            Item {
                id: dia
                required property int index
                readonly property int n: index - raiz.vacios + 1
                readonly property bool esHoy: raiz.corrido === 0 && n === raiz.hoy.getDate()
                width: raiz.celda; height: 28
                Rectangle { visible: dia.esHoy; anchors.centerIn: parent; width: 26; height: width; radius: width / 2; color: Tema.acento }
                Letra { visible: dia.n > 0; anchors.centerIn: parent; text: dia.n; fuerte: dia.esHoy; color: dia.esHoy ? Tema.fondo : dia.index % raiz.semana > 4 ? Tema.tenue : Tema.texto }
            }
        }
    }
}
