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
        faltan: { c: "hora", n: "Cuánto falta para…", i: "calendar-today-symbolic", tarjeta: "Faltan" },
        avance: { c: "hora", n: "Cuánto va del día y del año", i: "content-loading-symbolic", tarjeta: "Avance" }
    })
}
