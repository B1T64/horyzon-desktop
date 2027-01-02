# SPDX-License-Identifier: GPL-3.0-only
# /// script
# dependencies = ["lizard==1.26.3"]
# ///
# Ninguna función con más de 15 caminos, tampoco en la interfaz: lizard no conoce QML, pero lo que tiene de código se lee igual que TypeScript.
import sys

import lizard
from lizard_languages.typescript import TypeScriptReader

TypeScriptReader.ext.append("qml")
sys.exit(lizard.main(["lizard", "-C", "15", "-w", *sys.argv[1:]]))
