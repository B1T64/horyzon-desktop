// SPDX-License-Identifier: GPL-3.0-only
// Capturar la pantalla: foto, video, copiar texto o un color. IDEA de la captura de GNOME (el recuadro se mueve y se estira de las puntas),
// de Flameshot (medida y flechas del teclado) y de hyprpicker (la lupa). La pantalla queda quieta mientras se elige.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.componentes
import qs.servicios

LazyLoader {
    id: raiz
    property rect ultima: Qt.rect(0, 0, 0, 0) // el recuadro anterior: casi siempre se repite
    property string forma: "area" // area, ventana, pantalla
    property bool puntero: false
    property string carpeta: Quickshell.env("HORYZON_IMAGENES") || Quickshell.env("HOME")
    function archivo(): string { return carpeta + "/Captura " + Qt.formatDateTime(new Date(), "yyyy-MM-dd HH-mm-ss") + ".png"; }
    active: Motor.anotado === "captura" && !Motor.bloqueado && !sinPlaca
    readonly property bool sinPlaca: Quickshell.env("HORYZON_SINPLACA") === "1"
    readonly property bool pedida: Motor.panel === "captura"
    onPedidaChanged: if (pedida && sinPlaca) Qt.callLater(() => { Motor.panel = ""; Avisos.nota("No puedo capturar la pantalla", "Hace falta una placa de video que funcione.", "dialog-warning-symbolic", true); })
    PanelWindow {
        id: ventana
        // Sin QtCore, que sabría la carpeta pero en Ubuntu es un paquete aparte.
        Process { running: !Quickshell.env("HORYZON_IMAGENES"); command: ["xdg-user-dir", "PICTURES"]; stdout: StdioCollector { onStreamFinished: if (text.trim()) raiz.carpeta = text.trim() } }
        readonly property string salida: Motor.escritorios.find(e => e.foco)?.salida ?? ""
        screen: [...Quickshell.screens].find(s => s.name === salida) ?? Quickshell.screens[0]
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.namespace: "horyzon-captura"
        WlrLayershell.layer: WlrLayer.Overlay
        // El teclado, recién con la foto hecha: si no, la ventana de atrás sale sin su borde.
        WlrLayershell.keyboardFocus: quieta.hasContent ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        Item {
            id: mesa
            property string que: ["video", "texto", "color"].includes(Motor.textoInicial) ? Motor.textoInicial : "foto"
            readonly property string forma: que === "texto" || que === "color" ? "area" : que === "video" && raiz.forma === "ventana" ? "pantalla" : raiz.forma
            readonly property bool area: forma === "area" && que !== "color"
            property rect caja: raiz.ultima.width > 0 ? Qt.rect(Math.min(raiz.ultima.x, width - 40), Math.min(raiz.ultima.y, height - 40), Math.min(raiz.ultima.width, width), Math.min(raiz.ultima.height, height)) : Qt.rect(Math.round(width / 4), Math.round(height / 4), Math.round(width / 2), Math.round(height / 2))
            readonly property rect sale: area ? caja : Qt.rect(0, 0, width, height)
            property var elegida: null // la ventana
            property bool ocupado: false
            readonly property var ventanas: Motor.ventanas.filter(v => !v.escondida && v.escritorio === Motor.escritorios.find(e => e.foco)?.id)
            anchors.fill: parent
            focus: true

            // ---- La pantalla, quieta. Dos: sin puntero y con puntero, para elegir después.
            Item {
                id: fondo
                anchors.fill: parent
                Timer { id: respiro; interval: 90; running: true } // que se termine de ir el menú desde donde se pidió
                ScreencopyView { id: quieta; anchors.fill: parent; captureSource: respiro.running ? null : ventana.screen; live: false }
                ScreencopyView { visible: raiz.puntero; anchors.fill: parent; captureSource: respiro.running ? null : ventana.screen; live: false; paintCursor: true }
            }
            visible: true
            opacity: 1

            Item {
                id: capa
                anchors.fill: parent
                visible: quieta.hasContent && !mesa.ocupado
                NumberAnimation on opacity { running: capa.visible; from: 0; to: 1; duration: 120 }

                // ---- Lo que queda afuera, oscuro
                component Sombra: Rectangle { color: "#000000"; opacity: 0.5; visible: mesa.area }
                Sombra { width: parent.width; height: mesa.caja.y }
                Sombra { y: mesa.caja.y + mesa.caja.height; width: parent.width; height: parent.height - y }
                Sombra { y: mesa.caja.y; width: mesa.caja.x; height: mesa.caja.height }
                Sombra { y: mesa.caja.y; x: mesa.caja.x + mesa.caja.width; width: parent.width - x; height: mesa.caja.height }

                MouseArea {
                    id: mano
                    // De dónde se agarró: -1 y 1 son los dos lados de cada eje. Las dos en 0: adentro, se mueve entero.
                    property int lx: 0
                    property int ly: 0
                    property bool nueva: false
                    property rect antes
                    property point desde
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    function lado(v: real, a: real, l: real): int { const m = Math.min(16, l / 3 + 6); return Math.abs(v - a) <= m ? -1 : Math.abs(v - a - l) <= m ? 1 : 0; }
                    function cerca(x: real, y: real): var {
                        const c = mesa.caja, m = 16;
                        if (x < c.x - m || y < c.y - m || x > c.x + c.width + m || y > c.y + c.height + m) return null;
                        return { x: lado(x, c.x, c.width), y: lado(y, c.y, c.height) };
                    }
                    readonly property var sobre: mesa.area ? pressed && !nueva ? { x: lx, y: ly } : cerca(mouseX, mouseY) : null
                    cursorShape: mesa.que === "color" || !mesa.area ? (mesa.que === "color" ? Qt.CrossCursor : Qt.ArrowCursor) : !sobre || nueva ? Qt.CrossCursor : sobre.x && sobre.y ? (sobre.x === sobre.y ? Qt.SizeFDiagCursor : Qt.SizeBDiagCursor) : sobre.x ? Qt.SizeHorCursor : sobre.y ? Qt.SizeVerCursor : pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                    onPressed: e => {
                        if (e.button === Qt.RightButton) { Motor.panel = ""; return; }
                        if (!mesa.area) return;
                        const s = cerca(e.x, e.y);
                        nueva = !s;
                        lx = s?.x ?? 0; ly = s?.y ?? 0;
                        antes = mesa.caja;
                        desde = Qt.point(e.x, e.y);
                    }
                    onPositionChanged: e => {
                        if (!(pressedButtons & Qt.LeftButton) || !mesa.area) return;
                        const x = Math.max(0, Math.min(width, e.x)), y = Math.max(0, Math.min(height, e.y)), a = antes, dx = x - desde.x, dy = y - desde.y;
                        if (nueva) { mesa.entre(desde.x, desde.y, x, y); return; }
                        if (!lx && !ly) { mesa.caja = Qt.rect(Math.round(Math.max(0, Math.min(width - a.width, a.x + dx))), Math.round(Math.max(0, Math.min(height - a.height, a.y + dy))), a.width, a.height); return; }
                        // Se puede cruzar de lado: la punta de la izquierda pasa a ser la de la derecha.
                        mesa.entre(a.x + (lx < 0 ? dx : 0), a.y + (ly < 0 ? dy : 0), a.x + a.width + (lx > 0 ? dx : 0), a.y + a.height + (ly > 0 ? dy : 0));
                    }
                    onReleased: e => {
                        if (nueva && (mesa.caja.width < 8 || mesa.caja.height < 8)) mesa.caja = antes; // fue un clic, no un recuadro
                        else if (nueva && mesa.que === "texto") mesa.disparar();
                        nueva = false;
                    }
                    onClicked: e => { if (e.button === Qt.LeftButton && mesa.que === "color") mesa.disparar(); }
                    onDoubleClicked: if (mesa.que !== "color" && (!mesa.area || cerca(mouseX, mouseY))) mesa.disparar()
                }

                // ---- El recuadro, con sus puntas
                Rectangle {
                    id: marco
                    visible: mesa.area
                    x: mesa.caja.x - 2; y: mesa.caja.y - 2
                    width: mesa.caja.width + 4; height: mesa.caja.height + 4
                    color: "transparent"
                    border { width: 2; color: "#ffffff" }
                    Repeater {
                        model: [[-1, -1], [1, -1], [-1, 1], [1, 1], [0, -1], [0, 1], [-1, 0], [1, 0]]
                        Rectangle {
                            required property var modelData
                            readonly property bool punta: modelData[0] !== 0 && modelData[1] !== 0
                            readonly property bool agarrada: mano.sobre !== null && !mano.nueva && (mano.sobre.x || mano.sobre.y) && mano.sobre.x === modelData[0] && mano.sobre.y === modelData[1]
                            visible: punta || (modelData[0] ? marco.height > 90 : marco.width > 90)
                            width: punta ? 18 : modelData[0] ? 8 : 34
                            height: punta ? 18 : modelData[0] ? 34 : 8
                            radius: Math.min(width, height) / 2
                            x: 1 + (marco.width - 2) * (modelData[0] + 1) / 2 - width / 2
                            y: 1 + (marco.height - 2) * (modelData[1] + 1) / 2 - height / 2
                            scale: agarrada ? 1.35 : 1
                            Behavior on scale { NumberAnimation { duration: 90 } }
                            color: agarrada ? Tema.acento : "#ffffff"
                            border { width: 1; color: "#40000000" }
                        }
                    }
                }
                Rectangle {
                    visible: mesa.area
                    x: Math.max(6, Math.min(parent.width - width - 6, mesa.caja.x + (mesa.caja.width - width) / 2))
                    y: mesa.caja.y > 44 ? mesa.caja.y - height - 14 : mesa.caja.y + 14
                    width: medida.width + 20; height: 26; radius: 13
                    color: "#b0000000"
                    Letra { id: medida; anchors.centerIn: parent; color: "#ffffff"; tamano: 13; text: Math.round(mesa.caja.width * ventana.escala) + " × " + Math.round(mesa.caja.height * ventana.escala) }
                }

                // ---- La lupa: al estirar, para cortar justo; y para elegir un color
                Rectangle {
                    id: lupa
                    readonly property bool color_: mesa.que === "color"
                    readonly property int puntos: 13
                    visible: color_ || (mano.pressed && mesa.area && (mano.nueva || mano.lx || mano.ly))
                    width: 144; height: 144; radius: 14
                    x: mano.mouseX + 26 + width > parent.width ? mano.mouseX - width - 26 : mano.mouseX + 26
                    y: mano.mouseY + 26 + height + 40 > parent.height ? mano.mouseY - height - 60 : mano.mouseY + 26
                    color: "#000000"
                    ShaderEffectSource {
                        anchors { fill: parent; margins: 2 }
                        sourceItem: lupa.visible ? fondo : null
                        smooth: false
                        sourceRect: Qt.rect(Math.floor(mano.mouseX) - (lupa.puntos - 1) / 2, Math.floor(mano.mouseY) - (lupa.puntos - 1) / 2, lupa.puntos, lupa.puntos)
                        textureSize: Qt.size(lupa.puntos, lupa.puntos)
                    }
                    Rectangle { anchors.centerIn: parent; width: 13; height: 13; color: "transparent"; border { width: 1; color: "#ffffff" } Rectangle { anchors { fill: parent; margins: -1 } z: -1; color: "transparent"; border { width: 1; color: "#000000" } } }
                    Rectangle { anchors.fill: parent; radius: 2; color: "transparent"; border { width: 2; color: "#ffffff" } }
                    Rectangle {
                        visible: lupa.color_
                        anchors { top: parent.bottom; topMargin: 6; horizontalCenter: parent.horizontalCenter }
                        width: 112; height: 30; radius: 15; color: "#c0000000"
                        Rectangle { x: 6; anchors.verticalCenter: parent.verticalCenter; width: 18; height: 18; radius: 9; color: mesa.tono; border { width: 1; color: "#80ffffff" } }
                        Letra { x: 32; anchors.verticalCenter: parent.verticalCenter; color: "#ffffff"; text: mesa.tono }
                    }
                }

                // ---- Elegir una ventana
                Rectangle {
                    anchors.fill: parent
                    visible: mesa.forma === "ventana"
                    color: Qt.alpha(Tema.fondo, 0.8)
                    MouseArea { anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: e => { if (e.button === Qt.RightButton) Motor.panel = ""; else mesa.elegida = null; } }
                    Letra { visible: mesa.ventanas.length === 0; anchors.centerIn: parent; text: "No hay ventanas en este escritorio"; tamano: 17 }
                    Flow {
                        id: grilla
                        readonly property int columnas: Math.min(4, Math.ceil(Math.sqrt(mesa.ventanas.length)))
                        readonly property int filas: Math.ceil(mesa.ventanas.length / Math.max(1, columnas))
                        readonly property real ancho: Math.min(620, (parent.width - 160) / Math.max(1, columnas) - spacing)
                        readonly property real alto: Math.min(420, (parent.height - 360) / Math.max(1, filas) - spacing - 34)
                        width: columnas * (ancho + spacing)
                        anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: parent.verticalCenter; verticalCenterOffset: -80 }
                        spacing: 26
                        Repeater {
                            model: mesa.forma === "ventana" ? mesa.ventanas : []
                            Item {
                                id: una
                                required property var modelData
                                readonly property var foto: Motor.miniaturas[modelData.id] ?? null
                                readonly property bool esta: mesa.elegida?.id === modelData.id
                                width: grilla.ancho; height: grilla.alto + 34
                                Rectangle {
                                    anchors { fill: parent; bottomMargin: 34 }
                                    radius: 14
                                    color: una.esta ? Qt.alpha(Tema.acento, 0.3) : toca.containsMouse ? Qt.alpha(Tema.texto, 0.1) : "transparent"
                                    border { width: una.esta ? 3 : 0; color: Tema.acento }
                                    Image { visible: una.foto !== null; anchors { fill: parent; margins: 12 } fillMode: Image.PreserveAspectFit; source: una.foto ? "file://" + una.foto.ruta : ""; cache: false; asynchronous: true }
                                    Icono { visible: una.foto === null; anchors.centerIn: parent; nombre: Motor.icono(una.modelData.app); implicitSize: 72 }
                                }
                                Letra { anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter } width: Math.min(implicitWidth, parent.width); text: una.modelData.titulo }
                                MouseArea { id: toca; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: mesa.elegida = una.modelData; onDoubleClicked: { mesa.elegida = una.modelData; mesa.disparar(); } }
                            }
                        }
                    }
                }

                // ---- Los botones. Mientras se arrastra se corren para no tapar.
                Vidrio {
                    id: mandos
                    anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 40 }
                    width: tabla.width + 36
                    height: tabla.height + 32
                    radius: 26
                    color: Qt.alpha(Tema.fondo, 0.95)
                    opacity: mano.pressed && mesa.area ? 0 : 1
                    Behavior on opacity { NumberAnimation { duration: 100 } }
                    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; hoverEnabled: true }
                    Boton { anchors { right: parent.right; top: parent.top; margins: -10 } implicitWidth: 30; implicitHeight: 30; activo: true; fondoActivo: Tema.superficie; onTocado: Motor.panel = ""; Simbolo { nombre: "window-close-symbolic"; implicitSize: 13 } }
                    Column {
                        id: tabla
                        anchors.centerIn: parent
                        spacing: 14
                        Row {
                            anchors.horizontalCenter: parent.horizontalCenter
                            spacing: 6
                            Repeater {
                                model: [{ v: "foto", t: "Foto", i: "camera-photo-symbolic" }, { v: "video", t: "Video", i: "camera-video-symbolic" }, { v: "texto", t: "Texto", i: "scanner-symbolic" }, { v: "color", t: "Color", i: "color-select-symbolic" }]
                                Boton { required property var modelData; implicitHeight: 34; implicitWidth: 104; activo: mesa.que === modelData.v; onTocado: mesa.que = modelData.v; Row { spacing: 8; Simbolo { nombre: modelData.i; anchors.verticalCenter: parent.verticalCenter } Letra { text: modelData.t; anchors.verticalCenter: parent.verticalCenter } } }
                            }
                        }
                        Item {
                            width: 560; height: 76
                            Row {
                                visible: mesa.que === "foto" || mesa.que === "video"
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 6
                                Repeater {
                                    model: [{ v: "area", t: "Área", i: "crop-symbolic" }, { v: "ventana", t: "Ventana", i: "focus-windows-symbolic" }, { v: "pantalla", t: "Pantalla", i: "video-display-symbolic" }].filter(f => f.v !== "ventana" || (mesa.que === "foto" && Motor.niri))
                                    Ficha { required property var modelData; icono: modelData.i; texto: modelData.t; activo: mesa.forma === modelData.v; onTocado: raiz.forma = modelData.v }
                                }
                            }
                            Letra { visible: mesa.que === "texto" || mesa.que === "color"; anchors.verticalCenter: parent.verticalCenter; width: 220; wrapMode: Text.Wrap; color: Tema.tenue; tamano: 13; text: mesa.que === "texto" ? "Marcá el texto (o un código QR) y queda copiado" : "Hacé clic en un punto y su color queda copiado" }
                            // El disparador
                            Rectangle {
                                anchors.centerIn: parent
                                readonly property bool puede: mesa.forma !== "ventana" || mesa.elegida !== null
                                width: 70; height: 70; radius: 35
                                color: "transparent"
                                opacity: puede ? 1 : 0.35
                                visible: mesa.que !== "color"
                                border { width: 4; color: mesa.que === "video" ? Tema.alerta : Tema.texto }
                                Rectangle { anchors.centerIn: parent; width: gatillo.pressed ? 46 : gatillo.containsMouse ? 56 : 52; height: width; radius: width / 2; color: parent.border.color; Behavior on width { NumberAnimation { duration: 90 } } }
                                MouseArea { id: gatillo; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: mesa.disparar() }
                            }
                            Row {
                                visible: mesa.que === "foto"
                                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                                spacing: 6
                                Repeater {
                                    model: [{ t: "Puntero", i: "input-mouse-symbolic", v: "puntero" }, { t: "Copiar", i: "edit-copy-symbolic", v: "copiar" }, { t: "Dibujar", i: "document-edit-symbolic", v: "marcar" }].filter(x => mesa.forma !== "ventana" || x.v === "marcar")
                                    Ficha { required property var modelData; icono: modelData.i; texto: modelData.t; activo: modelData.v === "puntero" && raiz.puntero; onTocado: { if (modelData.v === "puntero") raiz.puntero = !raiz.puntero; else mesa.disparar(modelData.v); } }
                                }
                            }
                        }
                    }
                }
            }

            // ---- Sacarla
            ShaderEffectSource { id: hoja; z: -1; sourceItem: mesa.ocupado ? fondo : null; sourceRect: mesa.sale; width: mesa.sale.width; height: mesa.sale.height; textureSize: Qt.size(Math.round(width * ventana.escala), Math.round(height * ventana.escala)); smooth: false }
            function entre(x1: real, y1: real, x2: real, y2: real): void {
                const lim = (v, m) => Math.round(Math.max(0, Math.min(m, v))), a = lim(Math.min(x1, x2), width), b = lim(Math.min(y1, y2), height);
                caja = Qt.rect(a, b, Math.max(1, lim(Math.max(x1, x2), width) - a), Math.max(1, lim(Math.max(y1, y2), height) - b));
            }
            function disparar(como: string): void {
                if (ocupado) return;
                const luego = como || "guardar";
                if (que === "color") { Motor.pedir("copiar", { texto: tono }); Avisos.nota("Color copiado", tono, "color-select-symbolic", false); Motor.panel = ""; return; }
                if (que === "video") { const s = sale, o = ventana.screen; Motor.panel = ""; Grabadora.empezar(area ? Qt.rect(o.x + s.x, o.y + s.y, s.width, s.height) : null); return; }
                if (forma === "ventana") { if (!elegida) return; Motor.alCapturar = luego; Motor.pedir("captura", { id: elegida.id, ruta: raiz.archivo() }); Motor.panel = ""; return; }
                ocupado = true;
                const ruta = que === "texto" ? Motor.temporal + "/texto.png" : luego === "copiar" ? Motor.temporal + "/captura.png" : raiz.archivo();
                hoja.scheduleUpdate();
                hoja.grabToImage(r => {
                    const bien = r.saveToFile(ruta);
                    Motor.panel = "";
                    if (!bien) Avisos.nota("No se pudo guardar la captura", ruta, "dialog-warning", false);
                    else if (que === "texto") Quickshell.execDetached(["horyzon", "texto", ruta]);
                    else { Motor.pedir("copiarImagen", { ruta }); Motor.capturada(ruta, luego); }
                }, hoja.textureSize);
            }

            // ---- El color de cada punto: la foto, sin comprimir, en la carpeta de la sesión (está en memoria).
            property string tono: "#000000"
            property var puntos: null
            readonly property bool pideColor: que === "color" && quieta.hasContent
            onPideColorChanged: if (pideColor && !puntos) quieta.grabToImage(r => { const ruta = Motor.temporal + "/pantalla.ppm"; if (r.saveToFile(ruta)) cruda.path = ruta; }, quieta.sourceSize)
            FileView { id: cruda; onLoaded: { mesa.puntos = new Uint8Array(data()); Quickshell.execDetached(["rm", "-f", path]); mesa.mirarColor(); } }
            function mirarColor(): void {
                if (que !== "color" || !puntos) return;
                const w = quieta.sourceSize.width, h = quieta.sourceSize.height, x = Math.max(0, Math.min(w - 1, Math.floor(mano.mouseX * ventana.escala))), y = Math.max(0, Math.min(h - 1, Math.floor(mano.mouseY * ventana.escala)));
                const n = puntos.length - (w * h - y * w - x) * 3; // desde el final: el encabezado no siempre mide igual
                tono = "#" + [0, 1, 2].map(k => puntos[n + k].toString(16).padStart(2, "0")).join("");
            }
            Connections { target: mano; function onMouseXChanged(): void { mesa.mirarColor(); } function onMouseYChanged(): void { mesa.mirarColor(); } }

            onFormaChanged: { elegida = null; if (forma === "ventana") Motor.pedir("miniaturas", { ids: ventanas.map(v => v.id), ancho: 640, alto: 420 }); }
            Component.onCompleted: formaChanged()
            Component.onDestruction: { if (area && que !== "texto") raiz.ultima = caja; Motor.miniaturas = ({}); }
            Keys.onPressed: e => {
                const paso = e.modifiers & Qt.ControlModifier ? 10 : 1, c = caja, dx = e.key === Qt.Key_Left ? -paso : e.key === Qt.Key_Right ? paso : 0, dy = e.key === Qt.Key_Up ? -paso : e.key === Qt.Key_Down ? paso : 0;
                if (e.key === Qt.Key_Escape) Motor.panel = "";
                else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) disparar();
                else if (e.key === Qt.Key_C && e.modifiers & Qt.ControlModifier && que === "foto" && forma !== "ventana") disparar("copiar");
                else if ((dx || dy) && area) {
                    if (e.modifiers & Qt.ShiftModifier) entre(c.x, c.y, Math.max(c.x + 1, c.x + c.width + dx), Math.max(c.y + 1, c.y + c.height + dy));
                    else caja = Qt.rect(Math.max(0, Math.min(width - c.width, c.x + dx)), Math.max(0, Math.min(height - c.height, c.y + dy)), c.width, c.height);
                } else return;
                e.accepted = true;
            }
        }
        readonly property real escala: quieta.sourceSize.width > 0 ? quieta.sourceSize.width / Math.max(1, width) : 1
    }
}
