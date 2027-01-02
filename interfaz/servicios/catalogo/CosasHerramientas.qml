// SPDX-License-Identifier: GPL-3.0-only
// Herramientas. Qué quiere decir cada letra está en Catalogo.qml.
import QtQuick
import qs.servicios
import qs.servicios.equipo

QtObject {
    readonly property var cosas: ({
        buscador: { c: "herramientas", n: "Buscar", i: "system-search-symbolic", panel: "buscador" },
        copiado: { c: "herramientas", n: "Portapapeles", i: "edit-paste-symbolic", panel: "copiado" },
        captura: { c: "herramientas", n: "Captura", i: "camera-photo-symbolic", f: () => Catalogo.capturar("foto") },
        copiartexto: { c: "herramientas", n: "Copiar texto", i: "scanner-symbolic", f: () => Catalogo.capturar("texto") },
        copiarcolor: { c: "herramientas", n: "Copiar color", i: "color-select-symbolic", f: () => Catalogo.capturar("color") },
        grabar: { c: "herramientas", n: "Grabar", i: "media-record-symbolic", t: () => Grabadora.grabando ? "Parar" : "Grabar", activa: () => Grabadora.grabando, f: () => { Motor.panel = ""; if (Grabadora.grabando) Grabadora.alternar(); else Catalogo.capturar("video"); } },
        atajos: { c: "herramientas", n: "Atajos", i: "input-keyboard-symbolic", panel: "atajos" },
        ajustes: { c: "herramientas", n: "Ajustes", i: "emblem-system-symbolic", panel: "ajustes" },
        editar: { c: "herramientas", n: "Editar el escritorio", i: "document-edit-symbolic", f: () => { Motor.panel = "editar"; } },
        otrofondo: { c: "herramientas", n: "Otro fondo", i: "preferences-desktop-wallpaper-symbolic", f: () => Fondos.otro() },
        procesos: { c: "herramientas", n: "Todos los procesos", i: "org.gnome.SystemMonitor-symbolic", f: () => Motor.correr(["gnome-system-monitor"]) },
        dolar: { c: "herramientas", n: "Dólar", i: "money-symbolic", tarjeta: "Dolar", dato: () => Moneda.blue ? "$" + Moneda.escribir(Moneda.blue.venta) : "" }
    })
}
