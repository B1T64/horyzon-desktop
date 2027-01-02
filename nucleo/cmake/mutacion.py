# SPDX-License-Identifier: GPL-3.0-only
# mutacion.py <mull-runner> <ctest> <carpeta> <repo> <donde> <tareas>: corre las pruebas de ctest con cada cambio y escribe resumen.md.
import json
import os
import pathlib
import re
import sqlite3
import subprocess
import sys
from collections import Counter, defaultdict

mull, ctest, carpeta, repo, donde, tareas = sys.argv[1:]
carpeta, repo = pathlib.Path(carpeta), pathlib.Path(repo).resolve()
base, antes, tmp = carpeta / "mutacion.sqlite", carpeta / "cache.sqlite", carpeta / "tmp"
for viejo in (base, antes):
    viejo.unlink(missing_ok=True)
tmp.mkdir(exist_ok=True)
# Siempre los mismos casos al azar: un cambio no puede notarse un día sí y otro no.
entorno = os.environ | {"RC_PARAMS": "seed=1", "TMPDIR": str(tmp), "XDG_RUNTIME_DIR": str(tmp), "LLVM_PROFILE_FILE": "/dev/null"}


def corridas():
    for p in json.loads(subprocess.check_output([ctest, "--test-dir", carpeta, "--show-only=json-v1"]))["tests"]:
        if p["name"].startswith("repaso-"):
            yield p["name"], p["command"]
        elif p["name"] == "pruebas": # caso por caso: Mull prueba con cada uno solo los cambios que ese caso recorre, y tarda mucho menos
            for caso in subprocess.check_output([*p["command"], "--list-tests", "--verbosity", "quiet"], text=True, env=entorno).splitlines():
                yield caso, [*p["command"], re.sub(r'([\\,\[\]"*~])', r"\\\1", caso)]


# Un caso que no corre nada del motor: Mull se queda sin saber qué recorre y los prueba todos. Que no note nada no dice nada.
AJENO = "shows no executed code"
ajenos = set()
# Los repasos van al final: son los más lentos, y lo que ya notó una prueba no se vuelve a probar.
for nombre, (programa, *datos) in sorted(corridas(), key=lambda c: c[0].startswith("repaso-")):
    r = subprocess.run([mull, "--workers", tareas, "--timeout", "120000", "--minimum-timeout", "5000", "--allow-surviving", "--include-not-covered", "--no-output",
                        "--cache-path", antes, "--reporters", "SQLite", "--report-dir", carpeta, "--report-name", "mutacion", "--test-id", nombre, programa, *datos],
                       env=entorno, text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    if r.returncode:
        sys.exit(f"Mull falló con {nombre}:\n{r.stdout[-4000:]}")
    if AJENO in r.stdout:
        ajenos.add(nombre)
    print("bien ", nombre, flush=True)

# Un cambio se prueba con varios programas: alcanza con que lo note uno. Los números son los ExecutionStatus de Mull.
PASO, SIN_CORRER, NO_SE_RECORRE = 2, 6, 8
filas = sqlite3.connect(base).execute("""select filename, line_number, column_number, mutator, mutation_replacement, execution_status, test_id from mutant""")
cambios = defaultdict(set)
for archivo, fila, columna, tipo, por, estado, prueba in filas:
    cambios[pathlib.Path(archivo).resolve().relative_to(repo), fila, columna, tipo, por].add(NO_SE_RECORRE if estado == PASO and prueba in ajenos else estado)


def como(estados):
    if estados - {PASO, SIN_CORRER, NO_SE_RECORRE}:
        return "notado"
    return "no notado" if PASO in estados else "sin recorrer"


cuentas = defaultdict(Counter)
for cambio, estados in cambios.items():
    cuentas[cambio[0]][como(estados)] += 1


def renglon(nombre, c):
    todos, recorridos = c.total(), c["notado"] + c["no notado"]
    return f"| {nombre} | {100 * c['notado'] / max(1, todos):.0f} % | {100 * c['notado'] / max(1, recorridos):.0f} % | {c['notado']} | {c['no notado']} | {c['sin recorrer']} |"


total = sum(cuentas.values(), Counter())
# Si ninguna prueba usa nada de un archivo, no entra al programa y Mull ni lo ve.
afuera = [a for a in sorted((repo / "nucleo/src").rglob("*.cpp")) if re.search(donde, str(a)) and a.relative_to(repo) not in cuentas]
lineas = ["# Mutation testing", "", "Cuántos cambios a propósito en el código nota alguna prueba de ctest.", "",
          "| Archivo | Puntaje | Solo de lo que se recorre | Notados | No notados | Sin recorrer |", "|---|---|---|---|---|---|",
          renglon("**Total**", total), *(renglon(f"`{a}`", c) for a, c in sorted(cuentas.items())), ""]
if afuera:
    lineas += ["**Sin medir**, porque ninguna prueba de ctest los usa: " + ", ".join(f"`{a.relative_to(repo)}`" for a in afuera) + ".", ""]
for titulo, cual in (("Los que ninguna prueba notó", "no notado"), ("Los que ninguna prueba recorre", "sin recorrer")):
    lineas += [f"## {titulo}", ""]
    for (archivo, fila, columna, tipo, por), estados in sorted(cambios.items()):
        if como(estados) == cual:
            codigo = (repo / archivo).read_text().splitlines()[fila - 1].strip()
            lineas.append(f"- `{archivo}:{fila}:{columna}` {tipo.removeprefix('cxx_')} → `{por}`: `` {codigo[:160]} ``")
    lineas.append("")
(carpeta / "resumen.md").write_text("\n".join(lineas))
print("\n".join(lineas[:lineas.index("## Los que ninguna prueba notó")]))
if not total:
    sys.exit("Mull no encontró nada para cambiar: revisá HORYZON_MUTAR_DONDE")
