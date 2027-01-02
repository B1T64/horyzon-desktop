// SPDX-License-Identifier: GPL-3.0-only
// Pedidos a internet. Un solo lugar, para que se vea fácil qué se conecta: clima, monedas y letras de canciones.
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    readonly property string prueba: Quickshell.env("HORYZON_RED") ?? "" // servidor de mentira para los guiones
    readonly property int msRenovar: 30 * 60 * 1000 // cada cuánto se vuelve a pedir lo que cambia solo: clima y dólar
    readonly property int bienHttp: 200
    // bien(json); mal() si no contestó o contestó cualquier cosa.
    function pedir(url: string, bien: var, mal: var): void {
        const x = new XMLHttpRequest();
        x.onreadystatechange = () => {
            if (x.readyState !== XMLHttpRequest.DONE) return;
            let r = null;
            try { if (x.status === bienHttp) r = JSON.parse(x.responseText); } catch (e) { }
            if (r !== null) bien(r); else if (mal) mal();
        };
        x.open("GET", prueba ? prueba + url.replace(/^https:\/\/[^/]+/, "") : url);
        x.send();
    }
}
