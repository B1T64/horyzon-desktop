// SPDX-License-Identifier: GPL-3.0-only
// Un dibujo chico hecho con números de 0 a 100: barras, línea, medidor o espectro. Los manda una pieza de otro; acá solo se dibujan.
import QtQuick
import QtQuick.Shapes
import qs.servicios

Loader {
    id: raiz
    property string forma
    property var valores: []
    property color tinta: Tema.texto
    readonly property int cuantos: valores.length
    readonly property int alto: 20
    readonly property int grosor: 2
    readonly property int paso: 4 // de una barra a la siguiente
    sourceComponent: forma === "linea" ? linea : forma === "medidor" ? medidor : forma ? barras : null
    Component {
        id: barras
        Item {
            readonly property bool espectro: raiz.forma === "espectro" // desde el medio, y del segundo color al acento
            implicitWidth: raiz.cuantos * raiz.paso - raiz.grosor
            implicitHeight: raiz.alto
            Repeater {
                model: raiz.cuantos
                Rectangle {
                    required property int index
                    x: index * raiz.paso
                    y: (raiz.alto - height) / (parent.espectro ? 2 : 1)
                    width: raiz.grosor
                    height: Math.max(raiz.grosor, Math.round(raiz.alto * (raiz.valores[index] ?? 0) / 100))
                    radius: 1
                    color: parent.espectro ? Qt.tint(Tema.segundo, Qt.alpha(Tema.acento, index / Math.max(1, raiz.cuantos - 1))) : raiz.tinta
                }
            }
        }
    }
    Component {
        id: linea
        Shape {
            implicitWidth: (raiz.cuantos - 1) * raiz.grosor
            implicitHeight: raiz.alto
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: raiz.tinta; strokeWidth: 1.5; fillColor: "transparent"; joinStyle: ShapePath.RoundJoin; capStyle: ShapePath.RoundCap
                PathPolyline { path: raiz.valores.map((v, i) => Qt.point(i * raiz.grosor, 1 + (raiz.alto - 2) * (1 - v / 100))) }
            }
        }
    }
    Component {
        id: medidor
        Shape {
            id: circulo
            readonly property int grosor: 3
            readonly property real radio: (width - grosor) / 2
            readonly property real medio: width / 2
            implicitWidth: raiz.alto
            implicitHeight: raiz.alto
            preferredRendererType: Shape.CurveRenderer
            ShapePath { strokeColor: Qt.alpha(raiz.tinta, 0.2); strokeWidth: circulo.grosor; fillColor: "transparent"; PathAngleArc { centerX: circulo.medio; centerY: circulo.medio; radiusX: circulo.radio; radiusY: circulo.radio; sweepAngle: 360 } }
            ShapePath {
                strokeColor: raiz.tinta; strokeWidth: circulo.grosor; fillColor: "transparent"
                PathAngleArc { centerX: circulo.medio; centerY: circulo.medio; radiusX: circulo.radio; radiusY: circulo.radio; startAngle: -90; sweepAngle: 3.6 * (raiz.valores[0] ?? 0) }
            }
        }
    }
}
