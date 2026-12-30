// SPDX-License-Identifier: GPL-3.0-only
// Dibujar sobre una captura antes de mandarla. IDEA de Satty, Swappy y "screen-toolkit" (Noctalia).
import QtQuick
import qs.componentes

Panel {
    id: panel
    nombre: "marcar"
    ancho: 1500
    arriba: 40
    Column {
        id: todo
        property string modo: "flecha"
        property color tinta: "#ff4d5e"
        property var trazos: []
        property var actual: null
        readonly property real escala: Math.min(1460 / Math.max(1, foto.implicitWidth), 860 / Math.max(1, foto.implicitHeight), 1)
        padding: 20
        spacing: 14
        focus: true
        Keys.onPressed: e => { if (e.modifiers & Qt.ControlModifier) { if (e.key === Qt.Key_Z) deshacer(); else if (e.key === Qt.Key_C) listo(false); else if (e.key === Qt.Key_S) listo(true); else return; e.accepted = true; } }
        function deshacer(): void { trazos = trazos.slice(0, -1); lienzo.requestPaint(); }
        function sumar(t: var): void { trazos = [...trazos, t]; lienzo.requestPaint(); }
        function listo(guardar: bool): void {
            escribir.confirmar();
            const ruta = guardar ? Motor.captura.replace(/\.png$/, "") + " marcada.png" : Motor.temporal + "/marcada.png";
            lienzo.requestPaint();
            Qt.callLater(() => hoja.grabToImage(r => {
                const bien = r.saveToFile(ruta);
                if (bien) Motor.pedir("copiarImagen", { ruta });
                Avisos.nota(bien ? guardar ? "Guardada y copiada" : "Copiada" : "No se pudo guardar", bien && guardar ? ruta.replace(/.*\//, "") : "", bien ? "edit-copy-symbolic" : "dialog-warning", false);
                Motor.panel = "";
            }, Qt.size(foto.implicitWidth, foto.implicitHeight)));
        }

        Row {
            spacing: 8
            Opciones { lista: [{ t: "Flecha", v: "flecha" }, { t: "Lápiz", v: "lapiz" }, { t: "Recuadro", v: "caja" }, { t: "Resaltar", v: "resaltar" }, { t: "Texto", v: "texto" }, { t: "Tapar", v: "tapar" }]; valor: todo.modo; onElegido: v => { escribir.confirmar(); todo.modo = v; } }
            Item { width: 12; height: 1 }
            Repeater {
                model: ["#ff4d5e", "#ffb020", "#35d07f", "#4da3ff", "#ffffff", "#111111"]
                Rectangle { required property string modelData; width: 28; height: 28; radius: 14; color: modelData; border { width: Qt.colorEqual(todo.tinta, modelData) ? 3 : 1; color: Qt.colorEqual(todo.tinta, modelData) ? Tema.acento : Tema.borde } MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: todo.tinta = parent.modelData } }
            }
            Item { width: 12; height: 1 }
            Boton { enabled: todo.trazos.length > 0; opacity: enabled ? 1 : 0.4; onTocado: todo.deshacer(); Row { spacing: 6; Simbolo { nombre: "edit-undo-symbolic" } Letra { text: "Deshacer" } } }
            Boton { activo: true; onTocado: todo.listo(false); Row { spacing: 6; Simbolo { nombre: "edit-copy-symbolic" } Letra { text: "Copiar" } } }
            Boton { activo: true; onTocado: todo.listo(true); Row { spacing: 6; Simbolo { nombre: "document-save-symbolic" } Letra { text: "Guardar" } } }
        }
        Item {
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
                        const [a, b] = [t.p[0], t.p[t.p.length - 1]], g = 4 / Math.min(1, todo.escala);
                        c.strokeStyle = c.fillStyle = t.color; c.lineWidth = g; c.lineCap = c.lineJoin = "round";
                        const x = Math.min(a.x, b.x), y = Math.min(a.y, b.y), w = Math.abs(a.x - b.x), h = Math.abs(a.y - b.y);
                        if (t.modo === "caja") c.strokeRect(x, y, w, h);
                        else if (t.modo === "tapar") { c.fillStyle = "#111111"; c.fillRect(x, y, w, h); } // opaco: lo borroso se puede recuperar
                        else if (t.modo === "resaltar") { c.globalAlpha = 0.35; c.fillRect(x, y, w, h); c.globalAlpha = 1; }
                        else if (t.modo === "texto") { c.font = "600 " + Math.round(6 * g) + "px \"" + Tema.letra + "\""; c.fillText(t.texto, a.x, a.y); }
                        else {
                            c.beginPath(); c.moveTo(a.x, a.y);
                            for (const q of t.modo === "flecha" ? [b] : t.p) c.lineTo(q.x, q.y);
                            c.stroke();
                            if (t.modo === "flecha") {
                                const r = Math.atan2(b.y - a.y, b.x - a.x), l = g * 5;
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
                    font { family: Tema.letra; weight: Font.DemiBold; pixelSize: Math.round(24 / Math.min(1, todo.escala)) }
                    function confirmar(): void { if (visible && text) todo.sumar({ modo: "texto", color: String(color), texto: text, p: [{ x, y: y + baselineOffset }] }); visible = false; text = ""; todo.forceActiveFocus(); }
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
                    todo.actual = { modo: todo.modo, color: String(todo.tinta), p: [p, p] };
                }
                onPositionChanged: e => { const t = todo.actual; if (!t) return; if (t.modo === "lapiz") t.p.push(punto(e)); else t.p[1] = punto(e); lienzo.requestPaint(); }
                onReleased: { const t = todo.actual; todo.actual = null; if (t && (t.modo === "lapiz" || Math.hypot(t.p[0].x - t.p[1].x, t.p[0].y - t.p[1].y) > 4)) todo.sumar(t); }
            }
        }
    }
}
