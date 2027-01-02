// SPDX-License-Identifier: GPL-3.0-only
// La primera vez que se entra: cuatro cosas que se hacen con el mouse y no se adivinan. Se va con un clic y no vuelve.
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.componentes
import qs.servicios

LazyLoader {
    active: Motor.ajustes.bienvenida === true && !Motor.bloqueado // lo anota el motor la primera vez que arranca
    PanelWindow {
        exclusionMode: ExclusionMode.Ignore
        implicitWidth: 560
        implicitHeight: todo.height
        color: "transparent"
        WlrLayershell.namespace: "horyzon-bienvenida"
        WlrLayershell.layer: WlrLayer.Top
        BackgroundEffect.blurRegion: Region { item: caja; radius: Tema.radio }
        Vidrio {
            id: caja
            anchors.fill: parent
            NumberAnimation on opacity { from: 0; to: 1; duration: Tema.msRapido }
            Column {
                id: todo
                width: parent.width
                padding: 24
                readonly property int dibujo: 40
                spacing: 18
                Letra { text: "Cuatro cosas para hacer con el mouse"; tamano: 20; fuerte: true }
                Repeater {
                    model: [
                        { i: "input-mouse-symbolic", t: "Clic derecho en el fondo", d: "Ajustes, otro fondo, capturas y mover lo que hay en el escritorio" },
                        { i: "view-grid-symbolic", t: "Clic derecho en un grupo de la barra, arriba a la izquierda", d: "Cerrar una ventana, acomodarlas o ponerle nombre al grupo" },
                        { i: "drag-handle-symbolic", t: "Arrastrar un ícono de la barra a otro grupo", d: "Se lleva esa ventana ahí" },
                        { i: "go-bottom-symbolic", t: "Llevar el mouse al borde de abajo", d: "Vuelven los programas, si una ventana los tapaba" }]
                    Row {
                        required property var modelData
                        spacing: 14
                        Rectangle { width: todo.dibujo; height: todo.dibujo; radius: 12; color: Qt.alpha(Tema.acento, 0.22); Simbolo { anchors.centerIn: parent; nombre: modelData.i; implicitSize: 20 } }
                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 2
                            Letra { text: modelData.t; tamano: 15; fuerte: true }
                            Letra { text: modelData.d; color: Tema.tenue }
                        }
                    }
                }
                Boton { x: parent.width - width - todo.padding; activo: true; implicitHeight: 34; Letra { text: "Entendido" } }
            }
            MouseArea { id: cierra; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Motor.ajustar({ bienvenida: false }) }
        }
    }
}
