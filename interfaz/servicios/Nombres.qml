// SPDX-License-Identifier: GPL-3.0-only
// El nombre que le ponés a un grupo. niri lo recuerda mientras está abierto; acá se guarda para la próxima vez que entres.
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: raiz
    readonly property var guardados: Array.isArray(Motor.ajustes.grupos) ? Motor.ajustes.grupos.filter(n => typeof n === "string" && n) : []
    readonly property var puestos: Motor.escritorios.map(e => e.nombre).filter(n => n)
    property bool repuestos: false // ya volvieron los de la última vez: desde acá, lo que cambie se guarda
    property var probado: null
    function poner(id: int, nombre: string): void { repuestos = true; Motor.pedir("nombrar", { id, nombre: nombre.trim() }); }
    // Al entrar, niri tiene un solo grupo vacío: se le pone el primer nombre, niri hace otro vacío, y así hasta el último.
    function revisar(): void {
        if (!Motor.niri || !Motor.escritorios.length) return;
        if (!repuestos) {
            const falta = guardados.find(n => !puestos.includes(n)), libre = Motor.escritorios.find(e => !e.nombre && !e.ventanas);
            if (falta) { if (libre && libre.id !== probado) { probado = libre.id; Motor.pedir("nombrar", { id: libre.id, nombre: falta }); } return; }
            repuestos = true;
        }
        if (JSON.stringify(puestos) !== JSON.stringify(guardados)) Motor.ajustar({ grupos: puestos });
    }
    onPuestosChanged: Qt.callLater(revisar)
    Component.onCompleted: revisar()
}
