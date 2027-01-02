// SPDX-License-Identifier: GPL-3.0-only
// Salud y ejercicio. Qué quiere decir cada letra está en Catalogo.qml.
import QtQuick
import qs.servicios

QtObject {
    readonly property var cosas: ({
        agua: { c: "salud", n: "Vasos de agua", i: "weather-showers-scattered-symbolic", tarjeta: "Agua", tinta: true, dato: () => Piezas.deHoy("agua", "van", 0), op: [{ k: "vasos", n: "Vasos por día", l: [8, 4, 6, 10, 12] }, { k: "mide", n: "Cada vaso", l: [{ v: 250, t: "250 ml" }, { v: 200, t: "200 ml" }, { v: 330, t: "330 ml" }, { v: 500, t: "Medio litro" }] }] },
        habitos: { c: "salud", n: "Hacer todos los días", i: "task-due-symbolic", tarjeta: "Habitos", escribe: true, tinta: true },
        respirar: { c: "salud", n: "Respirar despacio", i: "weather-windy-symbolic", tarjeta: "Respirar", tinta: true, op: [{ k: "ritmo", n: "Ritmo", l: [{ v: "calma", t: "Para calmarse" }, { v: "caja", t: "Cuatro iguales" }, { v: "dormir", t: "Para dormir" }] }, { k: "minutos", n: "Cuánto dura", l: [{ v: 2, t: "2 minutos" }, { v: 1, t: "1 minuto" }, { v: 5, t: "5 minutos" }] }] },
        descanso: { c: "salud", n: "Descansar la vista", i: "view-reveal-symbolic", tarjeta: "Descanso", tinta: true, dato: () => Math.max(0, Recordatorios.cada - Recordatorios.llevo) + "'", op: [{ k: "cada", n: "Avisa cada", l: [{ v: 20, t: "20 minutos" }, { v: 30, t: "30 minutos" }, { v: 45, t: "45 minutos" }, { v: 60, t: "Una hora" }] }] },
        remedios: { c: "salud", n: "Remedios", i: "alarm-symbolic", tarjeta: "Remedios", escribe: true, tinta: true, dato: () => Recordatorios.remedios.filter(r => r.tomado !== Piezas.hoy).length || "" },
        intervalos: { c: "salud", n: "Ejercicio por vueltas", i: "media-playlist-repeat-symbolic", tarjeta: "Intervalos", tinta: true, op: [{ k: "trabajo", n: "Trabajo", l: [40, 20, 30, 45, 60].map(s => ({ v: s, t: s + " segundos" })) }, { k: "pausa", n: "Pausa", l: [20, 10, 15, 30, 60].map(s => ({ v: s, t: s + " segundos" })) }, { k: "vueltas", n: "Vueltas", l: [8, 4, 6, 10, 12, 20] }] }
    })
}
