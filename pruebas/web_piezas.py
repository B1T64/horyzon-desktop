# SPDX-License-Identifier: GPL-3.0-only
"""Lo que contestarían los sitios que miran las piezas de ejemplo, siempre igual salvo las fechas. web_piezas.py <carpeta>"""
import json
import math
import sys
from datetime import datetime, timedelta, timezone
from pathlib import Path

web = Path(sys.argv[1])
hoy = datetime.now(timezone(timedelta(hours=-3))).date()


def poner(ruta, que):
    (web / ruta).parent.mkdir(parents=True, exist_ok=True)
    (web / ruta).write_text(json.dumps(que))


def juego(titulo, vale, donde, hasta="N/A"):
    return {"title": titulo, "worth": vale, "platforms": donde, "end_date": hasta}


# Desordenados y con uno que ya pasó, como vienen de verdad.
poner("api/v3/NextPublicHolidays/AR", [{"date": str(hoy + timedelta(d)), "localName": n} for d, n in ((-1, "El de ayer"), (40, "Otro"), (5, "Carnaval"))])
poner("api/filter", [juego("Barato (Epic Games) Giveaway", "$1.79", "PC, Epic Games Store"), juego("Solo celular (Mobile) Giveaway", "$99.99", "Epic Games Store, iOS"),
                     juego("Un juego con un nombre larguísimo (Steam) Giveaway", "$29.99", "PC, Steam", "2027-01-07 23:59:00"), juego("Sin precio Giveaway", "N/A", "PC, Steam")])
poner("api/v3/coins/bitcoin/market_chart", {"prices": [[i, 47000 + 1500 * math.sin(i / 20)] for i in range(169)]})
for s, estado in (("Discord", "major"), ("GitHub", "none")):
    poner(f"{s}.json", {"page": {"name": s}, "status": {"indicator": estado}})
