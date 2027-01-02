// SPDX-License-Identifier: GPL-3.0-only
// La cuenta entre varios, con propina.
import QtQuick
import qs.componentes
import qs.servicios
import qs.servicios.equipo

Column {
    id: raiz
    property var o: ({})
    property color tinta: Tema.acento
    property int personas: 2
    property int propina: o.propina ?? 10
    readonly property var propinas: [0, 5, 10, 15, 20]
    readonly property int maximo: 99
    readonly property real resto: 0.001 // 12500 * 1,1 / 2 da 6875,000000000001: eso no es un peso más
    // Cada uno pone para arriba: si no, falta plata.
    readonly property string cuanto: campo.texto.trim() && total.resultado === "" ? campo.texto.trim() : total.resultado
    readonly property real suma: { const n = Moneda.numero(cuanto.replace(/[$\s]/g, "")); return isFinite(n) ? n * (1 + propina / 100) : 0; }
    function plata(n: real): string { return "$" + n.toLocaleString(Qt.locale("es_AR"), "f", n % 1 > 0.004 ? 2 : 0); }
    width: 250
    spacing: 8
    Calculo { id: total; texto: campo.texto.trim() }
    Campo { id: campo; width: raiz.width; implicitHeight: Tema.altoFila; vacio: "Total, o 4500+3200" }
    Row { spacing: 4; Letra { anchors.verticalCenter: parent.verticalCenter; text: "Propina"; tamano: Tema.letraChica; color: Tema.tenue; rightPadding: 4 } Repeater { model: raiz.propinas; Boton { id: una; required property int modelData; activo: raiz.propina === modelData; onTocado: raiz.propina = modelData; Letra { text: una.modelData + "%"; tamano: Tema.letraChica } } } }
    Row {
        spacing: 4
        Boton { implicitHeight: Tema.altoBoton; relleno: true; seguido: true; onTocado: raiz.personas = Math.max(1, raiz.personas - 1); Simbolo { nombre: "list-remove-symbolic" } }
        Letra { anchors.verticalCenter: parent.verticalCenter; width: 92; horizontalAlignment: Text.AlignHCenter; text: raiz.personas === 1 ? "1 persona" : raiz.personas + " personas" }
        Boton { implicitHeight: Tema.altoBoton; relleno: true; seguido: true; onTocado: raiz.personas = Math.min(raiz.maximo, raiz.personas + 1); Simbolo { nombre: "list-add-symbolic" } }
    }
    Column {
        Letra { // un clic lo copia, para mandarlo por mensaje
            id: cada
            readonly property string monto: raiz.suma ? raiz.plata(Math.ceil(raiz.suma / raiz.personas - raiz.resto)) : ""
            property string copiado
            text: !monto ? "—" : copiado === monto ? "Copiado" : monto + " cada uno"
            tamano: 22; fuerte: true; color: raiz.tinta
            MouseArea { anchors.fill: parent; enabled: cada.monto !== ""; cursorShape: Qt.PointingHandCursor; onClicked: { Motor.pedir("copiar", { texto: cada.monto }); cada.copiado = cada.monto; } }
        }
        Letra { text: raiz.suma ? "En total " + raiz.plata(raiz.suma) : " "; tamano: Tema.letraChica; color: Tema.tenue }
    }
}
