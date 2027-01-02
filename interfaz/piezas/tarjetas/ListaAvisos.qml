// SPDX-License-Identifier: GPL-3.0-only
import QtQuick
import qs.componentes
import qs.servicios

Item {
    id: raiz
    property string donde
    readonly property int cabecera: 38 // el título y los botones
    property real alto: 0 // lo pone el menú grande, para llegar hasta abajo
    implicitWidth: 386
    implicitHeight: Math.max(alto, donde === "menu" && alto ? 0 : 150, Math.min(lista.contentHeight + raiz.cabecera + 2, donde === "fondo" ? 420 : 620))
    Letra { x: 8; y: 5; text: "Avisos"; tamano: Tema.letraGrande; fuerte: true }
    Row {
        anchors.right: parent.right
        spacing: 4
        Boton { activo: Avisos.noMolestar; onTocado: Avisos.noMolestar = !Avisos.noMolestar; Letra { text: "No molestar" } }
        Boton { onTocado: Avisos.vaciar(); Letra { text: "Vaciar"; color: Tema.tenue } }
    }
    Letra { visible: !lista.count; anchors.centerIn: parent; text: "No hay avisos"; color: Tema.tenue }
    ListView {
        id: lista
        anchors { fill: parent; topMargin: raiz.cabecera }
        model: Avisos.todos
        clip: true
        spacing: Tema.juntas
        delegate: Aviso { required property var modelData; aviso: modelData; width: lista.width; onCerrado: modelData.dismiss() }
    }
}
