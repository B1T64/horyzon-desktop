// SPDX-License-Identifier: GPL-3.0-only
// La cuenta entre varios, con propina.
import QtQuick
import qs.componentes
import qs.servicios

Column {
    id: raiz
    property var o: ({})
    property color tinta: Tema.acento
    property int personas: 2
    property int propina: o.propina ?? 10
    readonly property var propinas: [0, 5, 10, 15, 20]
    readonly property int maximo: 99
    // Cada uno pone para arriba: si no, falta plata.
    readonly property string cuanto: campo.texto.trim() && total.resultado === "" ? campo.texto.trim() : total.resultado
    readonly property real suma: { const n = Number(cuanto.replace(/[\s\u202F.]/g, "").replace(",", ".")); return isFinite(n) ? n * (1 + propina / 100) : 0; }
    function plata(n: real): string { return "$" + n.toLocaleString(Qt.locale("es_AR"), "f", n % 1 > 0.004 ? 2 : 0); }
    width: 250
    spacing: 8
    Calculo { id: total; texto: campo.texto.trim() }
    Campo { id: campo; width: raiz.width; implicitHeight: Tema.altoFila; vacio: "Total, o 4500+3200" }
    Row { spacing: 4; Letra { anchors.verticalCenter: parent.verticalCenter; text: "Propina"; tamano: Tema.letraChica; color: Tema.tenue; rightPadding: 4 } Repeater { model: raiz.propinas; Boton { id: una; required property int modelData; activo: raiz.propina === modelData; onTocado: raiz.propina = modelData; Letra { text: una.modelData + "%"; tamano: Tema.letraChica } } } }
    Row {
        spacing: 4
        Boton { implicitHeight: Tema.altoBoton; relleno: true; onTocado: raiz.personas = Math.max(1, raiz.personas - 1); Simbolo { nombre: "list-remove-symbolic" } }
        Letra { anchors.verticalCenter: parent.verticalCenter; width: 92; horizontalAlignment: Text.AlignHCenter; text: raiz.personas === 1 ? "1 persona" : raiz.personas + " personas" }
        Boton { implicitHeight: Tema.altoBoton; relleno: true; onTocado: raiz.personas = Math.min(raiz.maximo, raiz.personas + 1); Simbolo { nombre: "list-add-symbolic" } }
    }
    Column {
        Letra { text: raiz.suma ? raiz.plata(Math.ceil(raiz.suma / raiz.personas)) + " cada uno" : "—"; tamano: 22; fuerte: true; color: raiz.tinta }
        Letra { text: raiz.suma ? "En total " + raiz.plata(raiz.suma) : " "; tamano: Tema.letraChica; color: Tema.tenue }
    }
}
