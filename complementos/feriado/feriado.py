#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-only
# Cuánto falta para el próximo feriado. Un clic cambia entre los días y la fecha. Para otro país: AR en pieza.json y la hora de acá.
import json
from datetime import date, datetime, timedelta, timezone

from complemento import correr, muestra

ICONO = "x-office-calendar-symbolic"
HORA = timezone(timedelta(hours=-3))  # encerrada no ve la zona horaria de la PC
DIAS = "lunes martes miércoles jueves viernes sábado domingo".split()
MESES = "enero febrero marzo abril mayo junio julio agosto septiembre octubre noviembre diciembre".split()
feriados = []
ve_fecha = False


def mostrar():
    hoy = datetime.now(HORA).date()
    proximo = min((f for f in feriados if f[0] >= hoy), default=None)  # la lista no viene en orden
    if not proximo:
        return muestra(ICONO, "—", "tenue", "sin datos todavía")
    cuando, nombre = proximo
    faltan = (cuando - hoy).days
    texto = f"{cuando.day}/{cuando.month}" if ve_fecha else {0: "hoy", 1: "mañana"}.get(faltan, f"{faltan} días")
    ayuda = f"{nombre}, {DIAS[cuando.weekday()]} {cuando.day} de {MESES[cuando.month - 1]}. No cuenta los puentes turísticos"
    return muestra(ICONO, texto, "acento" if faltan < 2 else "texto", ayuda)


def dato(_, texto):
    feriados[:] = [(date.fromisoformat(f["date"]), f["localName"]) for f in json.loads(texto)]
    return mostrar()


def clic(_):
    global ve_fecha
    ve_fecha = not ve_fecha
    return mostrar()


correr(dato, clic, rato=mostrar)
