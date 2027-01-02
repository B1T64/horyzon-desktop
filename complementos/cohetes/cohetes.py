#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-only
# Cuánto falta para que despegue el próximo cohete.
import json
from datetime import datetime, timedelta, timezone

from complemento import correr, muestra

ICONO = "go-up-symbolic"
HORA = timezone(timedelta(hours=-3))  # encerrada no ve la zona horaria de la PC
DIAS = "lunes martes miércoles jueves viernes sábado domingo".split()
CONFIRMADO = 1
cohetes = []


def falta(t):
    if t >= timedelta(days=1):
        return f"{t.days} día{'s' if t.days > 1 else ''}"
    horas, minutos = divmod(int(t.total_seconds()) // 60, 60)
    return f"{horas} h" if horas else f"{minutos} min"


def mostrar():
    ahora = datetime.now(HORA)
    proximo = min((c for c in cohetes if c[0] > ahora), default=None)
    if not proximo:
        return muestra(ICONO, "—", "tenue", "sin datos todavía")
    cuando, nombre, estado = proximo
    firme = "" if estado == CONFIRMADO else ", sin confirmar"
    return muestra(ICONO, f"cohete en {falta(cuando - ahora)}", ayuda=f"{nombre}, {DIAS[cuando.weekday()]} {cuando.day} a las {cuando:%H:%M}{firme}. Según The Space Devs")


def dato(_, texto):
    cohetes[:] = [(datetime.fromisoformat(c["net"]).astimezone(HORA), c["name"].replace(" | ", ", "), c["status"]["id"]) for c in json.loads(texto)["results"]]
    return mostrar()


correr(dato, rato=mostrar)
