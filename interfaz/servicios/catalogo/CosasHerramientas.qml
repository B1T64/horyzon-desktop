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
        dolar: { c: "herramientas", n: "Dólar", i: "money-symbolic", tarjeta: "Dolar", dato: () => Moneda.blue ? "$" + Moneda.escribir(Moneda.blue.venta) : "" },
        calculadora: { c: "herramientas", n: "Calculadora", i: "accessories-calculator-symbolic", tarjeta: "Calculadora", escribe: true, tinta: true },
        conversor: { c: "herramientas", n: "Pasar medidas", i: "object-flip-horizontal-symbolic", tarjeta: "Conversor", escribe: true, tinta: true },
        dividir: { c: "herramientas", n: "Dividir la cuenta", i: "system-users-symbolic", tarjeta: "Dividir", escribe: true, tinta: true, op: [{ k: "propina", n: "Propina de siempre", l: [{ v: 10, t: "10%" }, { v: 0, t: "Sin propina" }, { v: 5, t: "5%" }, { v: 15, t: "15%" }, { v: 20, t: "20%" }] }] },
        contador: { c: "herramientas", n: "Contador", i: "value-increase-symbolic", tarjeta: "Contador", escribe: true, varias: true, tinta: true, op: [{ k: "paso", n: "De a cuánto", l: [1, 2, 5, 10, 15, 100] }] },
        clave: { c: "herramientas", n: "Contraseña nueva", i: "dialog-password-symbolic", tarjeta: "Clave", tinta: true, op: [{ k: "largo", n: "Largo", l: [16, 12, 20, 24, 32] }, { k: "signos", n: "Signos", l: [{ v: "si", t: "Con signos" }, { v: "no", t: "Solo letras y números" }] }] },
        dados: { c: "herramientas", n: "Dados", i: "view-app-grid-symbolic", tarjeta: "Dados", tinta: true, op: [{ k: "cuantos", n: "Cuántos", l: [2, 1, 3, 4, 5] }, { k: "caras", n: "Caras", l: [6, 4, 8, 10, 12, 20] }] },
        moneda: { c: "herramientas", n: "Cara o ceca", i: "media-record-symbolic", tarjeta: "CaraCeca", tinta: true },
        sorteo: { c: "herramientas", n: "Sortear nombres", i: "media-playlist-shuffle-symbolic", tarjeta: "Sorteo", escribe: true, tinta: true, op: [{ k: "hace", n: "Qué hace", l: [{ v: 1, t: "Elige a uno" }, { v: 2, t: "Arma 2 equipos" }, { v: 3, t: "Arma 3 equipos" }, { v: 4, t: "Arma 4 equipos" }] }] }
    })
}
