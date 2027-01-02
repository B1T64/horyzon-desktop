#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-only
# Cuánto paga cada banco por un plazo fijo a 30 días a quien no es cliente, del que más paga al que menos.
import json
import re

from complemento import muestra, recorrer

ICONO = "money-symbolic"


def nombre(banco):  # "BANCO DE COMERCIO S.A." -> "Banco de Comercio"
    sin = re.sub(r"\s+(S\.A\.(U\.)?|SOCIEDAD ANONIMA|COMPAÑ?[IÍ]A FINANCIERA.*)$", "", banco, flags=re.I)
    return re.sub(r"\b(De|Del|La|Y)\b", lambda m: m[0].lower(), sin.title())


def leer(_, texto):
    return sorted((b for b in json.loads(texto) if b["tnaNoClientes"]), key=lambda b: -b["tnaNoClientes"])


def ver(b):
    return muestra(ICONO, f"{b['tnaNoClientes'] * 100:.4g}%".replace(".", ","), ayuda=f"{nombre(b['entidad'])}, por año, a 30 días y sin ser cliente. Según ArgentinaDatos y el Banco Central")


recorrer(leer, ver, muestra(ICONO, "—", "tenue", "sin datos todavía"))
