// SPDX-License-Identifier: GPL-3.0-only
// Qué hay que tomar y a qué hora. Avisa solo (Recordatorios.qml) y se marca con un clic.
import QtQuick
import qs.componentes
import qs.servicios

Column {
    id: raiz
    property color tinta: Tema.acento
    property bool mal: false // lo último escrito no se entendió
    readonly property int horas: 24
    readonly property int minutos: 60
    width: 270
    spacing: Tema.juntas
    // "8 Enalapril", "20:30 Vitamina"
    function agregar(t: string): void {
        const m = t.trim().match(/^(\d{1,2})(?:[:.](\d{2}))?\s*(?:hs?\.?\s+|\s)(.+)$/i);
        mal = !m || +m[1] >= horas || +(m[2] ?? 0) >= minutos;
        if (mal) return;
        const h = m[1].padStart(2, "0") + ":" + (m[2] ?? "00"), n = m[3].trim();
        Piezas.guardar("remedios", { lista: [...Recordatorios.remedios.filter(r => r.n !== n || r.h !== h), { n, h, tomado: h < Recordatorios.hora ? Piezas.hoy : "" }] }); // si la hora ya pasó, empieza mañana
        campo.texto = "";
    }
    Letra { text: "Remedios de hoy"; tamano: Tema.letraGrande; fuerte: true }
    Repeater {
        model: Recordatorios.remedios
        Item {
            id: fila
            required property var modelData
            readonly property bool listo: modelData.tomado === Piezas.hoy
            readonly property bool tarde: !listo && modelData.h <= Recordatorios.hora
            width: raiz.width; height: Tema.altoPieza
            HoverHandler { id: zona }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Recordatorios.tomado(fila.modelData, !fila.listo) }
            Simbolo { id: marca; anchors.verticalCenter: parent.verticalCenter; nombre: fila.listo ? "checkbox-checked-symbolic" : "checkbox-symbolic"; tinta: fila.listo ? raiz.tinta : fila.tarde ? Tema.alerta : Tema.tenue }
            Letra { id: cuando; anchors { left: marca.right; leftMargin: 10; verticalCenter: parent.verticalCenter } text: fila.modelData.h; fuerte: true; color: fila.tarde ? Tema.alerta : Tema.texto }
            Letra { anchors { left: cuando.right; leftMargin: 10; right: parent.right; rightMargin: 24; verticalCenter: parent.verticalCenter } text: fila.modelData.n; color: fila.listo ? Tema.tenue : Tema.texto }
            Boton { visible: zona.hovered; anchors { right: parent.right; rightMargin: -8; verticalCenter: parent.verticalCenter } onTocado: Piezas.guardar("remedios", { lista: Recordatorios.remedios.filter(r => r !== fila.modelData) }); Simbolo { nombre: "user-trash-symbolic"; implicitSize: 14; tinta: Tema.tenue } }
        }
    }
    Campo { id: campo; width: raiz.width; implicitHeight: Tema.altoFila; vacio: "Hora y cuál: 20:30 Vitamina"; onAceptado: raiz.agregar(texto) }
    Letra { visible: raiz.mal && campo.texto !== ""; text: "Primero la hora: 20:30 Vitamina"; tamano: Tema.letraChica; color: Tema.alerta }
}
