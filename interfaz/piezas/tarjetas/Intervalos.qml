// SPDX-License-Identifier: GPL-3.0-only
// Para hacer ejercicio: tantos segundos de trabajo, tantos de pausa, tantas vueltas. Suena al cambiar.
import QtQuick
import Quickshell
import qs.componentes
import qs.servicios

Row {
    id: raiz
    property var o: ({})
    property color tinta: Tema.acento
    readonly property int trabajo: o.trabajo ?? 40
    readonly property int pausa: o.pausa ?? 20
    readonly property int vueltas: o.vueltas ?? 8
    readonly property int prepara: 5
    property int vuelta: 0 // 0: parado
    property string que: "" // prepara, trabajo, pausa
    property int dura: 1
    property double fin: 0 // con la hora real: no se atrasa
    property int falta: 0
    readonly property color color_: que === "trabajo" ? tinta : Tema.segundo
    function poner(q: string, s: int): void { que = q; dura = s; falta = s; fin = Date.now() + s * 1000; }
    function sonar(cual: string): void { Quickshell.execDetached(["pw-play", "/usr/share/sounds/freedesktop/stereo/" + cual + ".oga"]); }
    function parar(): void { vuelta = 0; que = ""; }
    function pasar(): void {
        if (que === "trabajo") { if (vuelta >= vueltas) { sonar("complete"); parar(); return; } poner("pausa", pausa); sonar("message"); }
        else { if (que === "pausa") ++vuelta; poner("trabajo", trabajo); sonar("bell"); }
    }
    spacing: 14
    Timer { interval: 200; repeat: true; running: raiz.que !== ""; onTriggered: { const f = Math.ceil((raiz.fin - Date.now()) / 1000); if (f !== raiz.falta) raiz.falta = f; if (f <= 0) raiz.pasar(); } }
    Anillo { width: 96; grosor: 9; va: raiz.que ? raiz.falta / raiz.dura : 0; tinta: raiz.color_; Letra { anchors.centerIn: parent; text: raiz.que ? raiz.falta : raiz.trabajo; tamano: 30; fuerte: true } }
    Column {
        anchors.verticalCenter: parent.verticalCenter
        width: 130
        spacing: 4
        Letra { text: ({ prepara: "Preparate", trabajo: "¡Dale!", pausa: "Pausa" })[raiz.que] ?? "Ejercicio"; tamano: Tema.letraTitulo; fuerte: true; color: raiz.que ? raiz.color_ : Tema.texto }
        Letra { text: raiz.que ? "Vuelta " + raiz.vuelta + " de " + raiz.vueltas : raiz.vueltas + " de " + raiz.trabajo + " s, y " + raiz.pausa + " s"; tamano: Tema.letraChica; color: Tema.tenue }
        Boton { relleno: true; onTocado: if (raiz.que) raiz.parar(); else { raiz.vuelta = 1; raiz.poner("prepara", raiz.prepara); } Letra { text: raiz.que ? "Parar" : "Empezar" } }
    }
}
