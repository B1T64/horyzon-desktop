// SPDX-License-Identifier: GPL-3.0-only
// Cronómetro. Sigue contando aunque se cierre el menú, y con la hora real: no se atrasa.
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: raiz
    property bool va: false
    property double juntado: 0
    property double _desde: 0
    property double ahora: 0
    readonly property int segundos: Math.floor((juntado + (va ? Math.max(0, ahora - _desde) : 0)) / 1000)
    readonly property string texto: { const h = Math.floor(segundos / 3600), m = Math.floor(segundos / 60) % 60; return (h ? h + ":" + String(m).padStart(2, "0") : m) + ":" + String(segundos % 60).padStart(2, "0"); }
    function alternar(): void { ahora = Date.now(); if (va) juntado += ahora - _desde; else _desde = ahora; va = !va; }
    function cero(): void { va = false; juntado = 0; }
    Timer { interval: 1000; repeat: true; running: raiz.va; onTriggered: raiz.ahora = Date.now() }
}
