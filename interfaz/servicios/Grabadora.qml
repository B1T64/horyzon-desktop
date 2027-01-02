// SPDX-License-Identifier: GPL-3.0-only
// Graba la pantalla con wf-recorder, con el sonido de lo que se escucha (no el micrófono).
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire

Singleton {
    id: raiz
    property bool existe: false
    readonly property bool grabando: proceso.running
    property int segundos: 0
    readonly property string texto: Catalogo.reloj(segundos, false)
    property string archivo: ""
    readonly property int terminar: 15 // SIGTERM: grabar.sh cierra bien el archivo
    readonly property int sinLugar: 3 // con esto sale grabar.sh
    readonly property int ladoMinimo: 16 // píxeles: con menos, las placas no comprimen
    property var zona: null // el pedazo de pantalla que se graba; null = entera
    function alternar(): void { if (grabando) proceso.signal(terminar); else empezar(null); }
    function empezar(recorte: var): void {
        if (grabando) return;
        if (!existe) { Avisos.nota("Falta wf-recorder", "Volvé a correr el comando de instalación", "dialog-warning", false); return; }
        segundos = 0; archivo = "";
        const sonido = Pipewire.defaultAudioSink?.name ?? "";
        const carpeta = Quickshell.env("HORYZON_VIDEOS") ?? "";
        // Los videos llevan medidas pares.
        zona = recorte ? Qt.rect(recorte.x, recorte.y, Math.max(ladoMinimo, recorte.width & ~1), Math.max(ladoMinimo, recorte.height & ~1)) : null;
        proceso.command = [Quickshell.shellPath("grabar.sh"), carpeta, sonido, zona ? zona.x + "," + zona.y + " " + zona.width + "x" + zona.height : ""];
        proceso.running = true;
    }
    Process {
        id: proceso
        stdout: SplitParser { onRead: l => raiz.archivo = l }
        onExited: codigo => {
            if (codigo === raiz.sinLugar) Avisos.nota(raiz.archivo ? "Corté la grabación" : "No hay lugar para grabar", "Casi no queda espacio en el disco." + (raiz.archivo ? " Quedó guardada en " + raiz.archivo.replace(Quickshell.env("HOME"), "~") : ""), "dialog-warning-symbolic", true);
            else if (raiz.segundos < 1 && codigo !== 0) Avisos.nota("No se pudo grabar", "wf-recorder terminó con error " + codigo, "dialog-error", false);
            else Avisos.nota("Video guardado", raiz.archivo.replace(Quickshell.env("HOME"), "~"), "video-x-generic", false, () => Quickshell.execDetached(["xdg-open", raiz.archivo]));
        }
    }
    Timer { interval: 1000; repeat: true; running: raiz.grabando; onTriggered: raiz.segundos++ }
    Process { running: true; command: ["sh", "-c", "command -v wf-recorder"]; onExited: c => raiz.existe = c === 0 }
}
