// SPDX-License-Identifier: GPL-3.0-only
import QtQuick
import qs.servicios

Vidrio {
    id: raiz
    required property var aviso
    property alias encima: zona.hovered
    signal cerrado
    implicitHeight: Math.max(columna.implicitHeight, 44) + 24
    border.color: aviso?.urgency === 2 ? Tema.alerta : Tema.borde
    HoverHandler { id: zona }
    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: e => { if (e.button === Qt.LeftButton) Avisos.usar(raiz.aviso); else raiz.cerrado(); } }
    readonly property bool simple: (aviso?.appIcon ?? "").endsWith("-symbolic")
    Simbolo { visible: raiz.simple && !foto.visible; nombre: raiz.simple ? raiz.aviso.appIcon : "alarm-symbolic"; tinta: Tema.acento; implicitSize: 24; x: 20; y: 20 }
    Icono { id: dibujo; visible: !foto.visible && !raiz.simple; nombre: raiz.simple ? "" : raiz.aviso?.appIcon || raiz.aviso?.desktopEntry || "dialog-information"; implicitSize: 40; x: 12; y: 12 }
    Image { id: foto; visible: status === Image.Ready; source: raiz.aviso?.image ?? ""; width: 40; height: 40; x: 12; y: 12; fillMode: Image.PreserveAspectCrop; sourceSize { width: 80; height: 80 } }
    Column {
        id: columna
        anchors { left: dibujo.right; right: parent.right; top: parent.top; margins: 12 }
        spacing: 3
        Text { width: parent.width - 22; elide: Text.ElideRight; text: raiz.aviso?.summary ?? ""; textFormat: Text.PlainText; color: Tema.texto; font { family: Tema.letra; pixelSize: 14; weight: Font.DemiBold } }
        Text { width: parent.width; visible: text; text: Avisos.sinImagenes(raiz.aviso?.body ?? ""); textFormat: Text.StyledText; wrapMode: Text.Wrap; maximumLineCount: 4; elide: Text.ElideRight; color: Tema.tenue; font { family: Tema.letra; pixelSize: 13 } }
        Row {
            visible: acciones.count > 0
            spacing: 6
            topPadding: 4
            Repeater {
                id: acciones
                model: (raiz.aviso?.actions ?? []).filter(a => a.identifier !== "default" && a.text)
                Boton { required property var modelData; activo: true; onTocado: { modelData.invoke(); raiz.cerrado(); } Text { text: parent.parent.modelData.text; textFormat: Text.PlainText; color: Tema.texto; font { family: Tema.letra; pixelSize: 13 } } }
            }
        }
    }
    Boton { visible: zona.hovered; anchors { right: parent.right; top: parent.top; margins: 5 } onTocado: raiz.cerrado(); Simbolo { nombre: "window-close-symbolic"; implicitSize: 13; tinta: Tema.tenue } }
}
