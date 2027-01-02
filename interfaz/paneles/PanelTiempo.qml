// SPDX-License-Identifier: GPL-3.0-only
// Cuenta regresiva: se elige con un clic o girando la rueda sobre el círculo. IDEA del reloj de GNOME y del de los teléfonos.
import QtQuick
import QtQuick.Shapes
import qs.componentes
import qs.servicios
import qs.servicios.equipo

Panel {
    nombre: "tiempo"
    ancho: 340
    lado: Qt.AlignRight
    Column {
        id: todo
        property int minutos: 25 // lo que dura un pomodoro
        readonly property int maximo: 180
        readonly property int vuelta: 60 // minutos que llenan el círculo
        readonly property bool corre: Cuenta.falta > 0
        padding: 22
        spacing: 18
        Item {
            width: 296; height: 220
            Shape {
                id: circulo
                anchors.centerIn: parent
                readonly property int grosor: 10
                readonly property real radio: (width - grosor) / 2 - 2
                width: 210; height: width
                preferredRendererType: Shape.CurveRenderer
                ShapePath { strokeColor: Tema.superficie; strokeWidth: circulo.grosor; fillColor: "transparent"; PathAngleArc { centerX: circulo.width / 2; centerY: circulo.height / 2; radiusX: circulo.radio; radiusY: circulo.radio; startAngle: 0; sweepAngle: 360 } }
                ShapePath {
                    strokeColor: Cuenta.pausada ? Tema.tenue : Tema.acento; strokeWidth: circulo.grosor; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                    PathAngleArc { centerX: circulo.width / 2; centerY: circulo.height / 2; radiusX: circulo.radio; radiusY: circulo.radio; startAngle: -90; sweepAngle: 360 * (todo.corre ? Cuenta.falta / Math.max(1, Cuenta.total) : Math.min(1, todo.minutos / todo.vuelta)); Behavior on sweepAngle { NumberAnimation { duration: 250 } } }
                }
            }
            Column {
                anchors.centerIn: parent
                Letra { anchors.horizontalCenter: parent.horizontalCenter; text: todo.corre ? Cuenta.texto : todo.minutos + ":00"; tamano: 44; fuerte: true }
                Letra { anchors.horizontalCenter: parent.horizontalCenter; text: Cuenta.pausada ? "En pausa" : todo.corre ? "Termina a las " + Qt.formatTime(new Date(Cuenta._fin), "HH:mm") : "Girá la rueda"; color: Tema.tenue; tamano: Tema.letraChica }
            }
            MouseArea { anchors.fill: circulo; acceptedButtons: Qt.NoButton; onWheel: e => { const n = Muesca.sumar(e.angleDelta.y); if (!n) return; if (todo.corre) { if (Cuenta.falta + n * 60 > 0) Cuenta.sumar(n); } else todo.minutos = Math.max(1, Math.min(todo.maximo, todo.minutos + n)); } }
        }
        Row {
            visible: !todo.corre
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Tema.juntas
            Repeater { model: [5, 10, 15, 25, 45, 60]; Boton { required property int modelData; implicitWidth: 43; implicitHeight: Tema.altoFila; activo: todo.minutos === modelData; relleno: true; onTocado: todo.minutos = modelData; Letra { text: parent.parent.modelData } } }
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 8
            Boton { visible: !todo.corre; implicitWidth: 180; implicitHeight: Tema.altoGrande; activo: true; onTocado: Cuenta.sumar(todo.minutos); Letra { text: "Empezar"; fuerte: true } }
            Boton { visible: todo.corre; implicitWidth: 120; implicitHeight: Tema.altoGrande; activo: true; onTocado: Cuenta.pausar(); Letra { text: Cuenta.pausada ? "Seguir" : "Pausa"; fuerte: true } }
            Boton { visible: todo.corre; implicitWidth: 80; implicitHeight: Tema.altoGrande; relleno: true; seguido: true; onTocado: Cuenta.sumar(5); Letra { text: "+5 min" } }
            Boton { visible: todo.corre; implicitWidth: 72; implicitHeight: Tema.altoGrande; relleno: true; onTocado: Cuenta.parar(); Letra { text: "Parar" } }
        }
    }
}
