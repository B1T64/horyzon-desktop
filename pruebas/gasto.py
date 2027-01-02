# SPDX-License-Identifier: GPL-3.0-only
"""Cuánto gasta el escritorio: cuántas veces por segundo despierta al procesador, milisegundos de procesador y memoria propia.
Uso: gasto.py <carpeta> <socket del motor> <interfaz> <motor> <niri> <abrir el catálogo> <ms hasta la barra>. Dice "bien" o "MAL" por cada tope.
Los despertares no dependen de lo rápida que sea la PC: por eso son el tope principal. Cada tope es lo medido más un margen; si algo lo pasa
a propósito, se sube acá y se dice por qué en el commit."""
import json
import pathlib
import re
import socket
import subprocess
import sys
import time

SEGUNDOS = 9  # lo que dura cada medición larga
SEGUNDOS_PIEZA = 6
VENTANA = 3  # la barra mide la PC cada tres
DE_A = 16  # piezas que se miden juntas; si se pasan, de a la mitad
ASENTARSE = 3  # lo que tarda en terminar de dibujarse lo recién puesto
# Despertares por segundo de la interfaz y el motor juntos. Dibujar un cuadro son unos diez; una animación que no para, más de quinientos.
TOPE_QUIETO = 40
TOPE_PANEL = 45  # sin placa de video avisa y no da rojo: abrirlo por primera vez es puro dibujo, y en una máquina cargada tarda en calmarse
TOPE_JUNTAS = 180  # lo que pueden sumar varias piezas
TOPE_PIEZA = 50  # y una sola
TOPE_BARRA = 3000  # ms desde que se abre la interfaz hasta que se ve la barra. Depende de la máquina: avisa, no da rojo
# Sin placa de video dibuja el procesador con varios hilos, y las imágenes quedan en la memoria del programa: cada cuadro y cada foto cuentan más.
SIN_PLACA = not list(pathlib.Path("/dev/dri").glob("renderD*"))
TOPE_CATALOGO = 900 if SIN_PLACA else 120  # el cursor que titila en el buscador dibuja la pantalla entera
TOPE_MEMORIA = 340 if SIN_PLACA else 260  # MB, interfaz y motor
TOPE_POR_PIEZA = 4 if SIN_PLACA else 1  # MB que puede dejar cada pieza después de puesta y sacada: cada una es una ventana, y sin placa se dibujan en la memoria
TOPE_CRECE = 30  # MB que puede sumar abrir el catálogo otra vez. La primera carga lo que no estaba cargado, y eso queda; si la segunda también suma, es una fuga
SIN_RED = {"dolar"}  # salen a internet, y las pruebas no

carpeta, enchufe = sys.argv[1:3]
interfaz, motor, niri = map(int, sys.argv[3:6])
abrir_catalogo, hasta_la_barra = sys.argv[6:8]
mal = 0


def hilos(pid):
    """De cada hilo: cuántas veces despertó y sus milisegundos de procesador. Por hilo, porque el que termina se lleva su cuenta."""
    cuenta = {}
    for hilo in pathlib.Path(f"/proc/{pid}/task").iterdir():
        try:
            veces = int(re.search(r"^voluntary_ctxt_switches:\s+(\d+)", (hilo / "status").read_text(), re.M)[1])
            cuenta[hilo.name] = (veces, int((hilo / "schedstat").read_text().split()[0]) / 1e6)
        except (FileNotFoundError, ProcessLookupError):
            pass  # el hilo terminó
    return cuenta


def entre(antes, ahora):  # lo que sumaron, los dos números; un hilo nuevo cuenta desde cero
    return [sum(v[i] - antes.get(h, (0, 0))[i] for h, v in ahora.items()) for i in range(2)]


def procesador(pid):  # en milisegundos
    return sum(ms for _, ms in hilos(pid).values())


def memoria(pid):  # en MB, lo propio más su parte de lo compartido
    return int(re.search(r"^Pss:\s+(\d+)", pathlib.Path(f"/proc/{pid}/smaps_rollup").read_text(), re.M)[1]) / 1024


def medir(segundos):
    """Por segundo: despertares y milisegundos de la interfaz, del motor y de niri. Es la ventana más tranquila: lo que gasta de verdad está en todas,
    y si justo aparece un archivo en una carpeta de las de arriba, Quickshell relee todos los programas y eso no es lo que se mide."""
    todos = (interfaz, motor, niri)
    ventanas = []
    antes = [hilos(p) for p in todos]
    for _ in range(segundos // VENTANA):
        desde = time.monotonic()
        time.sleep(VENTANA)
        va = time.monotonic() - desde
        ahora = [hilos(p) for p in todos]
        ventanas.append([[n / va for n in entre(x, y)] for x, y in zip(antes, ahora)])
        antes = ahora
    return [tuple(min(v[i][j] for v in ventanas) for j in range(2)) for i in range(len(todos))]


def pedir(**pedido):
    with socket.socket(socket.AF_UNIX) as s:
        s.connect(enchufe)
        s.sendall((json.dumps(pedido) + "\n").encode())
        time.sleep(0.1)


def mostrar(panel):
    subprocess.run(["horyzon", "mostrar", panel], check=False, timeout=10)


def decir(que, tiene, tope, unidad, avisa=False):
    global mal
    bien = tiene <= tope
    mal += not (bien or avisa)
    print(f"{'bien ' if bien else 'OJO  ' if avisa else 'MAL  '} {que}: {tiene:.1f} {unidad} (tope {tope})", flush=True)
    return bien


def que_cambia(veces=6):
    """Qué pedazo de la pantalla se sigue dibujando distinto: para encontrar al culpable."""
    fotos = [subprocess.check_output(["grim", "-t", "ppm", "-"]) for _ in range(veces)]
    ancho, alto = map(int, re.match(rb"P6\s+(\d+)\s+(\d+)", fotos[0]).groups())
    largo = ancho * 3
    fotos = [f[-alto * largo :] for f in fotos]
    for a, b in zip(fotos, fotos[1:]):
        filas = [y for y in range(alto) if a[y * largo : (y + 1) * largo] != b[y * largo : (y + 1) * largo]]
        xs = [i // 3 for y in filas for i in range(largo) if a[y * largo + i] != b[y * largo + i]] if len(filas) < 200 else [0, ancho]
        print(f"   cambia de {min(xs)},{filas[0]} a {max(xs)},{filas[-1]}" if filas else "   dos fotos iguales", flush=True)


def contar(que, m):
    print(f"   {que}: " + ", ".join(f"{n} {d:.1f} despertares y {ms:.2f} ms por segundo" for n, (d, ms) in zip(("interfaz", "motor", "niri"), m)), flush=True)
    return m[0][0] + m[1][0]


def piezas():
    texto = "\n".join(f.read_text() for f in sorted(pathlib.Path("interfaz/servicios").rglob("*.qml")))
    renglones = re.findall(r'^ +([a-z][A-Za-z]*): (\{ c: ".*)', texto, re.M)
    return [n for n, r in renglones if "soloBarra: true" not in r and n not in SIN_RED]


def poner(ids):
    pedir(hace="ajustar", parche={"sueltas": [{"id": n, "x": round(i % 4 / 4, 2), "y": round(0.06 + i // 4 * 0.23, 2)} for i, n in enumerate(ids)]})
    time.sleep(ASENTARSE)


if hasta_la_barra.isdigit():
    print(f"{'bien ' if int(hasta_la_barra) <= TOPE_BARRA else 'OJO  '} la barra se ve a los {hasta_la_barra} ms (esperado {TOPE_BARRA})")
else:
    print("MAL   no se vio la barra")
    mal += 1
base = contar("quieto", medir(SEGUNDOS))
decir("quieto", base, TOPE_QUIETO, "despertares por segundo")
decir("memoria", memoria(interfaz) + memoria(motor), TOPE_MEMORIA, "MB")
print(f"   interfaz {memoria(interfaz):.0f} MB, motor {memoria(motor):.0f} MB, niri {memoria(niri):.0f} MB")

mostrar("control")
time.sleep(ASENTARSE)
if not decir("con el panel abierto", contar("panel", medir(SEGUNDOS)), TOPE_PANEL, "despertares por segundo", avisa=SIN_PLACA):
    que_cambia()
    subprocess.run(["grim", f"{carpeta}/0-panel.png"], check=False)
mostrar("nada")
time.sleep(1)



def catalogo(mirar):  # abre el catálogo, mide si hay que mirar, y lo cierra; devuelve la memoria que quedó
    antes, gasto = memoria(interfaz), procesador(interfaz)
    mostrar("editar")
    time.sleep(1)
    subprocess.run(["bash", "-c", abrir_catalogo], check=False)  # clic derecho en lo vacío
    time.sleep(ASENTARSE)
    if mirar:
        print(f"   catálogo abierto: {procesador(interfaz) - gasto:.0f} ms de procesador, {memoria(interfaz) - antes:+.0f} MB")
        decir("con el catálogo abierto", contar("catálogo", medir(SEGUNDOS)), TOPE_CATALOGO, "despertares por segundo")
        subprocess.run(["grim", f"{carpeta}/1-catalogo.png"], check=False)
    mostrar("nada")
    time.sleep(ASENTARSE)
    return memoria(interfaz)


primera = catalogo(True)
# La menor de dos: según cuándo Qt junte la basura, una sola baila más de 20 MB.
decir("lo que suma abrir el catálogo otra vez", min(catalogo(False), catalogo(False)) - primera, TOPE_CRECE, "MB")

todas = piezas()
print(f"   {len(todas)} piezas")


def revisar(junta):  # las que se pasan juntas se parten a la mitad, hasta dar con la que gasta
    poner(junta)
    m = medir(SEGUNDOS_PIEZA)
    suma = m[0][0] + m[1][0] - base
    print(f"   {' '.join(junta)}: {suma:+.1f} despertares, {m[0][1] + m[1][1]:.2f} ms por segundo, niri {m[2][0]:.1f}", flush=True)
    if len(junta) == 1:
        if suma > TOPE_PIEZA:
            decir(f"la pieza {junta[0]}", suma, TOPE_PIEZA, "despertares por segundo")
    elif suma > TOPE_JUNTAS:
        revisar(junta[: len(junta) // 2])
        revisar(junta[len(junta) // 2 :])


for i in range(0, len(todas), DE_A):
    revisar(todas[i : i + DE_A])
    if i == 0:
        subprocess.run(["grim", f"{carpeta}/2-piezas.png"], check=False)
poner([])
time.sleep(ASENTARSE)
decir("quieto otra vez, después de todas", contar("al final", medir(SEGUNDOS)), TOPE_QUIETO, "despertares por segundo")
decir("memoria después de todas", memoria(interfaz) + memoria(motor), TOPE_MEMORIA + TOPE_POR_PIEZA * len(todas), "MB")
print(f"fallas: {mal}")
sys.exit(mal > 0)
