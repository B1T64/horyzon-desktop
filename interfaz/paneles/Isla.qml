// SPDX-License-Identifier: GPL-3.0-only
// El nombre de una isla. Se abre con Lienzo.nombrando puesto.
import QtQuick
import qs.componentes
import qs.servicios

Panel {
    id: panel
    nombre: "isla"
    ancho: 360
    arriba: 200
    Column {
        padding: 20
        spacing: Tema.entrePartes
        Letra { text: "Nombre de la isla"; tamano: Tema.letraGrande; fuerte: true }
        Campo {
            width: panel.ancho - 2 * parent.padding
            texto: Lienzo.nombrando?.nombre ?? ""
            vacio: "Escribilo y dale Enter"
            entrada.maximumLength: 24 // el motor corta en lo mismo
            onAceptado: { Lienzo.isla("nombrar", Lienzo.nombrando.id, { nombre: texto }); Motor.panel = ""; }
            Component.onCompleted: { entrada.forceActiveFocus(); entrada.selectAll(); }
        }
    }
}
