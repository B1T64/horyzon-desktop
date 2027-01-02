// SPDX-License-Identifier: GPL-3.0-only
import QtQuick
import Quickshell.Io
import qs.componentes
import qs.servicios

Letra {
    id: raiz
    color: Tema.tenue
    tamano: Tema.letraChica
    function mirar(): void { archivo.reload(); const m = Math.floor(parseFloat(archivo.text()) / 60), h = Math.floor(m / 60), d = Math.floor(h / 24); text = "Prendida hace " + (d ? d + " d " + h % 24 + " h" : h ? h + " h " + m % 60 + " min" : m + " min"); }
    FileView { id: archivo; path: "/proc/uptime"; blockLoading: true }
    Timer { interval: 60 * 1000 /* lo dice en minutos */; repeat: true; running: !Motor.completa; triggeredOnStart: true; onTriggered: raiz.mirar() }
}
