# SPDX-License-Identifier: GPL-3.0-only
# Entre el motor y la interfaz: la pantalla de mentira tiene una sola resolución, y con esto se ven los ajustes como con dos monitores de verdad.
import json, os, sys

def tamano(ancho, alto, *hz): return {"ancho": ancho, "alto": alto, "escalas": [1, 1.25, 1.5, 1.75, 2], "veces": [{"mhz": h * 1000, "hz": h} for h in hz]}

grande = [tamano(2560, 1440, 144, 120, 60), tamano(1920, 1080, 144, 120, 75, 60, 50), *(tamano(a, b, 75, 60) for a, b in ((1680, 1050), (1600, 900), (1440, 900), (1280, 1024), (1280, 720), (1024, 768)))]
falsas = [{"id": "a", "titulo": "Monitor grande", "aMano": False, "ancho": 1920, "alto": 1080, "mhz": 75000, "escala": 1, "tamanos": grande},
          {"id": "b", "titulo": "Monitor chico", "aMano": False, "ancho": 1280, "alto": 1024, "mhz": 60000, "escala": 1.25, "tamanos": [tamano(1280, 1024, 60)]}]
for linea in sys.stdin:
    if '"tipo":"pantallas"' in linea and os.path.exists(sys.argv[1]): linea = json.dumps({"tipo": "pantallas", "lista": falsas}) + "\n"
    sys.stdout.write(linea); sys.stdout.flush()
