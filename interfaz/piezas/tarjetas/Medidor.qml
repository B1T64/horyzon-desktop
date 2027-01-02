// SPDX-License-Identifier: GPL-3.0-only
// Un número de la PC con su línea de los últimos minutos: que = cpu, placa, memoria o red.
import QtQuick
import qs.componentes
import qs.servicios

Item {
    id: raiz
    property string que
    property string donde
    readonly property var s: Motor.sistema
    readonly property var d: Motor.detalle
    readonly property var m: que === "cpu" ? { t: "Procesador", v: Catalogo.pc(s.cpu), s: Catalogo.grados(s.temp), caliente: (s.temp ?? 0) > Catalogo.caliente }
        : que === "placa" ? { t: "Placa de video", v: Catalogo.pc(s.placa), s: Catalogo.grados(s.tempPlaca), caliente: (s.tempPlaca ?? 0) > Catalogo.caliente }
        : que === "memoria" ? { t: "Memoria", v: (s.memoriaGB ?? 0).toFixed(1).replace(".", ",") + " GB", s: Catalogo.pc(s.memoria), caliente: (s.memoria ?? 0) > Catalogo.memoriaLlena }
        : { t: "Internet", v: "↓ " + Catalogo.veloz(d.baja ?? 0), s: "↑ " + Catalogo.veloz(d.sube ?? 0), caliente: false }
    readonly property int redTranquila: 100 * Catalogo.kb // por segundo: con menos, la línea queda baja en vez de llenar el cuadro
    readonly property var linea: {
        const v = Motor.historia.map(x => x[que]).filter(x => x !== undefined);
        const techo = que === "red" ? Math.max(redTranquila, ...v) : 1; // la red no tiene máximo: se compara con lo más alto visto
        return v.map(x => x / techo);
    }
    implicitWidth: 204
    implicitHeight: donde === "fondo" ? 78 : 92
    clip: true
    Rectangle { visible: raiz.donde !== "fondo"; anchors.fill: parent; radius: Tema.radioTarjeta; color: Tema.tarjeta }
    Item {
        anchors { fill: parent; margins: raiz.donde === "fondo" ? 0 : 6 }
        Grafico { anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: 36; tinta: raiz.m.caliente ? Tema.alerta : Tema.acento; valores: raiz.linea }
        Letra { x: 6; y: 1; text: raiz.m.t; tamano: Tema.letraChica; color: Tema.tenue }
        Letra { x: 6; y: 17; text: raiz.m.v; fuerte: true; tamano: Tema.letraGrande }
        Letra { anchors { right: parent.right; rightMargin: 6 } y: 1; text: raiz.m.s; tamano: Tema.letraNormal; color: raiz.m.caliente ? Tema.alerta : Tema.segundo }
    }
}
