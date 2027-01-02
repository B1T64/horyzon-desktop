// SPDX-License-Identifier: GPL-3.0-only
// Elegir a alguien de una lista, o armar equipos.
import QtQuick
import qs.componentes
import qs.servicios

Column {
    id: raiz
    property string pid
    property var o: ({})
    property color tinta: Tema.acento
    property string salio
    property int vueltas: 0
    readonly property int msVuelta: 70
    readonly property int giros: 14
    readonly property string puestos: String(Piezas.suyo(pid).nombres ?? "")
    readonly property var nombres: puestos.split(/[,\n]/).map(n => n.trim()).filter(n => n)
    readonly property int equipos: o.hace ?? 1 // 1: elige a uno; más: en cuántos equipos se reparten
    function alguno(): string { return nombres[Math.floor(Math.random() * nombres.length)] ?? ""; }
    function sortear(): void {
        if (nombres.length < 2) return;
        if (equipos === 1) { vueltas = giros; return; }
        const l = [...nombres]; // Fisher-Yates: todos los órdenes tienen la misma chance
        for (let i = l.length - 1; i > 0; --i) { const j = Math.floor(Math.random() * (i + 1)); [l[i], l[j]] = [l[j], l[i]]; }
        salio = Array.from({ length: equipos }, (_, e) => (e + 1) + ": " + l.filter((_, i) => i % equipos === e).join(", ")).join("\n");
    }
    width: 250
    spacing: 8
    Timer { interval: raiz.msVuelta; repeat: true; running: raiz.vueltas > 0; onTriggered: { raiz.salio = raiz.alguno(); --raiz.vueltas; } }
    Campo { id: campo; width: raiz.width; implicitHeight: Tema.altoFila; vacio: "Ana, Beto, Caro…"; texto: raiz.puestos; entrada.onEditingFinished: if (texto !== raiz.puestos) Piezas.guardar(raiz.pid, { nombres: texto }); onAceptado: raiz.sortear() }
    Letra { visible: raiz.salio !== ""; width: parent.width; horizontalAlignment: raiz.equipos === 1 ? Text.AlignHCenter : Text.AlignLeft; wrapMode: Text.Wrap; text: raiz.salio; tamano: raiz.equipos === 1 ? 26 : Tema.letraGrande; fuerte: true; color: raiz.vueltas ? Tema.tenue : raiz.tinta }
    Boton { width: parent.width; implicitHeight: Tema.altoBoton; relleno: true; opacity: raiz.nombres.length > 1 ? 1 : Tema.apagado; onTocado: { if (campo.texto !== raiz.puestos) Piezas.guardar(raiz.pid, { nombres: campo.texto }); Qt.callLater(raiz.sortear); } Letra { text: raiz.nombres.length > 1 ? "Sortear entre " + raiz.nombres.length : "Escribí los nombres, con comas" } }
}
