// SPDX-License-Identifier: GPL-3.0-only
// Contar lo que sea: puntos, vueltas, gente que entra. Cada uno con su nombre.
import QtQuick
import qs.componentes
import qs.servicios

Column {
    id: raiz
    property string pid
    property var o: ({})
    property color tinta: Tema.acento
    readonly property int va: Number(Piezas.suyo(pid).va ?? 0) || 0
    readonly property string nombre: String(Piezas.suyo(pid).nombre ?? "")
    readonly property int paso: o.paso ?? 1
    function poner(n: int): void { Piezas.guardar(pid, { va: n }); }
    width: 180
    spacing: 4
    TextInput {
        id: rotulo
        width: parent.width
        horizontalAlignment: TextInput.AlignHCenter
        color: Tema.tenue; selectionColor: Tema.acento
        clip: true
        font { family: Tema.letra; pixelSize: Tema.letraNormal; weight: Font.Medium }
        text: raiz.nombre
        onEditingFinished: { if (text !== raiz.nombre) Piezas.guardar(raiz.pid, { nombre: text }); focus = false; }
        Letra { visible: !rotulo.text; anchors.horizontalCenter: parent.horizontalCenter; text: rotulo.activeFocus ? "" : "Ponele un nombre"; color: Tema.tenue }
    }
    Letra { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: raiz.va.toLocaleString(Qt.locale("es_AR"), "f", 0); tamano: 44; fuerte: true; color: raiz.tinta; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 18 }
    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 6
        Boton { implicitHeight: Tema.altoFila; width: 44; relleno: true; seguido: true; onTocado: raiz.poner(raiz.va - raiz.paso); Simbolo { nombre: "list-remove-symbolic" } }
        Boton { implicitHeight: Tema.altoFila; width: 72; activo: true; seguido: true; onTocado: raiz.poner(raiz.va + raiz.paso); Simbolo { nombre: "list-add-symbolic" } }
        Boton { implicitHeight: Tema.altoFila; width: 44; onTocado: raiz.poner(0); Simbolo { nombre: "edit-undo-symbolic"; tinta: Tema.tenue } }
    }
}
