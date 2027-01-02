// SPDX-License-Identifier: GPL-3.0-only
// Dibujar sobre una captura antes de mandarla. IDEA de Satty, Swappy y "screen-toolkit" (Noctalia).
import QtQuick
import qs.componentes
import qs.servicios

Panel {
    id: panel
    nombre: "marcar"
    ancho: 1500
    arriba: 40
    readonly property int altoMaximo: 860 // de la captura: más grande no entra con los botones en una pantalla de 1080
    Column {
        id: todo
        property string modo: "flecha"
        property color tinta: "#ff4d5e"
        property var trazos: []
        property var deshechos: []
        readonly property var gruesos: [0.6, 1, 1.8] // fino, medio y grueso
        property real grueso: gruesos[1]
        // Lo que se dibuja, en píxeles de pantalla; cada trazo lo multiplica por su grueso.
        readonly property int trazo: 4
        readonly property int letra: 6 * trazo
        readonly property int arrastra: 4 // píxeles: menos que esto es un clic y no se dibuja nada
        readonly property color claro: "#ffffff"
        readonly property color oscuro: "#111111"
        property var actual: null
        readonly property real escala: Math.min((panel.ancho - 2 * padding) / Math.max(1, foto.implicitWidth), panel.altoMaximo / Math.max(1, foto.implicitHeight), 1)
        padding: 20
        spacing: Tema.entrePartes
        focus: true
        Keys.onPressed: e => {
            if (!(e.modifiers & Qt.ControlModifier)) return;
            if (e.key === Qt.Key_Y || (e.key === Qt.Key_Z && e.modifiers & Qt.ShiftModifier)) rehacer();
            else if (e.key === Qt.Key_Z) deshacer();
            else if (e.key === Qt.Key_C) listo(false, false);
            else if (e.key === Qt.Key_S) listo(true, false);
            else return;
            e.accepted = true;
        }
        function deshacer(): void { if (!trazos.length) return; deshechos = [...deshechos, trazos[trazos.length - 1]]; trazos = trazos.slice(0, -1); lienzo.requestPaint(); }
        function rehacer(): void { if (!deshechos.length) return; trazos = [...trazos, deshechos[deshechos.length - 1]]; deshechos = deshechos.slice(0, -1); lienzo.requestPaint(); }
        function sumar(t: var): void { trazos = [...trazos, t]; deshechos = []; lienzo.requestPaint(); }
        function listo(guardar: bool, fijar: bool): void {
            escribir.confirmar();
            const ruta = fijar ? Motor.temporal + "/fijada-" + Date.now() + ".png" : guardar ? Motor.captura.replace(/\.png$/, "") + " marcada.png" : Motor.temporal + "/marcada.png";
            lienzo.requestPaint();
            Qt.callLater(() => hoja.grabToImage(r => {
                const bien = r.saveToFile(ruta);
                if (bien && fijar) { Motor.imagenes = [...Motor.imagenes, ruta]; Motor.panel = ""; return; }
                if (bien) Motor.pedir("copiarImagen", { ruta });
                Avisos.nota(bien ? guardar ? "Guardada y copiada" : "Copiada" : "No se pudo guardar", bien && guardar ? ruta.replace(/.*\//, "") : "", bien ? "edit-copy-symbolic" : "dialog-warning", false);
                Motor.panel = "";
            }, Qt.size(foto.implicitWidth, foto.implicitHeight)));
        }

        Row {
            spacing: 2
            Repeater {
                model: [{ t: "Flecha", v: "flecha", i: "go-next-symbolic" }, { t: "Lápiz", v: "lapiz", i: "document-edit-symbolic" }, { t: "Recuadro", v: "caja", i: "checkbox-symbolic" }, { t: "Resaltar", v: "resaltar", i: "marker-symbolic" }, { t: "Texto", v: "texto", i: "insert-text-symbolic" }, { t: "Números", v: "numero", i: "view-list-ordered-symbolic" }, { t: "Tapar", v: "tapar", i: "view-conceal-symbolic" }]
                Ficha { required property var modelData; icono: modelData.i; texto: modelData.t; activo: todo.modo === modelData.v; onTocado: { escribir.confirmar(); todo.modo = modelData.v; } }
            }
            component Raya: Item { width: 25; height: 62; Rectangle { anchors.centerIn: parent; width: 1; height: 36; color: Tema.borde } }
            Raya {}
            Grid {
                anchors.verticalCenter: parent.verticalCenter
                columns: 3
                spacing: Tema.juntas
                Repeater {
                    model: ["#ff4d5e", "#ffb020", "#35d07f", "#4da3ff", String(todo.claro), String(todo.oscuro)]
                    Rectangle { required property string modelData; readonly property bool esta: Qt.colorEqual(todo.tinta, modelData); width: 26; height: width; radius: width / 2; color: modelData; border { width: esta ? 3 : 1; color: esta ? Tema.acento : Tema.borde } MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: todo.tinta = parent.modelData } }
                }
            }
            Raya {}
            Repeater {
                model: todo.gruesos
                Boton { required property real modelData; anchors.verticalCenter: parent.verticalCenter; implicitWidth: 36; implicitHeight: 36; activo: todo.grueso === modelData; onTocado: todo.grueso = modelData; Rectangle { width: 10 * parent.parent.modelData; height: width; radius: width / 2; color: Tema.texto } }
            }
            Raya {}
            Ficha { enabled: todo.trazos.length > 0; opacity: enabled ? 1 : Tema.apagado; icono: "edit-undo-symbolic"; texto: "Deshacer"; onTocado: todo.deshacer() }
            Ficha { enabled: todo.deshechos.length > 0; opacity: enabled ? 1 : Tema.apagado; icono: "edit-redo-symbolic"; texto: "Rehacer"; onTocado: todo.rehacer() }
            Raya {}
            Ficha { icono: "view-pin-symbolic"; texto: "Fijar"; onTocado: todo.listo(false, true) }
            Ficha { icono: "edit-copy-symbolic"; texto: "Copiar"; onTocado: todo.listo(false, false) }
            Ficha { activo: true; icono: "document-save-symbolic"; texto: "Guardar"; onTocado: todo.listo(true, false) }
        }
        Item {
            x: (panel.ancho - width) / 2
            width: foto.implicitWidth * todo.escala
            height: foto.implicitHeight * todo.escala
            Item {
                id: hoja // del tamaño real de la captura; solo se achica para mostrarla
                width: foto.implicitWidth
                height: foto.implicitHeight
                scale: todo.escala
                transformOrigin: Item.TopLeft
                Image { id: foto; source: Motor.captura ? "file://" + encodeURI(Motor.captura) : ""; cache: false }
                Canvas {
                    id: lienzo
                    anchors.fill: parent
                    onPaint: { const c = getContext("2d"); c.reset(); for (const t of todo.trazos) dibujar(c, t); if (todo.actual) dibujar(c, todo.actual); }
                    function dibujar(c: var, t: var): void {
                        const [a, b] = [t.p[0], t.p[t.p.length - 1]], g = todo.trazo * (t.grueso ?? 1) / Math.min(1, todo.escala);
                        c.strokeStyle = c.fillStyle = t.color; c.lineWidth = g; c.lineCap = c.lineJoin = "round";
                        const x = Math.min(a.x, b.x), y = Math.min(a.y, b.y), w = Math.abs(a.x - b.x), h = Math.abs(a.y - b.y);
                        if (t.modo === "caja") c.strokeRect(x, y, w, h);
                        else if (t.modo === "tapar") { c.fillStyle = todo.oscuro; c.fillRect(x, y, w, h); } // opaco: lo borroso se puede recuperar
                        else if (t.modo === "resaltar") { c.globalAlpha = 0.35; c.fillRect(x, y, w, h); c.globalAlpha = 1; }
                        else if (t.modo === "numero") {
                            const r = g * 4.5; // entran dos cifras
                            c.beginPath(); c.arc(a.x, a.y, r, 0, 2 * Math.PI); c.fill();
                            c.fillStyle = Qt.color(t.color).hslLightness > 0.72 ? todo.oscuro : todo.claro; c.font = "700 " + Math.round(r * 1.2) + "px \"" + Tema.letra + "\""; c.textAlign = "center"; c.textBaseline = "middle";
                            c.fillText(t.texto, a.x, a.y + r * 0.06); // las cifras no bajan del renglón: así quedan en el medio
                            c.textAlign = "start"; c.textBaseline = "alphabetic";
                        }
                        else if (t.modo === "texto") { c.font = "600 " + Math.round(todo.letra / todo.trazo * g) + "px \"" + Tema.letra + "\""; c.fillText(t.texto, a.x, a.y); }
                        else {
                            c.beginPath(); c.moveTo(a.x, a.y);
                            for (const q of t.modo === "flecha" ? [b] : t.p) c.lineTo(q.x, q.y);
                            c.stroke();
                            if (t.modo === "flecha") {
                                const r = Math.atan2(b.y - a.y, b.x - a.x), l = g * 5; // largo de la punta; se abre medio radián de cada lado
                                c.beginPath(); c.moveTo(b.x + Math.cos(r) * g, b.y + Math.sin(r) * g);
                                for (const s of [0.5, -0.5]) c.lineTo(b.x - l * Math.cos(r - s), b.y - l * Math.sin(r - s));
                                c.closePath(); c.fill();
                            }
                        }
                    }
                }
                TextInput {
                    id: escribir
                    visible: false
                    color: todo.tinta
                    font { family: Tema.letra; weight: Font.DemiBold; pixelSize: Math.round(todo.letra * todo.grueso / Math.min(1, todo.escala)) }
                    function confirmar(): void { if (visible && text) todo.sumar({ modo: "texto", grueso: todo.grueso, color: String(color), texto: text, p: [{ x, y: y + baselineOffset }] }); visible = false; text = ""; todo.forceActiveFocus(); }
                    onAccepted: confirmar()
                }
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: todo.modo === "texto" ? Qt.IBeamCursor : Qt.CrossCursor
                function punto(e: var): var { return { x: e.x / todo.escala, y: e.y / todo.escala }; }
                onPressed: e => {
                    escribir.confirmar();
                    const p = punto(e);
                    if (todo.modo === "texto") { escribir.x = p.x; escribir.y = p.y - escribir.font.pixelSize / 2; escribir.visible = true; escribir.forceActiveFocus(); return; }
                    if (todo.modo === "numero") { todo.sumar({ modo: "numero", grueso: todo.grueso, color: String(todo.tinta), texto: String(todo.trazos.filter(t => t.modo === "numero").length + 1), p: [p] }); return; }
                    todo.actual = { grueso: todo.grueso, modo: todo.modo, color: String(todo.tinta), p: [p, p] };
                }
                onPositionChanged: e => { const t = todo.actual; if (!t) return; if (t.modo === "lapiz") t.p.push(punto(e)); else t.p[1] = punto(e); lienzo.requestPaint(); }
                onReleased: { const t = todo.actual; todo.actual = null; if (t && (t.modo === "lapiz" || Math.hypot(t.p[0].x - t.p[1].x, t.p[0].y - t.p[1].y) > todo.arrastra)) todo.sumar(t); }
            }
        }
    }
}
