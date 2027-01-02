#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-only
# Avisa si se cae Discord, Epic, GitHub o Claude. Sirve cualquier página de estado de Statuspage: se cambian en pieza.json.
import json

from complemento import correr, muestra

ESTADOS = {"none": "anda", "maintenance": "en mantenimiento", "minor": "con problemas", "major": "caído en parte", "critical": "caído"}
servicios = {}


def dato(direccion, texto):
    j = json.loads(texto)
    servicios[direccion] = (j["page"]["name"], j["status"]["indicator"])
    mal = [n for _, (n, e) in sorted(servicios.items()) if e not in ("none", "maintenance")]
    grave = any(e in ("major", "critical") for _, e in servicios.values())
    ayuda = ", ".join(f"{n}: {ESTADOS.get(e, 'no se sabe')}" for _, (n, e) in sorted(servicios.items()))
    return muestra("dialog-warning-symbolic" if mal else "network-server-symbolic", ", ".join(mal), "alerta" if grave else "texto" if mal else "tenue", ayuda)


correr(dato)
