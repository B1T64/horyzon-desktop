// SPDX-License-Identifier: GPL-3.0-only
// Lista de cosas para hacer. Se guarda en los ajustes.
import QtQuick
import qs.componentes
import qs.servicios

Column {
    id: raiz
    readonly property var lista: Motor.ajustes.tareas ?? [] // { t, ya }
    function poner(l: var): void { Motor.ajustar({ tareas: l }); }
    width: 280
    spacing: Tema.juntas
    Letra { text: "Para hacer"; tamano: Tema.letraGrande; fuerte: true }
    Repeater {
        model: raiz.lista
        Item {
            id: fila
            required property var modelData
            required property int index
            width: raiz.width; height: Tema.altoPieza
            HoverHandler { id: zona }
            Boton { id: tilde; onTocado: raiz.poner(raiz.lista.map((x, i) => i === fila.index ? { t: x.t, ya: !x.ya } : x)); Simbolo { nombre: fila.modelData.ya ? "checkbox-checked-symbolic" : "checkbox-symbolic"; tinta: fila.modelData.ya ? Tema.acento : Tema.tenue } }
            Letra { anchors { left: tilde.right; right: borrar.left; verticalCenter: parent.verticalCenter } text: fila.modelData.t; font.strikeout: fila.modelData.ya; color: fila.modelData.ya ? Tema.tenue : Tema.texto }
            Boton { id: borrar; opacity: zona.hovered ? 1 : 0; anchors.right: parent.right; onTocado: raiz.poner(raiz.lista.filter((_, i) => i !== fila.index)); Simbolo { nombre: "user-trash-symbolic"; implicitSize: 14; tinta: Tema.tenue } }
        }
    }
    Campo { width: raiz.width; implicitHeight: Tema.altoFila; vacio: "Agregar y Enter"; onAceptado: { if (texto.trim()) raiz.poner([...raiz.lista, { t: texto.trim(), ya: false }]); texto = ""; } }
}
