// SPDX-License-Identifier: GPL-3.0-only
// La hora en otras ciudades. Las diferencias salen de las zonas horarias del sistema: no hay que saber quién adelanta el reloj en verano.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.componentes
import qs.servicios

Column {
    id: raiz
    property string pid
    property var o: ({})
    property color tinta: Tema.acento
    property bool suma: false // buscando una ciudad para agregar
    property var todas: []    // { n: nombre, z: zona }
    property var corre: ({})  // zona -> minutos de diferencia con la hora universal
    readonly property var deFabrica: ["Madrid", "Nueva York", "Tokio"]
    readonly property var puestas: { const g = Piezas.suyo(pid).ciudades; return Array.isArray(g) ? g : deFabrica; }
    readonly property var lista: puestas.map(n => todas.find(c => c.n === n)).filter(c => c)
    readonly property var halladas: suma && buscar.texto.trim() ? todas.filter(c => !puestas.includes(c.n) && Catalogo.llano(c.n).includes(Catalogo.llano(buscar.texto.trim()))).slice(0, muestra) : []
    readonly property int muestra: 4
    readonly property int deDia: 7    // desde qué hora se dibuja el sol y no la luna
    readonly property int deNoche: 20
    function poner(l: var): void { Piezas.guardar(pid, { ciudades: l }); }
    function sumar(c: var): void { if (!c) return; poner([...puestas, c.n]); buscar.texto = ""; suma = false; }
    width: 250
    spacing: 4
    SystemClock { id: reloj; precision: SystemClock.Minutes }
    FileView { path: Quickshell.shellPath("../datos/piezas/ciudades.json"); onLoaded: { raiz.todas = JSON.parse(text()); } }
    Process {
        id: zonas
        command: ["sh", "-c", 'for z; do echo "$z $(TZ=$z date +%z)"; done', "horyzon", ...new Set(raiz.lista.map(c => c.z))]
        stdout: StdioCollector { onStreamFinished: raiz.corre = Object.assign({}, ...text.trim().split("\n").map(l => { const [z, d] = l.split(" "); return { [z]: (d[0] === "-" ? -1 : 1) * (60 * d.slice(1, 3) + +d.slice(3)) }; })) }
    }
    // Alguien adelanta o atrasa el reloj siempre a una hora en punto.
    readonly property string pregunta: lista.map(c => c.z).join() + reloj.hours
    onPreguntaChanged: if (lista.length) zonas.running = true
    Repeater {
        model: raiz.lista
        Item {
            id: fila
            required property var modelData
            required property int index
            readonly property int dif: (raiz.corre[modelData.z] ?? 0) + reloj.date.getTimezoneOffset() // minutos con esta PC
            readonly property date alla: new Date(reloj.date.getTime() + dif * 60000)
            readonly property int dias: Math.round((new Date(alla.getFullYear(), alla.getMonth(), alla.getDate()) - new Date(reloj.date.getFullYear(), reloj.date.getMonth(), reloj.date.getDate())) / Cielo.msDia)
            readonly property string cuanto: dif ? (dif > 0 ? "+" : "−") + Math.floor(Math.abs(dif) / 60) + (dif % 60 ? ":" + String(Math.abs(dif) % 60).padStart(2, "0") : "") + " h" : "misma hora"
            visible: modelData.z in raiz.corre
            width: raiz.width; height: 38
            HoverHandler { id: zona }
            Simbolo { id: cielo; anchors.verticalCenter: parent.verticalCenter; nombre: fila.alla.getHours() >= raiz.deDia && fila.alla.getHours() < raiz.deNoche ? "weather-clear-symbolic" : "weather-clear-night-symbolic"; tinta: raiz.tinta }
            Column {
                anchors { left: cielo.right; leftMargin: 10; right: hora.left; rightMargin: 6; verticalCenter: parent.verticalCenter }
                Letra { width: parent.width; text: fila.modelData.n }
                Letra { visible: raiz.o.detalle !== "no"; text: fila.cuanto + (fila.dias > 0 ? " · mañana" : fila.dias < 0 ? " · ayer" : ""); tamano: Tema.letraMini; color: Tema.tenue }
            }
            Letra { id: hora; visible: !sacar.visible; anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: fila.alla.toLocaleString(Qt.locale("es_AR"), raiz.o.formato === "12" ? "h:mm ap" : "HH:mm"); tamano: Tema.letraPanel; fuerte: true }
            Boton { id: sacar; visible: raiz.suma; anchors { right: parent.right; verticalCenter: parent.verticalCenter } onTocado: raiz.poner(raiz.puestas.filter(n => n !== fila.modelData.n)); Simbolo { nombre: "user-trash-symbolic"; implicitSize: 14; tinta: Tema.tenue } }
        }
    }
    Boton { visible: !raiz.suma; onTocado: { raiz.suma = true; buscar.entrada.forceActiveFocus(); } Letra { text: raiz.lista.length ? "Cambiar las ciudades" : "Agregar una ciudad"; tamano: Tema.letraChica; color: Tema.tenue } }
    Row {
        visible: raiz.suma
        spacing: 4
        Campo { id: buscar; width: raiz.width - listo.width - 4; implicitHeight: Tema.altoFila; vacio: "Buscar una ciudad"; onAceptado: raiz.sumar(raiz.halladas[0]) }
        Boton { id: listo; implicitHeight: Tema.altoFila; onTocado: { raiz.suma = false; buscar.texto = ""; } Letra { text: "Listo" } }
    }
    Repeater { model: raiz.halladas; Fila { required property var modelData; width: raiz.width; icono: "list-add-symbolic"; texto: modelData.n; onTocado: raiz.sumar(modelData) } }
}
