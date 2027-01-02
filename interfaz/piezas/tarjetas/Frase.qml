// SPDX-License-Identifier: GPL-3.0-only
// Un refrán por día, siempre el mismo para la misma fecha. Están en datos/piezas/refranes.json: son populares, no tienen autor.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.componentes
import qs.servicios

Column {
    id: raiz
    property var o: ({})
    property color tinta: Tema.acento
    property var todas: []
    property int corrida: 0 // las que se pasaron a mano
    readonly property int dia: Math.floor(Piezas.fecha(Piezas.hoy).getTime() / Cielo.msDia)
    readonly property int salto: 37 // sin divisores en común con la cantidad: pasan todas antes de repetir, y dos días seguidos no son vecinas
    width: 300
    spacing: 8
    FileView { path: Quickshell.shellPath("../datos/piezas/refranes.json"); onLoaded: { raiz.todas = JSON.parse(text()); } }
    Letra { width: parent.width; wrapMode: Text.Wrap; text: raiz.todas.length ? raiz.todas[((raiz.dia + raiz.corrida) * raiz.salto) % raiz.todas.length] : ""; tamano: raiz.o.tamano ?? 18; fuerte: true; color: raiz.tinta }
    Boton { x: -8; seguido: true; onTocado: ++raiz.corrida; Letra { text: "Otro"; tamano: Tema.letraChica; color: Tema.tenue } }
}
