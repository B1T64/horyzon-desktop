// SPDX-License-Identifier: GPL-3.0-only
// Guardar el escritorio en un archivo, traer uno y volver al de antes.
import QtQuick
import qs.componentes
import qs.servicios

Column {
    id: raiz
    Component.onCompleted: Mudanza.mirar()
    component Accion: Boton { property alias texto: rotulo.text; relleno: true; implicitHeight: Tema.altoBoton; implicitWidth: rotulo.implicitWidth + 24; Letra { id: rotulo } }
    Renglon {
        width: raiz.width
        texto: "Llevarme mi escritorio"
        detalle: "La barra, las piezas, el dock y los colores, en un archivo"
        Row {
            spacing: 8
            Accion { visible: Mudanza.hayAnterior; texto: "Volver al de antes"; onTocado: Mudanza.pedir("volver", null) }
            Accion { texto: "Guardar"; onTocado: Mudanza.guardar() }
            Accion { texto: "Traer"; onTocado: Mudanza.buscar() }
        }
    }
    Renglon {
        width: raiz.width
        texto: "También lo que escribí"
        detalle: "Notas, tareas, fechas, tu ciudad y los nombres de tus grupos. No lo pongas si se lo vas a pasar a alguien"
        Opciones { lista: [{ t: "Sí", v: true }, { t: "No", v: false }]; valor: Mudanza.tuyo; onElegido: v => Mudanza.tuyo = v }
    }
    Letra { visible: text; width: raiz.width; wrapMode: Text.Wrap; text: Mudanza.dice; color: Mudanza.mal ? Tema.alerta : Tema.tenue }
    Rectangle {
        visible: Mudanza.trae !== null
        width: raiz.width
        height: adentro.height + 2 * Diseno.margen
        radius: Tema.radioCampo
        color: Tema.tarjeta
        Column {
            id: adentro
            x: Diseno.margen; y: Diseno.margen
            width: parent.width - 2 * Diseno.margen
            spacing: Diseno.margen
            Letra { width: parent.width; wrapMode: Text.Wrap; text: Mudanza.cuenta + (Mudanza.trae?.tuyo ? "\n" + (Mudanza.tuyo ? "También trae cosas escritas, y van a reemplazar a las tuyas." : "Tiene cosas escritas: no las traigo.") : "") }
            Row {
                spacing: 8
                Accion { texto: "Poner este escritorio"; activo: true; onTocado: Mudanza.traer() }
                Accion { texto: "Dejar el mío"; onTocado: Mudanza.dejar() }
            }
        }
    }
}
