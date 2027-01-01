#!/usr/bin/python3
# SPDX-License-Identifier: GPL-3.0-only
# Un BlueZ de mentira: un adaptador, unos auriculares ya vinculados (con batería) y un parlante que aparece al buscar. Dice por la salida lo que le piden.
from bus_falso import V, Cosa, andar, decir, luego
A, D, B = "org.bluez.Adapter1", "org.bluez.Device1", "org.bluez.Battery1"
RAIZ = "/org/bluez/hci0"
aparatos = []


def aparato(i, nombre, icono, vinculado, bateria=None):
    def conectar():
        decir("conectar", nombre)
        luego(300, lambda: d.cambiar(Connected=True))

    def vincular():
        decir("vincular", nombre)
        luego(300, lambda: d.cambiar(Paired=True, Bonded=True))

    def desconectar():
        decir("desconectar", nombre)
        d.cambiar(Connected=False)
    d = Cosa(f"{RAIZ}/dev_{i}", D, {"Address": V("s", f"02:00:00:00:01:0{i}"), "Name": V("s", nombre), "Alias": V("s", nombre), "Connected": V("b", False), "Paired": V("b", vinculado), "Bonded": V("b", vinculado),
                                    "Trusted": V("b", vinculado), "Blocked": V("b", False), "WakeAllowed": V("b", False), "Icon": V("s", icono), "Adapter": V("o", RAIZ)},
             {"Connect": ("", "", conectar), "Disconnect": ("", "", desconectar), "Pair": ("", "", vincular), "CancelPairing": ("", "", lambda: decir("cancelar", nombre))})
    d.partes = [d] + ([Cosa(d.ruta, B, {"Percentage": V("y", bateria)})] if bateria else [])
    aparatos.append(d)
    raiz.avisar("InterfacesAdded", "(oa{sa{sv}})", d.ruta, {p.interfaz: p.datos for p in d.partes})


def buscar(si):
    decir("buscar" if si else "dejar de buscar")
    adaptador.cambiar(Discovering=si)
    if si and len(aparatos) == 1:
        luego(300, aparato, 2, "Parlante", "audio-speakers", False)


def pedido(p, v):
    if p == "Powered":
        decir("prender" if v else "apagar")
        adaptador.cambiar(PowerState="on" if v else "off")
        if not v:
            for d in aparatos:
                d.cambiar(Connected=False)


raiz = Cosa("/", "org.freedesktop.DBus.ObjectManager", {}, {"GetManagedObjects": ("", ["a{oa{sa{sv}}}"], lambda: ({RAIZ: {A: adaptador.datos}, **{d.ruta: {p.interfaz: p.datos for p in d.partes} for d in aparatos}},))})
adaptador = Cosa(RAIZ, A, {"Address": V("s", "02:00:00:00:01:00"), "Name": V("s", "de prueba"), "Alias": V("s", "de prueba"), "Powered": V("b", True), "PowerState": V("s", "on"), "Discoverable": V("b", False),
                           "DiscoverableTimeout": V("u", 180), "Discovering": V("b", False), "Pairable": V("b", True), "PairableTimeout": V("u", 0)},
                 {"StartDiscovery": ("", "", lambda: buscar(True)), "StopDiscovery": ("", "", lambda: buscar(False)), "RemoveDevice": ("o", "", lambda r: decir("sacar", r))}, pedido)
aparato(1, "Auriculares", "audio-headset", True, 70)
andar("org.bluez")
