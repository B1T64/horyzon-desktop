// SPDX-License-Identifier: GPL-3.0-only
// Salud y ejercicio. Qué quiere decir cada letra está en Catalogo.qml.
import QtQuick
import qs.servicios

QtObject {
    readonly property var cosas: ({
        agua: { c: "salud", n: "Vasos de agua", i: "weather-showers-scattered-symbolic", tarjeta: "Agua", tinta: true, dato: () => Piezas.deHoy("agua", "van", 0), op: [{ k: "vasos", n: "Vasos por día", l: [8, 4, 6, 10, 12] }, { k: "mide", n: "Cada vaso", l: [{ v: 250, t: "250 ml" }, { v: 200, t: "200 ml" }, { v: 330, t: "330 ml" }, { v: 500, t: "Medio litro" }] }] },
        habitos: { c: "salud", n: "Hacer todos los días", i: "task-due-symbolic", tarjeta: "Habitos", escribe: true, tinta: true }
    })
}
