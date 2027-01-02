// SPDX-License-Identifier: GPL-3.0-only
// Prender y apagar. Qué quiere decir cada letra está en Catalogo.qml.
import QtQuick
import Quickshell.Services.UPower
import qs.servicios
import qs.servicios.equipo

QtObject {
    readonly property var cosas: ({
        red: { c: "llaves", n: "Red", i: "network-wired-symbolic", icono: () => Catalogo.cable ? "network-wired-symbolic" : Catalogo.redWifi ? "network-wireless-symbolic" : "network-offline-symbolic", t: () => Catalogo.cable ? "Cable" : Catalogo.redWifi?.name ?? (Catalogo.wifi ? "Wifi" : "Red"), d: () => Catalogo.cable || Catalogo.redWifi ? (Catalogo.sinInternet ? "Sin internet" : "Conectado") : "Sin conexión", on: () => Catalogo.cable !== null || Catalogo.redWifi !== null, f: () => { Motor.panel = "control"; } },
        bluetooth: { c: "llaves", n: "Bluetooth", i: "bluetooth-active-symbolic", si: () => Catalogo.azul !== null, icono: () => Catalogo.azul?.enabled ? "bluetooth-active-symbolic" : "bluetooth-disabled-symbolic", d: () => !Catalogo.azul?.enabled ? "Apagado" : Catalogo.azules === 1 ? "1 conectado" : Catalogo.azules ? Catalogo.azules + " conectados" : "Prendido", on: () => Catalogo.azul?.enabled ?? false, f: () => { if (Catalogo.azul) Catalogo.azul.enabled = !Catalogo.azul.enabled; } },
        nomolestar: { c: "llaves", n: "No molestar", i: "notifications-disabled-symbolic", d: () => Motor.juego ? "Automático: estás jugando" : Avisos.noMolestar ? "Se guardan sin avisar" : "", on: () => Avisos.noMolestar || Motor.juego, f: () => { Avisos.noMolestar = !Avisos.noMolestar; } },
        luz: { c: "llaves", n: "Luz nocturna", i: "night-light-symbolic", d: () => !Noche.sirve ? "Esta pantalla no deja" : Noche.modo === "horario" ? "De " + Noche.desde + " a " + Noche.hasta + " h" : "", puede: () => Noche.sirve, on: () => Noche.activa, f: () => Noche.alternar() },
        cafe: { c: "llaves", n: "No apagar", i: "preferences-desktop-screensaver-symbolic", d: () => Motor.cafe || Motor.juego ? "La pantalla queda prendida" : "", on: () => Motor.cafe || Motor.juego, f: () => { Motor.cafe = !Motor.cafe; } },
        energia: { c: "llaves", n: "Energía", i: "power-profile-balanced-symbolic",
            icono: () => Catalogo.energia === PowerProfile.Performance ? "power-profile-performance-symbolic" : Catalogo.energia === PowerProfile.PowerSaver ? "power-profile-power-saver-symbolic" : "power-profile-balanced-symbolic",
            t: () => Catalogo.energia === PowerProfile.Performance ? "Rendimiento" : Catalogo.energia === PowerProfile.PowerSaver ? "Ahorro" : "Equilibrado", d: () => "Tocá para cambiar", on: () => Catalogo.energia !== PowerProfile.Balanced,
            f: () => { PowerProfiles.profile = Catalogo.energia === PowerProfile.PowerSaver ? PowerProfile.Balanced : Catalogo.energia === PowerProfile.Balanced && PowerProfiles.hasPerformanceProfile ? PowerProfile.Performance : PowerProfile.PowerSaver; } },
        achicar: { c: "llaves", n: "Que entren todas", i: "view-fullscreen-symbolic", d: () => "Achica las ventanas", ajuste: "achicar", viene: true },
        dockfijo: { c: "llaves", n: "Dock siempre a la vista", i: "go-bottom-symbolic", ajuste: "dockSiempre", viene: false },
        rayas: { c: "llaves", n: "Dibujar el sonido", i: "media-eq-symbolic", ajuste: "rayas", viene: true },
        reabrirsolo: { c: "llaves", n: "Reabrir todo al entrar", i: "document-open-recent-symbolic", ajuste: "reabrir", viene: false },
        colores: { c: "llaves", n: "Colores del fondo", i: "applications-graphics-symbolic", ajuste: "coloresDelFondo", viene: false }
    })
}
