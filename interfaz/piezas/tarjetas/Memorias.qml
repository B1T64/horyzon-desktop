// SPDX-License-Identifier: GPL-3.0-only
// Las memorias USB: abrirlas y sacarlas.
import QtQuick
import Quickshell.Io
import qs.componentes
import qs.servicios

Column {
    id: discos
    property string donde
    property var lista: []
    readonly property bool hay: donde !== "menu" || lista.length > 0
    readonly property int msMirar: 5000
    spacing: 2
    Letra { visible: !discos.lista.length; text: "No hay ninguna memoria USB"; color: Tema.tenue }
    Process {
        id: mirar
        running: true
        command: ["lsblk", "-J", "-o", "PATH,LABEL,SIZE,HOTPLUG,MOUNTPOINT,FSTYPE,TYPE"]
        stdout: StdioCollector {
            onStreamFinished: {
                const plano = l => l.reduce((r, d) => r.concat([d], plano(d.children ?? [])), []);
                discos.lista = plano(JSON.parse(text).blockdevices).filter(d => d.hotplug && d.fstype && d.type !== "disk" || d.hotplug && d.mountpoint);
            }
        }
    }
    // Suelta en el escritorio tiene que enterarse sola de que enchufaste una.
    Timer { interval: discos.msMirar; repeat: true; running: discos.donde === "fondo" && !Motor.completa; onTriggered: mirar.running = true }
    Repeater {
        model: discos.lista
        Row {
            id: disco
            required property var modelData
            Fila {
                width: Tema.anchoUtil - sacarla.width
                icono: "drive-removable-media-symbolic"
                texto: (disco.modelData.label || "Memoria USB") + "  " + disco.modelData.size
                detalle: ""
                onTocado: Motor.correr(["sh", "-c", 'm=$2; [ -n "$m" ] || { udisksctl mount --no-user-interaction -b "$1"; m=$(lsblk -no MOUNTPOINT "$1"); }; xdg-open "$m"', "horyzon", disco.modelData.path, disco.modelData.mountpoint ?? ""])
            }
            Boton { id: sacarla; width: 40; height: Tema.altoFila; onTocado: { sacar.command = ["sh", "-c", 'udisksctl unmount --no-user-interaction -b "$1" && udisksctl power-off --no-user-interaction -b "$1"', "horyzon", disco.modelData.path]; sacar.running = true; } Simbolo { nombre: "media-eject-symbolic" } }
        }
    }
    Process { id: sacar; onExited: c => { Avisos.nota(c === 0 ? "Ya la podés sacar" : "No se pudo expulsar", c === 0 ? "" : "Algún programa la está usando", "drive-removable-media", false); mirar.running = true; } }
}
