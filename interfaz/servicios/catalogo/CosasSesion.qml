// SPDX-License-Identifier: GPL-3.0-only
// Apagar y salir. Qué quiere decir cada letra está en Catalogo.qml.
import QtQuick
import Quickshell
import qs.servicios

QtObject {
    readonly property var cosas: ({
        sesion: { c: "sesion", n: "Menú de apagado", i: "system-shutdown-symbolic", panel: "sesion", partes: ["bloquear", "suspender", "salir", "reiniciar", "apagar"] },
        bloquear: { c: "sesion", n: "Bloquear", i: "system-lock-screen-symbolic", f: () => { Motor.bloqueado = true; } },
        suspender: { c: "sesion", n: "Suspender", i: "weather-clear-night-symbolic", pregunta: true, f: () => Motor.suspender() },
        salir: { c: "sesion", n: "Cerrar sesión", i: "system-log-out-symbolic", pregunta: true, f: () => Motor.pedir("salir") },
        reiniciar: { c: "sesion", n: "Reiniciar", i: "system-reboot-symbolic", pregunta: true, f: () => Quickshell.execDetached(["systemctl", "reboot"]) },
        apagar: { c: "sesion", n: "Apagar", i: "system-shutdown-symbolic", pregunta: true, f: () => Quickshell.execDetached(["systemctl", "poweroff"]) }
    })
}
