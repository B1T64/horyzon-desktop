// SPDX-License-Identifier: GPL-3.0-only
// El menú del clic derecho en el fondo y en lo vacío de la barra: a la barra se llega aunque las ventanas tapen todo.
// IDEA del clic derecho en el escritorio de KDE.
pragma Singleton
import Quickshell

Singleton {
    function menu(pantalla: var, x: real, y: real): void {
        Motor.panel = "";
        Motor.menu = { pantalla, x, y, lista: [
            ...(Motor.cerrada ? [{ t: "Volver a abrir " + Motor.cerrada, i: "edit-undo-symbolic", f: () => Motor.pedir("reabrir") }] : []),
            ...Lienzo.opciones(),
            { t: "Acomodar ventanas", i: "view-dual-symbolic", f: () => { Motor.panel = "acomodar"; } },
            { t: "Ordenar todo por tipo", i: "view-grid-symbolic", f: () => Motor.pedir("ordenar") },
            { t: "Editar el escritorio", i: "document-edit-symbolic", f: () => { Motor.panel = "editar"; } },
            { t: "Otro fondo", i: "preferences-desktop-wallpaper-symbolic", f: () => Fondos.otro() },
            { t: "Terminal", i: "utilities-terminal-symbolic", f: () => Motor.pedir("abrir", { id: "org.gnome.Ptyxis" }) },
            { t: "Archivos", i: "folder-symbolic", f: () => Motor.pedir("abrir", { id: "org.gnome.Nautilus" }) },
            { t: "Captura", i: "camera-photo-symbolic", f: () => Catalogo.capturar("foto") },
            { t: "Ajustes", i: "preferences-system-symbolic", f: () => { Motor.panel = "ajustes"; } }] };
    }
}
