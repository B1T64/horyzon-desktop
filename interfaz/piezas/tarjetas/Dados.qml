// SPDX-License-Identifier: GPL-3.0-only
// Dados: se tiran con un clic.
import QtQuick
import qs.componentes
import qs.servicios

Column {
    id: raiz
    property var o: ({})
    property color tinta: Tema.acento
    readonly property int cuantos: o.cuantos ?? 2
    readonly property int caras: o.caras ?? 6
    property var salio: []
    property int vueltas: 0 // las que faltan para que se queden quietos
    readonly property int msVuelta: 55
    readonly property int giros: 9
    // Qué puntos lleva cada cara del dado común, en una grilla de 3 x 3.
    readonly property var puntos: [[], [4], [2, 6], [2, 4, 6], [0, 2, 6, 8], [0, 2, 4, 6, 8], [0, 2, 3, 5, 6, 8]]
    function echar(): void { salio = Array.from({ length: cuantos }, () => 1 + Math.floor(Math.random() * caras)); }
    onCuantosChanged: echar()
    onCarasChanged: echar()
    Component.onCompleted: echar()
    spacing: 8
    Timer { interval: raiz.msVuelta; repeat: true; running: raiz.vueltas > 0; onTriggered: { raiz.echar(); --raiz.vueltas; } }
    Row {
        id: mesa
        spacing: 10
        Repeater {
            model: raiz.cuantos
            Rectangle {
                id: dado
                required property int index
                readonly property int cara: raiz.salio[index] ?? 1
                width: 56; height: width
                radius: 12
                color: Tema.texto
                rotation: raiz.vueltas ? (raiz.vueltas * 37 + index * 50) % 40 - 20 : 0
                Behavior on rotation { NumberAnimation { duration: raiz.msVuelta } }
                Grid { visible: raiz.caras === 6; anchors.centerIn: parent; columns: 3; spacing: 4; Repeater { model: 9; Rectangle { required property int index; width: 10; height: width; radius: width / 2; color: Tema.fondo; opacity: raiz.puntos[dado.cara]?.includes(index) ? 1 : 0 } } }
                Letra { visible: raiz.caras !== 6; anchors.centerIn: parent; text: dado.cara; tamano: 26; fuerte: true; color: Tema.fondo }
            }
        }
    }
    Letra { anchors.horizontalCenter: mesa.horizontalCenter; text: raiz.vueltas ? "…" : raiz.cuantos > 1 ? "Suman " + raiz.salio.reduce((a, b) => a + b, 0) : "Salió " + (raiz.salio[0] ?? ""); fuerte: true; color: raiz.tinta }
    TapHandler { cursorShape: Qt.PointingHandCursor; onTapped: raiz.vueltas = raiz.giros }
}
