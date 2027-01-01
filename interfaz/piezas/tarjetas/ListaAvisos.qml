// SPDX-License-Identifier: GPL-3.0-only
import QtQuick
import qs.componentes
import qs.servicios

Item {
    id: raiz
    property string donde
    property real alto: 0 // lo pone el menú grande, para llegar hasta abajo
    implicitWidth: 386
    implicitHeight: Math.max(alto, donde === "menu" && alto ? 0 : 150, Math.min(lista.contentHeight + 40, donde === "fondo" ? 420 : 620))
    Letra { x: 8; y: 5; text: "Avisos"; tamano: 15; fuerte: true }
    Row {
        anchors.right: parent.right
        spacing: 4
        Boton { activo: Avisos.noMolestar; onTocado: Avisos.noMolestar = !Avisos.noMolestar; Letra { text: "No molestar" } }
        Boton { onTocado: Avisos.vaciar(); Letra { text: "Vaciar"; color: Tema.tenue } }
    }
    Letra { visible: !lista.count; anchors.centerIn: parent; text: "No hay avisos"; color: Tema.tenue }
    ListView {
        id: lista
        anchors { fill: parent; topMargin: 38 }
        model: Avisos.lista
        clip: true
        spacing: 6
        delegate: Aviso { required property var modelData; aviso: modelData; width: lista.width; onCerrado: modelData.dismiss() }
    }
}
