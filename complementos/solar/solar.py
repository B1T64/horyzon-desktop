#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-only
# Si hay tormenta solar: corta las radios de onda corta y enciende auroras. Un día para atrás y otro para adelante.
import json
from datetime import datetime, timedelta, timezone

from complemento import correr, muestra

TORMENTA, TECHO = 5, 9  # el índice Kp va de 0 a 9
DIA = timedelta(days=1)


def dato(_, texto):
    ahora = datetime.now(timezone.utc)
    tramos = [(datetime.fromisoformat(t["time_tag"]).replace(tzinfo=timezone.utc), t["kp"]) for t in json.loads(texto)]
    actual = [kp for t, kp in tramos if t <= ahora][-1]
    viene = max((kp for t, kp in tramos if ahora < t <= ahora + DIA), default=actual)
    que = "hay tormenta" if actual >= TORMENTA else "se viene una tormenta" if viene >= TORMENTA else "todo tranquilo"
    return muestra(
        texto=f"Kp {actual:.0f}",
        color="tenue" if que == "todo tranquilo" else "alerta",
        ayuda=f"{que}. Ahora {actual:.0f}, y hasta {viene:.0f} en un día, de {TECHO}. Según NOAA",
        forma="barras",
        valores=[kp / TECHO * 100 for t, kp in tramos if abs(t - ahora) <= DIA],
    )


correr(dato)
