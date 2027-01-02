// SPDX-License-Identifier: GPL-3.0-only
// La tarjeta de una pieza hecha por otro: qué pide antes de dejarla correr y, después, cómo anda.
import QtQuick
import qs.componentes
import qs.servicios

Panel {
    id: panel
    nombre: "complemento"
    ancho: 460
    arriba: 160
    readonly property int margen: 22
    readonly property string cual: Complementos.cual
    readonly property var pide: Complementos.permiso // null: ya está aceptada
    readonly property var c: Complementos.de(Complementos.antes + cual)
    readonly property string error: (pide ? pide.error : Complementos.estados[cual]?.error) ?? ""
    readonly property bool pregunta: pide !== null && !error
    function sitio(direccion: string): string { return direccion.split("/")[2]; }
    Column {
        id: todo
        padding: panel.margen
        spacing: Tema.entrePartes
        readonly property real util: panel.ancho - 2 * panel.margen
        Row {
            id: cabeza
            spacing: Tema.entrePartes
            Simbolo { id: dibujo; nombre: panel.pide?.icono ?? panel.c.i; implicitSize: 36; tinta: Tema.acento }
            Column {
                spacing: 3
                width: todo.util - dibujo.width - cabeza.spacing
                Letra { width: parent.width; text: panel.pide?.nombre ?? panel.c.n; tamano: Tema.letraTitulo; fuerte: true }
                Letra { width: parent.width; wrapMode: Text.Wrap; color: Tema.tenue; text: "Es un programa hecho por otra persona" }
            }
        }
        Letra { visible: panel.error; width: todo.util; wrapMode: Text.Wrap; text: panel.error; color: Tema.alerta }
        Letra { visible: panel.pregunta; width: todo.util; wrapMode: Text.Wrap; text: "Va a poder mostrar un ícono, un texto y un dibujo en la barra, y enterarse cuando la tocás. No ve tus archivos, tus ventanas ni lo que escribís." }
        Letra { visible: panel.pregunta && !!panel.pide?.sonido; width: todo.util; wrapMode: Text.Wrap; text: "Horyzon le va a decir cuán fuerte suena cada tono de lo que se escucha en la PC, de grave a agudo. No puede grabarlo ni usar el micrófono." }
        Column {
            visible: panel.pregunta && (panel.pide?.internet.length ?? 0) > 0
            spacing: Tema.juntas
            Letra { text: "Horyzon le va a bajar lo que haya en"; color: Tema.tenue }
            Repeater {
                model: panel.pide?.internet ?? []
                Column {
                    required property string modelData
                    Letra { width: todo.util; text: panel.sitio(modelData); tamano: Tema.letraGrande; fuerte: true; wrapMode: Text.WrapAnywhere } // entero: el dueño del sitio es lo último
                    Letra { width: todo.util; text: modelData; tamano: Tema.letraMini; color: Tema.tenue; wrapMode: Text.WrapAnywhere }
                }
            }
        }
        Row {
            spacing: 8
            anchors { right: parent.right; rightMargin: panel.margen }
            Boton { implicitHeight: Tema.altoFila; onTocado: { Diseno.sacar(Complementos.antes + panel.cual); panel.alCerrar(); } Letra { text: panel.pregunta ? "No, sacarla" : "Sacar de la barra"; color: Tema.tenue } }
            Boton { visible: panel.pregunta; implicitHeight: Tema.altoFila; activo: true; onTocado: Complementos.aceptar(); Letra { text: "Permitir" } }
            Boton { visible: !panel.pide && !!panel.error; implicitHeight: Tema.altoFila; activo: true; onTocado: Complementos.probar(); Letra { text: "Probar de nuevo" } }
        }
    }
}
