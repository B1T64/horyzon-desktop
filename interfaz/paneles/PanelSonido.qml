// SPDX-License-Identifier: GPL-3.0-only
// Todo lo del sonido, en su ícono: volumen, por dónde sale, micrófono y cada programa. IDEA de Sound Device Chooser y Volume Mixer (GNOME) y del de Plasma.
import QtQuick
import qs.componentes
import qs.servicios

Panel {
    nombre: "sonido"
    ancho: Tema.anchoUtil + 2 * 16
    lado: Qt.AlignRight
    Flickable {
        implicitHeight: todo.implicitHeight
        contentHeight: todo.implicitHeight
        clip: true
        Column {
            id: todo
            padding: 16
            spacing: Tema.juntas
            Letra { text: "Sonido"; tamano: Tema.letraGrande; fuerte: true; leftPadding: 10 }
            Repeater { model: Catalogo.cosas.sonido.partes; Pieza { required property string modelData; pid: modelData; donde: "menu" } }
        }
    }
}
