# SPDX-License-Identifier: GPL-3.0-only
# /// script
# dependencies = ["lizard==1.26.3"]
# ///
# Ninguna función nuestra con más de 15 caminos. También en la interfaz: lizard no conoce QML, pero lo que tiene de código se lee igual que
# TypeScript. De motor/ mira solo los archivos de Horyzon, que son los que llevan el encabezado SPDX.
import sys
from pathlib import Path

import lizard
from lizard_languages.typescript import TypeScriptReader

TypeScriptReader.ext.append("qml")
propios = [str(f) for f in Path("motor").rglob("*.rs") if "SPDX-License-Identifier" in f.read_text().partition("\n")[0]]
sys.exit(lizard.main(["lizard", "-C", "15", "-w", *sys.argv[1:], *propios]))
