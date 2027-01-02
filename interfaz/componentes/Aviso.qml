// SPDX-License-Identifier: GPL-3.0-only
import QtQuick
import qs.servicios

Vidrio {
    id: raiz
    required property var aviso
    property alias encima: zona.hovered
    signal cerrado
    readonly property int dibujoLado: 40
    readonly property int margen: 12
    implicitHeight: Math.max(columna.implicitHeight, 44) + 2 * margen
    border.color: aviso?.urgency === 2 ? Tema.alerta : Tema.borde
    HoverHandler { id: zona }
    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: e => { if (e.button === Qt.LeftButton) Avisos.usar(raiz.aviso); else raiz.cerrado(); } }
    readonly property bool simple: (aviso?.appIcon ?? "").endsWith("-symbolic")
    Simbolo { visible: raiz.simple && !foto.visible; nombre: raiz.simple ? raiz.aviso.appIcon : "alarm-symbolic"; tinta: Tema.acento; implicitSize: 24; x: raiz.margen + (raiz.dibujoLado - 24) / 2; y: x }
    Icono { id: dibujo; visible: !foto.visible && !raiz.simple; nombre: raiz.simple ? "" : raiz.aviso?.appIcon || raiz.aviso?.desktopEntry || "dialog-information"; implicitSize: raiz.dibujoLado; x: raiz.margen; y: raiz.margen }
    Image { id: foto; visible: status === Image.Ready; source: raiz.aviso?.image ?? ""; width: raiz.dibujoLado; height: raiz.dibujoLado; x: raiz.margen; y: raiz.margen; fillMode: Image.PreserveAspectCrop; sourceSize { width: 2 * raiz.dibujoLado; height: 2 * raiz.dibujoLado } }
    Column {
        id: columna
        anchors { left: dibujo.right; right: parent.right; top: parent.top; margins: raiz.margen }
        spacing: 3
        Text { width: parent.width - 22 /* la cruz */; elide: Text.ElideRight; text: raiz.aviso?.summary ?? ""; textFormat: Text.PlainText; color: Tema.texto; font { family: Tema.letra; pixelSize: Tema.letraMedia; weight: Font.DemiBold } }
        Text { width: parent.width; visible: text; text: Avisos.sinImagenes(raiz.aviso?.body ?? ""); textFormat: Text.StyledText; wrapMode: Text.Wrap; maximumLineCount: 4; elide: Text.ElideRight; color: Tema.tenue; font { family: Tema.letra; pixelSize: Tema.letraNormal } }
        Flow { // los que no entran pasan abajo: antes se salían del aviso y no se podían tocar
            width: parent.width
            visible: acciones.count > 0
            spacing: Tema.juntas
            topPadding: 4
            Repeater {
                id: acciones
                model: (raiz.aviso?.actions ?? []).filter(a => a.identifier !== "default" && a.text)
                Boton { required property var modelData; activo: true; onTocado: { modelData.invoke(); if (typeof raiz !== "undefined") raiz.cerrado(); /* si no es de los que se quedan, ya se borró solo */ } Text { width: Math.min(implicitWidth, columna.width - 2 * parent.parent.aire); elide: Text.ElideRight; text: parent.parent.modelData.text; textFormat: Text.PlainText; color: Tema.texto; font { family: Tema.letra; pixelSize: Tema.letraNormal } } }
            }
        }
    }
    Boton { visible: zona.hovered; anchors { right: parent.right; top: parent.top; margins: 5 } onTocado: raiz.cerrado(); Simbolo { nombre: "window-close-symbolic"; implicitSize: 13; tinta: Tema.tenue } }
}
