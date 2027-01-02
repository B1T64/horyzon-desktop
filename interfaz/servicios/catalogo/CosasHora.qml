// SPDX-License-Identifier: GPL-3.0-only
// Hora y clima. Qué quiere decir cada letra está en Catalogo.qml.
import QtQuick
import qs.servicios
import qs.servicios.equipo

QtObject {
    readonly property var cosas: ({
        hora: { c: "hora", n: "Hora y clima", i: "clock-symbolic", barra: "BarraHora", panel: "avisos", partes: ["calendario", "clima", "cuenta", "avisos"] },
        relojgrande: { c: "hora", n: "Reloj grande", i: "clock-alt-symbolic", tarjeta: "RelojGrande", sinVidrio: true },
        relojagujas: { c: "hora", n: "Reloj de agujas", i: "clock-app-symbolic", tarjeta: "RelojAgujas", sinVidrio: true },
        calendario: { c: "hora", n: "Calendario", i: "x-office-calendar-symbolic", tarjeta: "Almanaque" },
        clima: { c: "hora", n: "Clima de la semana", i: "weather-few-clouds-symbolic", tarjeta: "Pronostico", icono: () => (Clima.ahora?.icono ?? "weather-few-clouds") + "-symbolic", dato: () => Clima.ahora ? Clima.ahora.t + "°" : "" },
        cuenta: { c: "hora", n: "Cuenta regresiva", i: "alarm-symbolic", tarjeta: "Regresiva", dato: () => Cuenta.falta > 0 ? Cuenta.texto : "" },
        cronometro: { c: "hora", n: "Cronómetro", i: "hourglass-symbolic", tarjeta: "Cronometro", dato: () => Cronos.va ? Cronos.texto : "" },
        faltan: { c: "hora", n: "Cuánto falta para…", i: "calendar-today-symbolic", tarjeta: "Faltan", escribe: true },
        avance: { c: "hora", n: "Cuánto va del día y del año", i: "content-loading-symbolic", tarjeta: "Avance" },
        relojmundo: { c: "hora", n: "La hora en otras ciudades", i: "web-browser-symbolic", tarjeta: "RelojMundo", escribe: true, tinta: true, op: [{ k: "formato", n: "Hora", l: [{ v: "24", t: "18:30" }, { v: "12", t: "6:30 pm" }] }, { k: "detalle", n: "Diferencia", l: [{ v: "si", t: "Se ve" }, { v: "no", t: "No se ve" }] }] },
        relojletras: { c: "hora", n: "La hora en palabras", i: "format-text-bold-symbolic", tarjeta: "RelojLetras", tinta: true, op: [{ k: "forma", n: "Forma", l: [{ v: "cuadro", t: "Cuadro de letras" }, { v: "frase", t: "Una frase" }] }] },
        sol: { c: "hora", n: "El sol de hoy", i: "daytime-sunrise-symbolic", tarjeta: "Sol", tinta: true, op: [{ k: "largo", n: "Cuánta luz hay", l: [{ v: "si", t: "Se ve" }, { v: "no", t: "No se ve" }] }] },
        luna: { c: "hora", n: "La luna", i: "weather-clear-night-symbolic", tarjeta: "Luna", op: [{ k: "desde", n: "Cómo se ve", l: [{ v: "", t: "Según dónde estés" }, { v: "sur", t: "Desde el sur" }, { v: "norte", t: "Desde el norte" }] }, { k: "fechas", n: "Próximas fechas", l: [{ v: "si", t: "Se ven" }, { v: "no", t: "No se ven" }] }] }
    })
}
