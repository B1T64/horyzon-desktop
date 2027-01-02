// SPDX-License-Identifier: GPL-3.0-only
// Una guía para respirar despacio: el círculo crece al tomar aire y se achica al soltarlo. Se para sola al terminar.
import QtQuick
import qs.componentes
import qs.servicios

Item {
    id: raiz
    property var o: ({})
    property color tinta: Tema.acento
    // Segundos de: tomar aire, aguantar, soltar, esperar.
    readonly property var ritmos: ({ calma: [4, 0, 6, 0], caja: [4, 4, 4, 4], dormir: [4, 7, 8, 0] })
    readonly property var ritmo: ritmos[o.ritmo] ?? ritmos.calma
    readonly property var dice: ["Tomá aire", "Aguantá", "Soltá", "Esperá"]
    readonly property int minutos: o.minutos ?? 2
    property int paso: -1 // -1: parada
    property int vueltas: 0
    readonly property int vuelta: ritmo.reduce((a, b) => a + b, 0)
    readonly property real chico: 0.45
    function seguir(): void {
        let p = paso;
        do { p = (p + 1) % ritmo.length; if (!p && ++vueltas > Math.round(minutos * 60 / vuelta)) { parar(); return; } } while (!ritmo[p]);
        paso = p;
        crece.duration = ritmo[p] * 1000; crece.to = p < 2 ? 1 : chico; crece.restart();
    }
    function parar(): void { crece.stop(); paso = -1; vueltas = 0; bola.scale = chico; }
    onRitmoChanged: parar()
    implicitWidth: 170; implicitHeight: 190
    Rectangle { anchors.centerIn: bola; width: bola.width; height: width; radius: width / 2; color: "transparent"; border { width: 1; color: Qt.alpha(raiz.tinta, 0.35) } }
    Rectangle { id: bola; anchors { top: parent.top; horizontalCenter: parent.horizontalCenter } width: 150; height: width; radius: width / 2; scale: raiz.chico; color: Qt.alpha(raiz.tinta, 0.45); border { width: 2; color: raiz.tinta } }
    NumberAnimation { id: crece; target: bola; property: "scale"; easing.type: Easing.InOutSine; onFinished: raiz.seguir() }
    Letra { anchors.centerIn: bola; text: raiz.paso < 0 ? "Empezar" : raiz.dice[raiz.paso]; fuerte: true }
    Letra { anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter } text: raiz.paso < 0 ? raiz.ritmo.filter(s => s).join(" · ") + " segundos" : "Tocá para parar"; tamano: Tema.letraChica; color: Tema.tenue }
    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (raiz.paso < 0) raiz.seguir(); else raiz.parar() }
}
