// SPDX-License-Identifier: GPL-3.0-only
// Calculadora: con los botones o escribiendo. El resultado se va viendo; Enter o "=" lo deja para seguir desde ahí.
import QtQuick
import qs.componentes
import qs.servicios

Column {
    id: raiz
    property color tinta: Tema.acento
    readonly property var teclas: ["C", "(", ")", "÷", "7", "8", "9", "×", "4", "5", "6", "-", "1", "2", "3", "+", "0", ",", "%", "="]
    readonly property int lado: 52
    readonly property string finito: "\u202F" // el espacio que separa los miles
    readonly property bool mal: cuenta.pedida !== "" && !cuenta.resultado
    function tecla(t: string): void {
        if (t === "C") cuenta.texto_ = "";
        else if (t === "=") igual();
        else campo.entrada.insert(campo.entrada.cursorPosition, t);
        campo.entrada.forceActiveFocus();
    }
    function igual(): void { if (cuenta.resultado) campo.texto = cuenta.resultado.split(finito).join(""); }
    width: 4 * lado + 3 * 6
    spacing: 6
    Calculo { id: cuenta; texto: campo.texto.trim(); property alias texto_: campo.texto; property string pedida: "" }
    Campo { id: campo; width: raiz.width; implicitHeight: Tema.altoGrande; vacio: "0"; onAceptado: raiz.igual() }
    Letra { width: raiz.width; height: 30; horizontalAlignment: Text.AlignRight; verticalAlignment: Text.AlignVCenter; text: cuenta.resultado ? "= " + cuenta.resultado : ""; tamano: Tema.letraPanel; fuerte: true; color: raiz.tinta; elide: Text.ElideLeft }
    Grid {
        columns: 4
        spacing: 6
        Repeater {
            model: raiz.teclas
            Boton {
                id: boton
                required property string modelData
                readonly property bool cifra: /[\d,]/.test(modelData)
                width: raiz.lado; height: 36
                radius: Tema.radioCuadro
                relleno: cifra
                seguido: true
                activo: modelData === "="
                onTocado: raiz.tecla(modelData)
                Letra { text: boton.modelData; tamano: Tema.letraTitulo; fuerte: boton.cifra; color: boton.cifra || boton.activo ? Tema.texto : raiz.tinta }
            }
        }
    }
}
