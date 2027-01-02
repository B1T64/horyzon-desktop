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
    // Con el mouse encima nadie cambia de lugar: si no, al ir a tocar Cerrar podía quedar otro programa abajo.
    property var filas: []
    onDChanged: {
        const nuevas = d.programas ?? [], lugar = p => { const i = filas.findIndex(f => f.nombre === p.nombre); return i < 0 ? filas.length : i; };
        filas = mira.hovered ? [...nuevas].sort((a, b) => lugar(a) - lugar(b)) : nuevas;
    }
    spacing: Tema.entrePartes
    function n(x: real, dec: int): string { return x.toFixed(dec).replace(".", ","); }
    Component.onCompleted: { Motor.terminado = ""; filas = d.programas ?? []; }
    HoverHandler { id: mira }
    Timer { id: olvidar; interval: Diseno.msSegundoToque; onTriggered: todo.seguro = "" }
    Seccion { text: "LO QUE MÁS GASTA" }
    Column {
        spacing: 4
        Letra { visible: todo.filas.length === 0; text: "Midiendo…"; color: Tema.tenue }
        Repeater {
            model: ScriptModel { values: todo.filas; objectProp: "nombre" }
            Item {
                id: fila
                required property var modelData
                readonly property bool pregunta: todo.seguro === modelData.nombre
                width: todo.util; height: 36
                Icono { id: dibujo; nombre: fila.modelData.icono ?? fila.modelData.nombre; implicitSize: 24; anchors.verticalCenter: parent.verticalCenter }
                Letra { anchors { left: dibujo.right; leftMargin: 10; right: gasto.left; verticalCenter: parent.verticalCenter } text: fila.pregunta ? "¿Seguro? Se pierde lo que no guardaste" : fila.modelData.titulo ?? fila.modelData.nombre; color: fila.pregunta ? Tema.alerta : Tema.texto }
                Letra {
                    id: gasto
                    readonly property string cpu: todo.n(fila.modelData.cpu * 100, fila.modelData.cpu < 0.1 ? 1 : 0) + "%" // con un decimal si es menos del 10%
                    readonly property string memoria: fila.modelData.mb >= Catalogo.kb ? todo.n(fila.modelData.mb / Catalogo.kb, 1) + " GB" : Math.round(fila.modelData.mb) + " MB"
                    visible: !fila.pregunta
                    width: visible ? 130 : 0
                    anchors { right: boton.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    horizontalAlignment: Text.AlignRight
                    tamano: Tema.letraChica
                    color: Tema.tenue
                    text: cpu + "  ·  " + memoria
                }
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
