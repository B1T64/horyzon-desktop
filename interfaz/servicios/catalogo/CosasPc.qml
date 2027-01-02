// SPDX-License-Identifier: GPL-3.0-only
// La PC. Qué quiere decir cada letra está en Catalogo.qml.
import QtQuick
import qs.servicios
import qs.servicios.equipo

QtObject {
    readonly property var cosas: ({
        sistema: { c: "pc", n: "Cómo está la PC", i: "utilities-system-monitor-symbolic", barra: "BarraSistema", panel: "sistema", partes: ["procesador", "placa", "memoria", "internet", "gasta"] },
        procesador: { c: "pc", n: "Procesador", i: "computer-chip-symbolic", tarjeta: "Medidor", p: { que: "cpu" }, dato: () => Catalogo.pc(Motor.sistema.cpu) },
        placa: { c: "pc", n: "Placa de video", i: "video-display-symbolic", tarjeta: "Medidor", p: { que: "placa" }, dato: () => Catalogo.pc(Motor.sistema.placa) },
        memoria: { c: "pc", n: "Memoria", i: "media-flash-symbolic", tarjeta: "Medidor", p: { que: "memoria" }, dato: () => Catalogo.pc(Motor.sistema.memoria) },
        internet: { c: "pc", n: "Velocidad de internet", i: "network-transmit-receive-symbolic", tarjeta: "Medidor", p: { que: "red" }, mide: true, dato: () => "↓ " + Catalogo.veloz(Motor.detalle.baja ?? 0) },
        temperatura: { c: "pc", n: "Temperatura", i: "weather-clear-symbolic", tarjeta: "Temperaturas", dato: () => Catalogo.grados(Math.max(Motor.sistema.temp ?? 0, Motor.sistema.tempPlaca ?? 0)) },
        gasta: { c: "pc", n: "Lo que más gasta", i: "view-list-symbolic", tarjeta: "Gasta", mide: true },
        disco: { c: "pc", n: "Espacio en el disco", i: "drive-harddisk-symbolic", tarjeta: "Lugar", dato: () => Disco.total ? Disco.gb(Disco.libre) : "" },
        prendida: { c: "pc", n: "Hace cuánto está prendida", i: "computer-symbolic", tarjeta: "Prendida" },
        usb: { c: "pc", n: "Memorias USB", i: "drive-removable-media-symbolic", tarjeta: "Memorias" },
        bateria: { c: "pc", n: "Batería", i: "battery-good-symbolic", si: () => Bateria.hay, barra: "BarraBateria", tarjeta: "Carga" }
    })
}
