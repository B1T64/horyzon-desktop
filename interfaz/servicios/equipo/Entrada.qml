// SPDX-License-Identifier: GPL-3.0-only
// El mouse, el panel táctil y el teclado: lo elegido en Ajustes y los teclados que tiene el sistema. Lo escribe para niri el motor (nucleo/src/equipo/entrada.cpp).
pragma Singleton
import QtQuick
import Quickshell
import qs.servicios

Singleton {
    id: raiz
    property string puesto: "" // el teclado de ahora, venga de donde venga
    property var encontrados: []
    readonly property var mouse: Motor.ajustes.mouse ?? null // null: manda pc.kdl
    readonly property var tactil: Motor.ajustes.tactil ?? null
    property bool hayTactil: false
    readonly property var teclado: Motor.ajustes.teclado ?? null
    function leer(m: var): void { puesto = m.puesto; encontrados = m.lista; hayTactil = m.tactil; }
    function buscar(texto: string): void { if (Motor.niri) Motor.pedir("teclados", { dato: texto }); }
    function elegir(t: var): void { Motor.ajustar({ teclado: t ? { idioma: t.idioma, variante: t.variante } : null }); encontrados = []; releer.start(); }
    readonly property int msReleer: 1000 // lo que tarda niri en leer su configuración
    Timer { id: releer; interval: raiz.msReleer; onTriggered: raiz.buscar("") }
}
