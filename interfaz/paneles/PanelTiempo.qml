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
        property int minutos: 25
        readonly property bool corre: Cuenta.falta > 0
        padding: 22
        spacing: 18
        Item {
            width: 296; height: 220
            Shape {
                id: circulo
                anchors.centerIn: parent
                width: 210; height: 210
                preferredRendererType: Shape.CurveRenderer
                ShapePath { strokeColor: Tema.superficie; strokeWidth: 10; fillColor: "transparent"; PathAngleArc { centerX: 105; centerY: 105; radiusX: 98; radiusY: 98; startAngle: 0; sweepAngle: 360 } }
                ShapePath {
                    strokeColor: Cuenta.pausada ? Tema.tenue : Tema.acento; strokeWidth: 10; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                    PathAngleArc { centerX: 105; centerY: 105; radiusX: 98; radiusY: 98; startAngle: -90; sweepAngle: 360 * (todo.corre ? Cuenta.falta / Math.max(1, Cuenta.total) : Math.min(1, todo.minutos / 60)); Behavior on sweepAngle { NumberAnimation { duration: 250 } } }
                }
            }
            Column {
                anchors.centerIn: parent
                Letra { anchors.horizontalCenter: parent.horizontalCenter; text: todo.corre ? Cuenta.texto : todo.minutos + ":00"; tamano: 44; fuerte: true }
                Letra { anchors.horizontalCenter: parent.horizontalCenter; text: Cuenta.pausada ? "En pausa" : todo.corre ? "Termina a las " + Qt.formatTime(new Date(Cuenta._fin), "HH:mm") : "Girá la rueda"; color: Tema.tenue; tamano: 12 }
            }
            MouseArea { anchors.fill: circulo; acceptedButtons: Qt.NoButton; onWheel: e => { const n = Muesca.sumar(e.angleDelta.y); if (!n) return; if (todo.corre) { if (Cuenta.falta + n * 60 > 0) Cuenta.sumar(n); } else todo.minutos = Math.max(1, Math.min(180, todo.minutos + n)); } }
        }
        Row {
            visible: !todo.corre
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 6
            Repeater { model: [5, 10, 15, 25, 45, 60]; Boton { required property int modelData; implicitWidth: 43; implicitHeight: 34; activo: todo.minutos === modelData; color: activo ? fondoActivo : Qt.alpha(Tema.superficie, encima ? 1 : 0.7); onTocado: todo.minutos = modelData; Letra { text: parent.parent.modelData } } }
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 8
            Boton { visible: !todo.corre; implicitWidth: 180; implicitHeight: 40; activo: true; onTocado: Cuenta.sumar(todo.minutos); Letra { text: "Empezar"; fuerte: true } }
            Boton { visible: todo.corre; implicitWidth: 120; implicitHeight: 40; activo: true; onTocado: Cuenta.pausar(); Letra { text: Cuenta.pausada ? "Seguir" : "Pausa"; fuerte: true } }
            Boton { visible: todo.corre; implicitWidth: 80; implicitHeight: 40; color: Qt.alpha(Tema.superficie, encima ? 1 : 0.7); onTocado: Cuenta.sumar(5); Letra { text: "+5 min" } }
            Boton { visible: todo.corre; implicitWidth: 72; implicitHeight: 40; color: Qt.alpha(Tema.superficie, encima ? 1 : 0.7); onTocado: Cuenta.parar(); Letra { text: "Parar" } }
        }
    }
}
