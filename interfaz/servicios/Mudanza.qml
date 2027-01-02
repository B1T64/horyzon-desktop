// SPDX-License-Identifier: GPL-3.0-only
// Llevarse el escritorio en un archivo, y traer uno. Lo arma y lo revisa el motor (nucleo/src/mudanza.cpp); acá se elige el archivo y se cuenta qué trae.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: raiz
    property var trae: null // lo que tiene el archivo elegido, hasta que se decide
    property string dice: ""
    property bool mal: false
    property bool hayAnterior: false
    property bool tuyo: false // con lo escrito adentro de las piezas
    property string ruta: ""
    // Qué se elige en cada clase de pieza. Lo demás que guarda una pieza lo escribió la persona.
    readonly property var opciones: Object.assign({}, ...Object.keys(Catalogo.cosas).map(k => ({ [k]: Piezas.opciones(Catalogo.cosas[k]).map(o => o.k) })))

    function pedir(que: string, datos: var): void { Motor.pedir("mudar", Object.assign({ que, opciones }, datos ?? {})); }
    property bool sigue: false // recién se eligió un archivo: que Ajustes, al abrirse otra vez, no olvide la respuesta
    function mirar(): void { if (!sigue) { trae = null; dice = ""; mal = false; } sigue = false; pedir("ver", null); } // ¿hay uno anterior para volver?
    function guardar(): void { abrir(true); }
    function buscar(): void { abrir(false); }
    function abrir(si: bool): void { if (elegir.running) return; trae = null; dice = ""; elegir.guarda = si; elegir.running = true; Motor.panel = ""; } // el panel taparía la ventana de elegir
    function traer(): void { pedir("traer", { tuyo }); trae = null; }
    function dejar(): void { trae = null; }

    Process {
        id: elegir
        property bool guarda
        command: ["sh", "-c", 'd=$(xdg-user-dir DOCUMENTS); if [ "$1" = si ]; then exec zenity --file-selection --save --confirm-overwrite --title="Guardar mi escritorio" --filename="$d/mi-escritorio.horyzon"; else exec zenity --file-selection --title="Traer un escritorio" --filename="$d/" --file-filter="Escritorios de Horyzon | *.horyzon" --file-filter="Todos | *"; fi', "horyzon", guarda ? "si" : "no"]
        stdout: StdioCollector {
            onStreamFinished: {
                raiz.ruta = text.replace(/\n$/, "");
                raiz.sigue = true;
                Motor.panel = "ajustes";
                if (raiz.ruta) raiz.pedir(elegir.guarda ? "guardar" : "mirar", { ruta: raiz.ruta, tuyo: raiz.tuyo });
            }
        }
    }
    function cuantas(n: int, una: string, varias: string): string { return n === 1 ? "una " + una : n + " " + varias; }
    readonly property string cuenta: {
        if (!trae) return "";
        const r = ["Trae " + cuantas(trae.barra, "cosa en la barra", "cosas en la barra") + " y " + cuantas(trae.sueltas, "pieza suelta", "piezas sueltas") + "."];
        if (trae.otros.length) r.push("De otras personas: " + trae.otros.join(", ") + ". No corren hasta que las aceptes.");
        if (trae.nuevo) r.push("Lo hizo un Horyzon más nuevo que este: traigo lo que entiendo.");
        else if (trae.recortado) r.push("Hay cosas que no entiendo o que no se pueden traer, y las dejo afuera.");
        return r.join("\n");
    }
    function leer(m: var): void {
        hayAnterior = m.hayAnterior;
        mal = m.error !== "";
        if (mal) dice = m.error;
        else if (m.que === "mirar") trae = m.trae;
        else dice = ({ guardar: "Guardado en " + ruta.replace(Quickshell.env("HOME"), "~") + (m.sinFondo ? ". La foto de fondo no va: copiala aparte." : ""), traer: "Listo. Si no te gusta, podés volver al de antes.", volver: "Volvió el de antes." })[m.que] ?? dice;
    }
}
