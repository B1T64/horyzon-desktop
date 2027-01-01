// SPDX-License-Identifier: GPL-3.0-only
// Los programas que más gastan, y cómo cerrarlos.
import QtQuick
import Quickshell
import qs.componentes
import qs.servicios

Column {
    id: todo
    readonly property real util: 420
    readonly property var d: Motor.detalle
    property string seguro: "" // el que espera confirmación
    spacing: 14
    function n(x: real, dec: int): string { return x.toFixed(dec).replace(".", ","); }
    Component.onCompleted: Motor.terminado = ""
    Timer { id: olvidar; interval: 4000; onTriggered: todo.seguro = "" }
    Letra { text: "LO QUE MÁS GASTA"; tamano: 12; fuerte: true; color: Tema.acento }
    Column {
        spacing: 4
        Letra { visible: !(todo.d.programas?.length); text: "Midiendo…"; color: Tema.tenue }
        Repeater {
            model: ScriptModel { values: todo.d.programas ?? []; objectProp: "nombre" }
            Item {
                id: fila
                required property var modelData
                readonly property bool pregunta: todo.seguro === modelData.nombre
                width: todo.util; height: 36
                Icono { id: dibujo; nombre: fila.modelData.icono ?? fila.modelData.nombre; implicitSize: 24; anchors.verticalCenter: parent.verticalCenter }
                Letra { anchors { left: dibujo.right; leftMargin: 10; right: gasto.left; verticalCenter: parent.verticalCenter } text: fila.pregunta ? "¿Seguro? Se pierde lo que no guardaste" : fila.modelData.titulo ?? fila.modelData.nombre; color: fila.pregunta ? Tema.alerta : Tema.texto }
                Letra { id: gasto; visible: !fila.pregunta; width: visible ? 130 : 0; anchors { right: boton.left; rightMargin: 8; verticalCenter: parent.verticalCenter } horizontalAlignment: Text.AlignRight; tamano: 12; color: Tema.tenue; text: todo.n(fila.modelData.cpu * 100, fila.modelData.cpu < 0.1 ? 1 : 0) + "%  ·  " + (fila.modelData.mb >= 1024 ? todo.n(fila.modelData.mb / 1024, 1) + " GB" : Math.round(fila.modelData.mb) + " MB") }
                Boton {
                    id: boton
                    visible: fila.modelData.cerrable
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    activo: fila.pregunta
                    fondoActivo: Qt.alpha(Tema.alerta, 0.35)
                    onTocado: {
                        if (!fila.pregunta) { todo.seguro = fila.modelData.nombre; olvidar.restart(); return; }
                        // La segunda vez que se pide cerrar el mismo, va a la fuerza.
                        Motor.pedir("terminar", { nombre: fila.modelData.nombre, procesos: fila.modelData.procesos, fuerza: Motor.terminado === fila.modelData.nombre });
                        todo.seguro = "";
                    }
                    Letra { text: Motor.terminado === fila.modelData.nombre ? "Forzar" : "Cerrar" }
                }
            }
        }
    }
}
