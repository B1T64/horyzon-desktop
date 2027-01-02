// SPDX-License-Identifier: GPL-3.0-only
// Cuánto falta para salir del trabajo o de la escuela. Los horarios se eligen con el clic derecho.
import QtQuick
import Quickshell
import qs.componentes
import qs.servicios

Column {
    id: raiz
    property var o: ({})
    property color tinta: Tema.acento
    readonly property int minutosHora: 60
    readonly property int entra: o.entra ?? 480 // minutos desde las 0
    readonly property int sale: o.sale ?? 1020
    readonly property int largo: (sale - entra + 1440) % 1440 || 1440 // de noche, sale al otro día
    readonly property int ahora: reloj.hours * minutosHora + reloj.minutes
    readonly property int van: (ahora - entra + 1440) % 1440
    readonly property int dia: new Date(reloj.date.getTime() - (ahora < entra && van < largo ? Cielo.msDia : 0)).getDay() // a qué día pertenece el turno
    readonly property bool trabaja: o.dias === "todos" || dia > 0 && dia < (o.dias === "sabado" ? 7 : 6)
    readonly property bool adentro: trabaja && van < largo
    readonly property int falta: adentro ? largo - van : trabaja && ahora < entra ? entra - ahora : 0
    function enHoras(m: int): string { const h = Math.floor(m / minutosHora), r = m % minutosHora; return h ? h + " h" + (r ? " " + r + " min" : "") : r + " min"; }
    function enReloj(m: int): string { return Math.floor(m / minutosHora) + ":" + String(m % minutosHora).padStart(2, "0"); }
    SystemClock { id: reloj; precision: SystemClock.Minutes }
    width: 220
    spacing: 8
    Letra { text: raiz.adentro ? "Para salir falta" : raiz.falta ? "Entrás en" : "Por hoy"; color: Tema.tenue }
    Letra { text: raiz.falta ? raiz.enHoras(raiz.falta) : "Libre"; tamano: 26; fuerte: true; color: raiz.tinta }
    Rectangle { visible: raiz.falta > 0; width: parent.width; height: 6; radius: 3; color: Qt.alpha(Tema.texto, 0.12); Rectangle { height: parent.height; radius: 3; color: raiz.tinta; width: parent.width * (raiz.adentro ? raiz.van / raiz.largo : 0) } }
    Letra { text: raiz.enReloj(raiz.entra) + " a " + raiz.enReloj(raiz.sale); tamano: Tema.letraChica; color: Tema.tenue }
}
