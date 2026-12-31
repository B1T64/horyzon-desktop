// SPDX-License-Identifier: GPL-3.0-only
// Ventana que aparece encima de todo y se cierra al tocar afuera o con Escape. Solo existe mientras está abierta.
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs

LazyLoader {
    id: cargador
    required property string nombre
    property int ancho: 640
    property int lado: Qt.AlignHCenter // o Qt.AlignRight, o Qt.AlignLeft
    property int arriba: 52
    property bool abierto: Motor.panel === nombre
    property var alCerrar: () => { Motor.panel = ""; }
    default property Component contenido
    active: abierto

    PanelWindow {
        id: ventana
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.namespace: "horyzon-" + cargador.nombre
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        BackgroundEffect.blurRegion: Region { item: caja; radius: Tema.radio }

        MouseArea { anchors.fill: parent; onClicked: cargador.alCerrar() }
        Vidrio {
            id: caja
            width: cargador.ancho
            height: Math.min(adentro.implicitHeight, ventana.height - y - 60)
            y: cargador.arriba
            x: cargador.lado === Qt.AlignRight ? ventana.width - width - 12 : cargador.lado === Qt.AlignLeft ? 12 : (ventana.width - width) / 2
            clip: true
            focus: true
            Keys.onEscapePressed: cargador.alCerrar()
            MouseArea { anchors.fill: parent }
            Loader { id: adentro; anchors { left: parent.left; right: parent.right } height: parent.height; sourceComponent: cargador.contenido; focus: true }
            NumberAnimation on opacity { from: 0; to: 1; duration: 90 }
            Mover on scale { from: 0.96; to: 1; tipo: "abrir" }
        }
    }
}
