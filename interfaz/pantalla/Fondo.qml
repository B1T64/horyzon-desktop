// SPDX-License-Identifier: GPL-3.0-only
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.servicios

PanelWindow {
    id: raiz
    required property var modelData
    screen: modelData
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "horyzon-fondo"
    color: Tema.fondo
    Rectangle { anchors.fill: parent; gradient: Gradient { GradientStop { position: 0; color: Tema.fondo } GradientStop { position: 1; color: Qt.tint(Tema.fondo, Qt.alpha(Tema.acento, 0.35)) } } }
    // Dos imágenes: la nueva aparece sobre la vieja recién cuando terminó de cargar, y la vieja se suelta.
    property bool turno: false
    readonly property string pedida: Tema.fondoPantalla
    readonly property int rota: Fondos.cada // despierta el cambio automático y los colores
    onPedidaChanged: poner()
    Component.onCompleted: poner()
    function poner(): void { const i = turno ? a : b; if (pedida) i.source = pedida; else if (!Motor.ajustes.fondo) { a.source = ""; b.source = ""; } }
    property bool puesto: false
    function lista(i: Item): void { turno = i === b; puesto = true; }
    component Capa: Image {
        anchors.fill: parent
        asynchronous: true
        cache: false
        fillMode: Image.PreserveAspectCrop
        sourceSize { width: raiz.screen.width; height: raiz.screen.height }
        onStatusChanged: if (status === Image.Ready) raiz.lista(this)
        Behavior on opacity { enabled: raiz.puesto; NumberAnimation { duration: 600; easing.type: Easing.InOutQuad } }
        onOpacityChanged: if (opacity === 0) source = ""
    }
    Capa { id: a; opacity: raiz.turno ? 0 : 1 }
    Capa { id: b; opacity: raiz.turno ? 1 : 0 }
    // IDEA del clic derecho en el escritorio de KDE.
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.RightButton
        onClicked: e => { Motor.panel = ""; Motor.menu = { pantalla: raiz.screen, x: e.x, y: e.y, lista: [
            ...(Motor.cerrada ? [{ t: "Volver a abrir " + Motor.cerrada, i: "edit-undo-symbolic", f: () => Motor.pedir("reabrir") }] : []),
            { t: "Acomodar ventanas", i: "view-dual-symbolic", f: () => { Motor.panel = "acomodar"; } },
            ...(Motor.niri ? [{ t: "Ordenar todo por tipo", i: "view-grid-symbolic", f: () => Motor.pedir("ordenar") }] : []),
            { t: "Editar el escritorio", i: "document-edit-symbolic", f: () => { Motor.panel = "editar"; } },
            { t: "Otro fondo", i: "preferences-desktop-wallpaper-symbolic", f: () => Fondos.otro() },
            { t: "Terminal", i: "utilities-terminal-symbolic", f: () => Motor.pedir("abrir", { id: "org.gnome.Ptyxis" }) },
            { t: "Archivos", i: "folder-symbolic", f: () => Motor.pedir("abrir", { id: "org.gnome.Nautilus" }) },
            { t: "Captura", i: "camera-photo-symbolic", f: () => Catalogo.capturar("foto") },
            { t: "Ajustes", i: "preferences-system-symbolic", f: () => { Motor.panel = "ajustes"; } }] }; }
    }
}
