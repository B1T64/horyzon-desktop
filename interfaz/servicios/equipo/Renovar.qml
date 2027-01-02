// SPDX-License-Identifier: GPL-3.0-only
// Cuándo volver a pedir algo de internet: cada media hora; si no se pudo, a los 15 segundos y cada vez más espaciado; y al despertar la PC, también.
// Jugando no se conecta.
import QtQuick
import qs.servicios

Timer {
    id: raiz
    property bool falta: false // todavía no se pudo, o quedó viejo
    property bool dormida: false
    property int intentos: 0
    readonly property int msInsistir: 15 * 1000 // también es lo que tarda el wifi en volver
    interval: falta || dormida ? Math.min(Red.msRenovar, msInsistir * 2 ** intentos) : Red.msRenovar
    repeat: true
    onTriggered: { intentos = falta ? intentos + 1 : 0; dormida = false; }
    onFaltaChanged: if (!falta) intentos = 0
    readonly property Connections salto: Connections { target: Motor; function onSaltoHora(): void { raiz.intentos = 0; raiz.dormida = true; } }
}
