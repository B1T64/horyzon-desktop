// SPDX-License-Identifier: GPL-3.0-only
// La lista de atajos, sacada de la misma configuración que los define: no se pueden desactualizar.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.componentes
import qs.servicios

Panel {
    nombre: "atajos"
    ancho: 1180
    arriba: 64
    Item {
        id: todo
        property var leidos: []
        readonly property int renglon: 356
        readonly property int cuantas: Math.max(1, Math.min(3, Math.floor((width - 48 + filas.spacing) / (renglon + filas.spacing)))) // columnas que entran en esta pantalla
        readonly property var grupos: { // cada grupo va a la columna más corta
            const altos = Array(cuantas).fill(0);
            return leidos.map(g => { const c = altos.indexOf(Math.min(...altos)); altos[c] += g.l.length + 2; return Object.assign({ c }, g); });
        }
        readonly property string busca: Catalogo.llano(campo.texto)
        // En minúscula: niri y Hyprland no escriben igual las mismas teclas.
        readonly property var teclas: ({ mod: "Windows", super: "Windows", shift: "Mayús", ctrl: "Ctrl", alt: "Alt", return: "Enter", escape: "Esc", space: "Espacio", left: "←", right: "→", up: "↑", down: "↓", comma: ",", period: ".", print: "Impr Pant", grave: "|", delete: "Supr",
            mouseleft: "Clic", "mouse:272": "Clic", "mouse:273": "Clic derecho", "mouse:274": "Clic de la rueda", wheelscrollup: "Rueda ↑", wheelscrolldown: "Rueda ↓", mouse_down: "Rueda ↑", mouse_up: "Rueda ↓" })
        function tecla(x: string): string { return teclas[x.toLowerCase()] ?? x; }
        implicitHeight: 860
        // "// == Nombre" ("# ==" en Hyprland) empieza un grupo. El nombre del atajo es su título o el comentario del final del renglón; en Hyprland, el texto de bindd.
        function leer(t: string): void {
            const r = [];
            for (const l of t.split("\n")) {
                const suelto = /^\s*(?:\/\/|#) \+ (.+?): (.+)/.exec(l); // los que no son de la configuración
                const g = /^\s*(?:\/\/|#) == (.+)/.exec(l), h = /^bindm?d = ([^,]*), ([^,]+), ([^,]+),/.exec(l), a = /^\s*([\w+]+)\s.*?(?:hotkey-overlay-title="([^"]+)"|\{.*\}\s*\/\/ (.+)$)/.exec(l);
                if (g) r.push({ n: g[1], l: [] });
                else if (suelto && r.length) r[r.length - 1].l.push({ k: [suelto[1]], t: suelto[2] });
                else if (h && r.length) r[r.length - 1].l.push({ k: [...h[1].split(" ").filter(x => x), h[2]].map(tecla), t: h[3] });
                else if (a && r.length) r[r.length - 1].l.push({ k: a[1].split("+").map(tecla), t: a[2] ?? a[3] });
            }
            leidos = r.filter(g => g.l.length);
        }
        FileView { path: Quickshell.shellPath(Motor.niri ? "../niri/horyzon.kdl" : "../hyprland/horyzon.conf"); onLoaded: todo.leer(text()) }
        Letra { x: 24; y: 24; text: "Atajos"; tamano: Tema.letraPanel; fuerte: true }
        Campo { id: campo; anchors { right: parent.right; top: parent.top; margins: 18 } width: 320; vacio: "Buscar un atajo"; Component.onCompleted: entrada.forceActiveFocus() }
        Flickable {
            anchors { fill: parent; topMargin: 76; leftMargin: 24; rightMargin: 24; bottomMargin: 16 }
            contentHeight: filas.height
            clip: true
            Row {
                id: filas
                spacing: 32
                Repeater {
                    model: todo.cuantas
                    Column {
                        id: columna
                        required property int index
                        spacing: 22
                        Repeater {
                            model: todo.grupos.filter(g => g.c === columna.index)
                            Column {
                                id: grupo
                                required property var modelData
                                readonly property var lista: modelData.l.filter(a => !todo.busca || Catalogo.llano(a.t + " " + a.k.join(" ")).includes(todo.busca))
                                visible: lista.length > 0
                                spacing: 3
                                Seccion { text: grupo.modelData.n.toUpperCase(); bottomPadding: 6 }
                                Repeater {
                                    model: grupo.lista
                                    Item {
                                        id: uno
                                        required property var modelData
                                        width: todo.renglon; height: 30
                                        Letra { anchors.verticalCenter: parent.verticalCenter; width: parent.width - juntas.width - 10; text: uno.modelData.t }
                                        Row {
                                            id: juntas
                                            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                                            spacing: 4
                                            Repeater {
                                                model: uno.modelData.k
                                                Rectangle { required property string modelData; width: Math.max(26, letra.implicitWidth + 14); height: 24; radius: 6; color: Tema.superficie; border { width: 1; color: Tema.borde } Letra { id: letra; anchors.centerIn: parent; text: parent.modelData; tamano: Tema.letraChica } }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
