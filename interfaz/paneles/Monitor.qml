// SPDX-License-Identifier: GPL-3.0-only
// Qué está gastando la PC, y cómo cortarlo. IDEA de Astra Monitor, TopHat, Vitals, NetSpeed y Force Quit (GNOME) y del monitor de Plasma.
import QtQuick
import qs.componentes
import qs.servicios

Panel {
    nombre: "sistema"
    ancho: 460
    lado: Qt.AlignRight
    Column {
        padding: 20
        spacing: 14
        // Más seguido que lo común mientras lo mirás.
        Timer { interval: 1500; repeat: true; running: true; triggeredOnStart: true; onTriggered: Motor.pedir("medir", { detalle: true }) }
        Grid {
            columns: 2
            spacing: 12
            Repeater { model: ["procesador", "placa", "memoria", "internet"]; Pieza { required property string modelData; pid: modelData; donde: "menu" } }
        }
        Pieza { pid: "gasta"; donde: "menu" }
        Boton { implicitHeight: 32; color: Qt.alpha(Tema.superficie, encima ? 1 : 0.7); onTocado: Motor.correr(["gnome-system-monitor"]); Letra { text: "Ver todos los procesos" } }
    }
}
