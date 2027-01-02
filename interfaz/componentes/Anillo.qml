// SPDX-License-Identifier: GPL-3.0-only
// Un anillo que se va llenando desde arriba, de 0 a 1.
import QtQuick
import QtQuick.Shapes
import qs.servicios

Item {
    id: raiz
    property real va: 0
    property color tinta: Tema.acento
    property int grosor: 6
    implicitWidth: 60
    implicitHeight: width
    component Arco: ShapePath {
        property real parte: 1
        fillColor: "transparent"; strokeWidth: raiz.grosor; capStyle: ShapePath.RoundCap
        PathAngleArc { centerX: raiz.width / 2; centerY: raiz.height / 2; radiusX: (raiz.width - raiz.grosor) / 2; radiusY: radiusX; startAngle: -90; sweepAngle: 360 * parte }
    }
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        Arco { strokeColor: Qt.alpha(Tema.texto, 0.12) }
        Arco { parte: Math.max(0, Math.min(1, raiz.va)); strokeColor: raiz.va > 0 ? raiz.tinta : "transparent" }
    }
}
