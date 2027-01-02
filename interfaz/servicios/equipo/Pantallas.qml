// SPDX-License-Identifier: GPL-3.0-only
// Los monitores: qué tamaños ofrecen y cuál está puesto. Un cambio queda a prueba, y el motor lo vuelve atrás solo (nucleo/src/equipo/aparatos.cpp).
pragma Singleton
import QtQuick
import Quickshell
import qs.servicios

Singleton {
    id: raiz
    property var lista: []
    property int quedan: 0 // segundos para decir que se ve bien; 0: no hay nada a prueba
    function leer(m: var): void { lista = m.lista; quedan = Math.ceil(m.quedan ?? 0); }
    function mirar(): void { if (Motor.niri) Motor.pedir("pantallas"); }
    function probar(p: var, cambio: var): void { Motor.pedir("probarPantalla", Object.assign({ id: p.id, ancho: p.ancho, alto: p.alto, mhz: p.mhz, escala: p.escala }, cambio)); }
    // A otra resolución, con las mismas veces por segundo si las ofrece; si no, con las más que tenga.
    function tamano(p: var, t: var): void {
        const hz = mhz => Math.round(mhz / 1000);
        probar(p, { ancho: t.ancho, alto: t.alto, mhz: (t.veces.find(v => v.hz === hz(p.mhz)) ?? t.veces[0]).mhz });
    }
    function dejar(): void { Motor.pedir("dejarPantalla"); }
    function volver(): void { Motor.pedir("volverPantalla"); }
    function guardada(p: var): bool { return !!Motor.ajustes.pantallas?.[p.id]; }
    function olvidar(p: var): void { Motor.ajustar({ pantallas: { [p.id]: null } }); releer.start(); }
    readonly property int msReleer: 1000 // lo que tarda niri en leer su configuración y acomodar la pantalla
    Timer { id: releer; interval: raiz.msReleer; onTriggered: raiz.mirar() }
    // La cuenta se lleva también acá: si el motor se cae ya no avisa, y la pantalla la devuelve el que arranca después.
    Timer { interval: 1000; repeat: true; running: raiz.quedan > 0; onTriggered: raiz.quedan-- }
}
