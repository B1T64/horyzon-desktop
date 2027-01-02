// SPDX-License-Identifier: GPL-3.0-only
// Cosas para hacer todos los días: un redondel por día de la semana, y cuántos días seguidos van.
import QtQuick
import qs.componentes
import qs.servicios

Column {
    id: raiz
    property string pid
    property var o: ({})
    property color tinta: Tema.acento
    readonly property var lista: { const g = Piezas.suyo(pid).lista; return Array.isArray(g) ? g.filter(h => typeof h?.n === "string" && Array.isArray(h.dias)) : []; } // { n: nombre, dias: ["2027-01-02", …] }
    readonly property int atras: 7
    readonly property int guarda: 400 // días que se guardan de cada uno: más de un año de racha
    readonly property var dias: Array.from({ length: atras }, (_, i) => Piezas.haceDias(atras - 1 - i))
    function poner(l: var): void { Piezas.guardar(pid, { lista: l }); }
    function tocar(i: int, dia: string): void {
        poner(lista.map((h, k) => k !== i ? h : { n: h.n, dias: h.dias.includes(dia) ? h.dias.filter(d => d !== dia) : [...h.dias, dia].sort().slice(-guarda) }));
    }
    // Hoy todavía no corta la racha: el día no terminó.
    function racha(h: var): int { let n = h.dias.includes(Piezas.hoy) ? 0 : 1; const desde = n; while (h.dias.includes(Piezas.haceDias(n))) ++n; return n - desde; }
    width: 300
    spacing: Tema.juntas
    Item {
        width: parent.width; height: 18
        Letra { text: "Todos los días"; tamano: Tema.letraGrande; fuerte: true }
        Row { anchors { right: parent.right; rightMargin: 34 } Repeater { model: raiz.dias; Letra { required property string modelData; width: 20; horizontalAlignment: Text.AlignHCenter; text: "DLMMJVS"[Piezas.fecha(modelData).getDay()]; tamano: Tema.letraMini; color: modelData === Piezas.hoy ? raiz.tinta : Tema.tenue } } }
    }
    Repeater {
        model: raiz.lista
        Item {
            id: fila
            required property var modelData
            required property int index
            readonly property int van: raiz.racha(modelData)
            width: raiz.width; height: Tema.altoPieza
            HoverHandler { id: zona }
            Letra { anchors { left: parent.left; right: puntos.left; rightMargin: 8; verticalCenter: parent.verticalCenter } text: fila.modelData.n }
            Row {
                id: puntos
                anchors { right: parent.right; rightMargin: 34; verticalCenter: parent.verticalCenter }
                Repeater {
                    model: raiz.dias
                    Item {
                        id: punto
                        required property string modelData
                        readonly property bool hecho: fila.modelData.dias.includes(modelData)
                        width: 20; height: Tema.altoPieza
                        Rectangle { anchors.centerIn: parent; width: 14; height: width; radius: width / 2; color: punto.hecho ? raiz.tinta : toque.containsMouse ? Tema.sobre : "transparent"; border { width: 2; color: punto.hecho || punto.modelData === Piezas.hoy ? raiz.tinta : Qt.alpha(Tema.texto, 0.2) } }
                        MouseArea { id: toque; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: raiz.tocar(fila.index, punto.modelData) }
                    }
                }
            }
            Letra { visible: !sacar.visible; anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: fila.van; fuerte: true; color: fila.van ? raiz.tinta : Tema.tenue }
            Boton { id: sacar; visible: zona.hovered; anchors { right: parent.right; rightMargin: -8; verticalCenter: parent.verticalCenter } onTocado: raiz.poner(raiz.lista.filter((_, i) => i !== fila.index)); Simbolo { nombre: "user-trash-symbolic"; implicitSize: 14; tinta: Tema.tenue } }
        }
    }
    Campo { width: raiz.width; implicitHeight: Tema.altoFila; vacio: raiz.lista.length ? "Agregar y Enter" : "Leer, entrenar, guitarra…"; onAceptado: { if (texto.trim()) raiz.poner([...raiz.lista, { n: texto.trim(), dias: [] }]); texto = ""; } }
}
