// SPDX-License-Identifier: GPL-3.0-only
// El grupo sin bordes que se está usando, si lo hay: qué parte del plano se ve, dónde está cada ventana y las islas.
// La cuenta la lleva el motor (nucleo/src/ventanas/lienzo.hpp); acá se pasa del plano a la pantalla y se le pide.
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: raiz
    readonly property var grupo: Motor.escritorios.find(e => e.foco && e.lienzo) ?? null
    readonly property bool hay: grupo !== null
    readonly property var pantalla: [...Quickshell.screens].find(s => s.name === grupo?.salida) ?? null
    readonly property var ventanas: grupo?.lienzo.ventanas ?? []
    readonly property var islas: grupo?.lienzo.islas ?? []
    readonly property var camara: hay && Motor.camara?.workspace_id === grupo.id ? Motor.camara : grupo?.lienzo.camara ?? ({ x: 0, y: 0, zoom: 1 })
    readonly property real zoom: camara.zoom
    readonly property rect vista: Qt.rect(camara.x, camara.y, (pantalla?.width ?? 1) / zoom, (pantalla?.height ?? 1) / zoom)
    property var nombrando: null // la isla a la que se le está cambiando el nombre (Isla.qml)

    function isla(que: string, id: real, datos: var): void { Motor.pedir("isla", Object.assign({ que, id }, datos ?? {})); }
    function mirar(x: real, y: real, suave: bool): void { isla("mirar", grupo.id, { x, y, suave }); }
    function juntar(c: rect, l: var): rect {
        for (const v of l) { const x = Math.min(c.x, v.x), y = Math.min(c.y, v.y); c = Qt.rect(x, y, Math.max(c.right, v.x + v.ancho) - x, Math.max(c.bottom, v.y + v.alto) - y); }
        return c;
    }
    readonly property rect todo: juntar(juntar(vista, ventanas), islas) // lo que tiene que entrar en el mapa
    // Lo que se le suma al menú del clic derecho en lo vacío.
    function opciones(): var {
        return !hay ? [] : [
            { t: "Hacer una isla con lo que se ve", i: "list-add-symbolic", f: () => isla("nueva", grupo.id) },
            { t: "Ver todo, o volver", i: "zoom-fit-best-symbolic", f: () => isla("todo", grupo.id) }];
    }
    function menu(i: var, x: real, y: real): void {
        Motor.panel = "";
        Motor.menu = { pantalla, x, y, lista: [
            { t: "Cambiar el nombre", i: "document-edit-symbolic", f: () => { nombrando = i; Motor.panel = "isla"; } },
            { t: "Ver la isla entera", i: "zoom-fit-best-symbolic", f: () => isla("ver", i.id) },
            { t: "Deshacer la isla", i: "edit-undo-symbolic", f: () => isla("deshacer", i.id) }] };
    }
}
