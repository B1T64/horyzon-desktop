// SPDX-License-Identifier: GPL-3.0-only
// Una pieza del catálogo, dibujada según dónde está: en la barra, suelta en el escritorio (con recuadro) o adentro de un menú.
import QtQuick
import Quickshell
import qs.servicios

Item {
    id: raiz
    required property string pid
    property string donde: "barra" // barra, fondo, menu
    property var mesa: null        // el modo de edición, si se está editando
    property bool enCatalogo: false   // la fotito del catálogo: no sale a internet
    property real libre: 420       // cuánto se puede estirar
    property string salida: ""     // en qué pantalla está
    readonly property bool edita: mesa !== null
    readonly property var c: Catalogo.de(pid)
    readonly property bool barra: donde === "barra"
    readonly property string archivo: !c ? "" : barra ? (c.barra ?? "BotonBarra") : c.tarjeta ?? (c.on ? "Interruptor" : c.app ? "Programa" : c.f || c.panel && !c.barra ? "Baldosa" : c.barra ?? "")
    readonly property var elegidas: Piezas.elegidas(pid, c) // lo que se eligió con el clic derecho
    readonly property bool vidrio: donde === "fondo" && !(c?.sinVidrio) && archivo !== "Programa" && elegidas.recuadro !== "no"
    readonly property bool tira: !barra && archivo.startsWith("Barra") // una de la barra, suelta
    readonly property int borde: !vidrio ? 0 : tira ? 5 : archivo === "Interruptor" || archivo === "Baldosa" ? 0 : 14
    // Si no tiene nada para mostrar (no suena música, nada grabando) no ocupa lugar; editando se ve su ícono para poder agarrarla.
    readonly property bool llena: adentro.item !== null && (adentro.item.hay ?? true)
    readonly property bool esta: c !== null && (c.si?.() ?? true) && (llena || edita) // lo que esta PC no tiene (batería, bluetooth) no se ve ni editando
    visible: esta
    implicitWidth: (llena ? adentro.width : hueco.implicitWidth) + 2 * borde
    implicitHeight: (llena ? adentro.height : hueco.implicitHeight) + 2 * borde
    width: implicitWidth
    height: implicitHeight

    Vidrio { visible: raiz.vidrio; anchors.fill: parent; radius: raiz.tira ? height / 2 : raiz.archivo === "Interruptor" ? Tema.radioTarjeta : raiz.archivo === "Baldosa" ? Tema.radioCuadro : Tema.radio }
    Loader {
        id: adentro
        x: raiz.borde; y: raiz.borde
        visible: raiz.llena
        source: raiz.archivo ? "../piezas/" + (/^B(arra|otonB)/.test(raiz.archivo) ? "barra/" : "tarjetas/") + raiz.archivo + ".qml" : ""
        onLoaded: {
            const i = item;
            if ("pid" in i) i.pid = Qt.binding(() => raiz.pid);
            if ("c" in i) i.c = Qt.binding(() => raiz.c);
            if ("libre" in i) i.libre = Qt.binding(() => raiz.libre);
            if ("salida" in i) i.salida = Qt.binding(() => raiz.salida);
            if ("enCatalogo" in i) i.enCatalogo = Qt.binding(() => raiz.enCatalogo);
            if ("edita" in i) i.edita = Qt.binding(() => raiz.edita);
            if ("donde" in i) i.donde = Qt.binding(() => raiz.donde);
            if ("o" in i) i.o = Qt.binding(() => raiz.elegidas);
            if ("tinta" in i && raiz.c?.tinta) i.tinta = Qt.binding(() => Piezas.tinta(raiz.elegidas.color));
            for (const k in raiz.c?.p ?? {}) if (k in i) i[k] = raiz.c.p[k];
        }
    }
    Boton { id: hueco; visible: raiz.edita && !raiz.llena; opacity: 0.55; Simbolo { nombre: raiz.c?.i ?? "" } }
    property bool _cuenta: false
    function contar(si: bool): void { if (si !== _cuenta) { _cuenta = si; Motor.detallan += si ? 1 : -1; } }
    readonly property bool mide: !!c?.mide && (!barra || !!c.dato)
    onMideChanged: contar(mide)
    Component.onCompleted: contar(mide)
    Component.onDestruction: contar(false)
}
