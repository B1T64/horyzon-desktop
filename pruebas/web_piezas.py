# SPDX-License-Identifier: GPL-3.0-only
"""Lo que contestarían los sitios que miran las piezas de ejemplo, siempre igual salvo las fechas. web_piezas.py <carpeta>"""
import json
import math
import sys
from datetime import UTC, datetime, timedelta, timezone
from pathlib import Path

web = Path(sys.argv[1])
ahora = datetime.now(UTC)
hoy = ahora.astimezone(timezone(timedelta(hours=-3))).date()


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
poner("earthquakes/feed/v1.0/summary/2.5_day.geojson", {"features": [
    {"properties": {"mag": m, "place": p, "time": (ahora - timedelta(hours=h)).timestamp() * 1000}, "geometry": {"coordinates": [x, y, 10]}}
    for m, p, h, x, y in ((4.5, "9 km NNW of Coihueco, Chile", 5, -71.8, -36.6), (6.2, "31 km SE of San Juan, Argentina", 2, -68.3, -31.7), (7, "Japan", 1, 137, 33), (None, "Sin medir, Chile", 1, -71, -33))]})
# Las ofertas y el precio de un juego salen de la misma dirección; cambia solo lo de después del "?".
poner("api/1.0/deals", [{"title": t, "salePrice": v, "normalPrice": n, "savings": s, "metacriticScore": "90", "isOnSale": "1"}
                        for t, v, n, s in (("Poca rebaja", "8.99", "9.99", "10.01"), ("Mucha rebaja", "1.99", "9.99", "80.08"))])
(web / "2.3.0/launches/upcoming").mkdir(parents=True)
(web / "2.3.0/launches/upcoming/index.html").write_text(json.dumps({"results": [
    {"net": (ahora + d).strftime("%Y-%m-%dT%H:%M:%SZ"), "name": n, "status": {"id": e}}
    for d, n, e in ((timedelta(hours=-1), "Ya salió | Uno", 3), (timedelta(hours=5, minutes=30), "Falcon 9 | Satélites", 8), (timedelta(days=4), "Otro | Tres", 1))]}))
poner("v1/forecast", {"utc_offset_seconds": -10800, "hourly": {"time": [f"{hoy + timedelta(h // 24)}T{h % 24:02}:00" for h in range(48)], "uv_index": [8.6] * 48}})
poner("wp-json/wp/v2/posts", [{"title": {"rendered": t}} for t in ("Un titular &#8220;largo&#8221; con <i>letras</i> inclinadas y mucho más", "Otro")])
poner("v1/finanzas/tasas/plazoFijo", [{"entidad": e, "tnaNoClientes": t} for e, t in (("BANCO DE LA PRUEBA S.A.", 0.21), ("SOLO CLIENTES", 0), ("BANCO DE COMERCIO S.A.", 0.2425))])
poner("products/noaa-planetary-k-index-forecast.json", [{"time_tag": f"{ahora + timedelta(hours=3 * i):%Y-%m-%dT%H:%M:%S}", "kp": 6.33 if i == 4 else 2} for i in range(-20, 20)])
for s, estado in (("Discord", "major"), ("GitHub", "none")):
    poner(f"{s}.json", {"page": {"name": s}, "status": {"indicator": estado}})
