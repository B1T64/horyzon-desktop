// SPDX-License-Identifier: GPL-3.0-only
// Un escritorio en la barra, con los íconos de lo que tiene abierto. IDEA de Space Bar (GNOME) y Caelestia.
// Si le pusiste nombre (Nombres.qml), va adelante. Clic en un ícono va a esa ventana; arrastrarlo a otro grupo la lleva; clic derecho abre "Acomodar" para esa ventana; clic del medio la cierra.
import QtQuick
import Quickshell
import qs.servicios

Rectangle {
    id: raiz
    required property var grupo
    readonly property int maximo: 5 // íconos; los demás se cuentan: "+3"
    readonly property int icono: 20
    readonly property int bolita: 12 // un grupo vacío
    readonly property int nombreMaximo: 96
    readonly property int arrastra: 10 // píxeles: menos que esto es un clic
    readonly property var suyas: Motor.ventanas.filter(v => v.escritorio === grupo.id).sort((a, b) => a.orden - b.orden || a.id - b.id)
    signal lleva(var ventana, real x) // mientras se arrastra, en coordenadas de la ventana
    signal suelta(var ventana, real x)
    property bool destino: false // le van a soltar un ícono encima
    readonly property bool lleno: suyas.length > 0 || grupo.nombre !== ""
    height: lleno ? Tema.altoPieza : bolita
    width: lleno ? fila.width + 12 + (rotulo.visible ? 6 : 0) : grupo.activo ? 30 : bolita
    radius: height / 2
    color: destino ? Qt.alpha(Tema.segundo, 0.5) : grupo.urgente ? Qt.alpha(Tema.alerta, 0.5) : lleno ? Qt.alpha(grupo.activo ? Tema.acento : Tema.texto, grupo.activo ? 0.28 : zona.containsMouse ? 0.12 : 0.06) : grupo.activo ? Tema.acento : Qt.alpha(Tema.tenue, 0.35)
    Behavior on width { Mover {} }
    Behavior on color { ColorAnimation { duration: Tema.msSuave } }
    MouseArea {
        id: zona
        anchors { fill: parent; margins: raiz.lleno ? 0 : -6 }
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        property var tomada: null
        property real desde: 0
        property bool lejos: false
        function en(x: real): var { return raiz.suyas[cual(x)] ?? null; }
        function cual(x: real): int { return Math.floor((x - fila.x - (rotulo.visible ? rotulo.width + fila.spacing : 0)) / (raiz.icono + fila.spacing)); }
        onPressed: e => { desde = e.x; lejos = false; tomada = e.button === Qt.LeftButton ? tocada(e.x) : null; }
        function tocada(x: real): var { return cual(x) < raiz.maximo ? en(x) : null; }
        onPositionChanged: e => { if (!pressed || !tomada) return; lejos = lejos || Math.abs(e.x - desde) > raiz.arrastra; if (lejos) raiz.lleva(tomada, mapToItem(null, e.x, 0).x); }
        onCanceled: { if (lejos) raiz.suelta(null, 0); tomada = null; }
        onReleased: e => { if (lejos) raiz.suelta(tomada, mapToItem(null, e.x, 0).x); }
        onClicked: e => {
            if (lejos) return;
            const v = tocada(e.x);
            if (e.button === Qt.MiddleButton) { if (v) Motor.pedir("cerrar", { id: v.id }); }
            else if (e.button === Qt.RightButton) { Motor.pedir("escritorio", { id: raiz.grupo.id }); Ventanas.senalada = v?.id ?? 0; Motor.panel = "acomodar"; }
            else if (tomada) Motor.pedir("enfocar", { id: tomada.id });
            else Motor.pedir("escritorio", { id: raiz.grupo.id });
        }
        onWheel: e => { const n = Muesca.sumar(e.angleDelta.y); if (n) Motor.pedir("andar", { dato: n > 0 ? "grupoAnterior" : "grupoSiguiente" }); }
    }
    Row {
        id: fila
        anchors.centerIn: parent
        spacing: 4
        Letra { id: rotulo; visible: text; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, raiz.nombreMaximo); text: raiz.grupo.nombre; tamano: Tema.letraChica; fuerte: true; opacity: raiz.grupo.activo ? 1 : 0.7 }
        Repeater {
            model: ScriptModel { values: raiz.suyas.slice(0, raiz.maximo); objectProp: "id" }
            Icono {
                required property var modelData
                nombre: modelData.icono
                implicitSize: raiz.icono
                opacity: modelData.id === Motor.actual || !raiz.grupo.activo ? 1 : 0.6
                Rectangle { visible: parent.modelData.id === Motor.actual; anchors { horizontalCenter: parent.horizontalCenter; top: parent.bottom } width: 8; height: 2; radius: 1; color: Tema.acento }
            }
        }
        Letra { visible: raiz.suyas.length > raiz.maximo; anchors.verticalCenter: parent.verticalCenter; text: "+" + (raiz.suyas.length - raiz.maximo); tamano: Tema.letraChica; color: Tema.tenue }
    }
}
