// SPDX-License-Identifier: GPL-3.0-only
// Qué está gastando la PC, y cómo cortarlo. IDEA de Astra Monitor, TopHat, Vitals, NetSpeed y Force Quit (GNOME) y del monitor de Plasma.
import QtQuick
import Quickshell
import qs.componentes

Panel {
    nombre: "sistema"
    ancho: 460
    lado: Qt.AlignRight
    Column {
        id: todo
        readonly property real util: 420
        readonly property var d: Motor.detalle
        readonly property var h: Motor.historia
        property string seguro: "" // el que espera confirmación
        padding: 20
        spacing: 14
        function n(x: real, dec: int): string { return x.toFixed(dec).replace(".", ","); }
        function serie(k: string): var {
            const v = h.map(x => x[k]).filter(x => x !== undefined);
            const techo = k === "red" ? Math.max(102400, ...v) : 1; // la red no tiene máximo: se compara con lo más alto visto
            return v.map(x => x / techo);
        }
        function veloz(b: real): string { return b >= 1048576 ? n(b / 1048576, 1) + " MB/s" : b >= 1024 ? n(b / 1024, 0) + " KB/s" : "0"; }
        Component.onCompleted: Motor.terminado = ""
        Timer { interval: 1500; repeat: true; running: true; triggeredOnStart: true; onTriggered: Motor.pedir("medir", { detalle: true }) }
        Timer { id: olvidar; interval: 4000; onTriggered: todo.seguro = "" }
        Grid {
            columns: 2
            spacing: 12
            Repeater {
                model: [
                    { t: "Procesador", v: Math.round((Motor.sistema.cpu ?? 0) * 100) + "%", s: Motor.sistema.temp ? Math.round(Motor.sistema.temp) + "°" : "", k: "cpu", caliente: (Motor.sistema.temp ?? 0) > 80 },
                    { t: "Placa de video", v: Math.round((Motor.sistema.placa ?? 0) * 100) + "%", s: Motor.sistema.tempPlaca ? Math.round(Motor.sistema.tempPlaca) + "°" : "", k: "placa", caliente: (Motor.sistema.tempPlaca ?? 0) > 80 },
                    { t: "Memoria", v: todo.n(Motor.sistema.memoriaGB ?? 0, 1) + " GB", s: Math.round((Motor.sistema.memoria ?? 0) * 100) + "%", k: "memoria", caliente: (Motor.sistema.memoria ?? 0) > 0.85 },
                    { t: "Internet", v: "↓ " + todo.veloz(todo.d.baja ?? 0), s: "↑ " + todo.veloz(todo.d.sube ?? 0), k: "red", caliente: false }
                ]
                Rectangle {
                    id: caja
                    required property var modelData
                    width: 204; height: 92; radius: 14
                    color: Qt.alpha(Tema.superficie, 0.7)
                    clip: true
                    Grafico { anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 6 } height: 40; tinta: caja.modelData.caliente ? Tema.alerta : Tema.acento; valores: todo.serie(caja.modelData.k) }
                    Letra { x: 12; y: 9; text: caja.modelData.t; tamano: 12; color: Tema.tenue }
                    Letra { x: 12; y: 25; text: caja.modelData.v; fuerte: true; tamano: 15 }
                    Letra { anchors { right: parent.right; rightMargin: 12 } y: 9; text: caja.modelData.s; tamano: 13; color: caja.modelData.caliente ? Tema.alerta : Tema.segundo }
                }
            }
        }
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
        Boton { implicitHeight: 32; color: Qt.alpha(Tema.superficie, encima ? 1 : 0.7); onTocado: Motor.correr(["gnome-system-monitor"]); Letra { text: "Ver todos los procesos" } }
    }
}
