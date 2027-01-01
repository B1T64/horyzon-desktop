#!/usr/bin/python3
# SPDX-License-Identifier: GPL-3.0-only
# Un NetworkManager de mentira con una placa de wifi: Casa (conocida, conectada), Plaza (abierta) y Vecino (con clave: "abracadabra").
# Dice por la salida lo que le piden. No toca ninguna red.
from bus_falso import V, Cosa, andar, decir, luego
N = "org.freedesktop.NetworkManager"
R = "/org/freedesktop/NetworkManager"
NADA = "/"
redes = {"Casa": (82, True), "Plaza": (45, False), "Vecino": (63, True)}  # señal, si lleva clave
puntos, guardadas = {}, {}
activa = None


def punto(i, n):
    s, clave = redes[n]
    return Cosa(f"{R}/AccessPoint/{i}", N + ".AccessPoint", {"Ssid": V("ay", n.encode()), "Strength": V("y", s), "Flags": V("u", int(clave)), "WpaFlags": V("u", 0),
                                                            "RsnFlags": V("u", 8 | 128 | 256 if clave else 0), "Mode": V("u", 2), "Frequency": V("u", 2437)})


def guardar(n, clave=""):
    i = len(guardadas) + 1

    def leer():
        d = {"connection": {"id": V("s", n), "uuid": V("s", f"uuid-{i}"), "type": V("s", "802-11-wireless")}, "802-11-wireless": {"ssid": V("ay", n.encode()), "mode": V("s", "infrastructure")}}
        if redes[n][1]:
            d["802-11-wireless-security"] = {"key-mgmt": V("s", "wpa-psk")}
        return (d,)

    def actualizar(d):
        c.clave = d.get("802-11-wireless-security", {}).get("psk", c.clave)

    def borrar():
        decir("olvidar", n)
        del guardadas[c.ruta]
        c.avisar("Removed", "()")
        c.sacar()
        placa.cambiar(AvailableConnections=list(guardadas))
    c = Cosa(f"{R}/Settings/{i}", N + ".Settings.Connection", {"Unsaved": V("b", False), "Flags": V("u", 0), "Filename": V("s", "")},
             {"GetSettings": ("", ["a{sa{sv}}"], leer), "Update": (["a{sa{sv}}"], "", actualizar), "ClearSecrets": ("", "", lambda: None), "Delete": ("", "", borrar)})
    c.nombre, c.clave = n, clave
    guardadas[c.ruta] = c
    return c


def estado(n, motivo=0):
    antes = placa.datos["State"].unpack()
    placa.cambiar(State=n)
    placa.avisar("StateChanged", "(uuu)", n, antes, motivo)


def soltar():
    global activa
    if activa:
        activa.sacar()
    activa = None
    placa.cambiar(ActiveConnection=NADA)
    aire.cambiar(ActiveAccessPoint=NADA)


cuantas = 0


def conectar(c):
    global activa, cuantas
    soltar()
    cuantas += 1
    a = activa = Cosa(f"{R}/ActiveConnection/{cuantas}", N + ".Connection.Active", {"Connection": V("o", c.ruta), "State": V("u", 1), "Id": V("s", c.nombre)})
    placa.cambiar(ActiveConnection=a.ruta)
    estado(50)

    def fin():
        if activa is not a:
            return
        if redes[c.nombre][1] and c.clave != "abracadabra":  # como el de verdad: falla por la clave y la red queda guardada igual
            decir("clave mala", c.nombre)
            estado(120, 7)
            a.cambiar(State=4)
            a.avisar("StateChanged", "(uu)", 4, 3)
            soltar()
            estado(30)
            return
        a.cambiar(State=2)
        a.avisar("StateChanged", "(uu)", 2, 1)
        aire.cambiar(ActiveAccessPoint=next(p.ruta for p in puntos.values() if p.datos["Ssid"].unpack() == list(c.nombre.encode())))
        estado(100)
        decir("conectada", c.nombre)
    luego(400, fin)
    return a.ruta


def activar(c, d, p):
    decir("conectar", guardadas[c].nombre)
    return (conectar(guardadas[c]),)


def agregar(d, _, p):
    n = bytes(puntos[p].datos["Ssid"].unpack()).decode()
    clave = d.get("802-11-wireless-security", {}).get("psk", "")
    decir("red nueva", n, "con clave" if clave else "sin clave")
    c = guardar(n, clave)
    placa.cambiar(AvailableConnections=list(guardadas))
    return (c.ruta, conectar(c))


def desconectar():
    decir("desconectar")
    soltar()
    estado(30)


def prender(si):
    decir("prender wifi" if si else "apagar wifi")
    if si:
        for i, n in enumerate(redes, 1):
            p = punto(i, n)
            puntos[p.ruta] = p
            aire.avisar("AccessPointAdded", "(o)", p.ruta)
        estado(30)
        for c in list(guardadas.values())[:1]:
            conectar(c)
    else:
        soltar()
        for p in list(puntos.values()):
            aire.avisar("AccessPointRemoved", "(o)", p.ruta)
            p.sacar()
        puntos.clear()
        estado(20)


general = Cosa(R, N, {"WirelessEnabled": V("b", True), "WirelessHardwareEnabled": V("b", True), "Connectivity": V("u", 4), "ConnectivityCheckAvailable": V("b", False), "ConnectivityCheckEnabled": V("b", False)},
               {"CheckConnectivity": ("", "u", lambda: (4,)), "GetAllDevices": ("", ["ao"], lambda: ([placa.ruta],)), "ActivateConnection": ("ooo", "o", activar),
                "AddAndActivateConnection": (["a{sa{sv}}", "o", "o"], "oo", agregar)}, lambda p, v: prender(v) if p == "WirelessEnabled" else None)
placa = Cosa(R + "/Devices/1", N + ".Device", {"Interface": V("s", "wlan0"), "HwAddress": V("s", "02:00:00:00:00:01"), "Managed": V("b", True), "State": V("u", 30), "Autoconnect": V("b", True),
                                                 "AvailableConnections": V("ao", []), "ActiveConnection": V("o", NADA), "InterfaceFlags": V("u", 0), "DeviceType": V("u", 2)}, {"Disconnect": ("", "", desconectar)})
aire = Cosa(R + "/Devices/1", N + ".Device.Wireless", {"LastScan": V("x", 0), "WirelessCapabilities": V("u", 0x3f), "ActiveAccessPoint": V("o", NADA), "Mode": V("u", 2)},
            {"GetAllAccessPoints": ("", ["ao"], lambda: (list(puntos),)), "RequestScan": (["a{sv}"], "", lambda o: decir("buscar redes"))})
prender(True)
casa = guardar("Casa", "abracadabra")
placa.cambiar(AvailableConnections=list(guardadas))
conectar(casa)
andar(N)
