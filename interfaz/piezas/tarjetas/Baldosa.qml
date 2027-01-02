// SPDX-License-Identifier: GPL-3.0-only
// Un cuadradito con ícono y nombre que hace algo al tocarlo.
import QtQuick
import qs.componentes
import qs.servicios

Rectangle {
    id: raiz
    property string pid
    property var c: null
    property bool seguro: false
    property string donde
    implicitWidth: donde === "fondo" ? 116 : 89 // suelta hay lugar para el nombre entero; en el panel entran cuatro por renglón
    implicitHeight: 62
    radius: Tema.radioCuadro
    color: seguro ? Qt.alpha(Tema.alerta, 0.35) : Qt.alpha(Tema.superficie, toque.containsMouse ? 1 : 0.6)
    Timer { id: olvidar; interval: Diseno.msSegundoToque; onTriggered: raiz.seguro = false }
    Column {
        anchors.centerIn: parent
        spacing: Tema.juntas
        Simbolo { anchors.horizontalCenter: parent.horizontalCenter; nombre: raiz.c?.icono?.() ?? raiz.c?.i ?? ""; implicitSize: 19; tinta: raiz.c?.activa?.() ? Tema.alerta : Tema.texto }
        Letra { anchors.horizontalCenter: parent.horizontalCenter; width: Math.min(implicitWidth, raiz.width - 6); text: raiz.seguro ? "¿Seguro?" : raiz.c?.t?.() ?? raiz.c?.n ?? ""; tamano: Tema.letraMini }
    }
    MouseArea { id: toque; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { if (raiz.c.pregunta && !raiz.seguro) { raiz.seguro = true; olvidar.restart(); return; } raiz.seguro = false; Catalogo.usar(raiz.pid); } onDoubleClicked: {} /* uno solo, ver Boton */ }
}
