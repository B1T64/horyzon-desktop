// SPDX-License-Identifier: GPL-3.0-only
// Modo de edición: el escritorio sin programas, para acomodarlo con el mouse. IDEA del modo edición de Plasma y del de Noctalia.
// Es una sola ventana con copias de la barra, el dock y las piezas: así se puede arrastrar de cualquier lado a cualquier otro.
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.componentes
import qs.servicios

LazyLoader {
    active: Diseno.editando && !Motor.bloqueado
    PanelWindow {
        id: ventana
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        color: Tema.fondo
        WlrLayershell.namespace: "horyzon-edicion"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        Foco {}
        Item {
            id: taller
            readonly property Item lienzo: taller
            property var lleva: null       // { pid, de, fx, fy }: lo que se arrastra y de dónde se agarró
            property var cae: null         // dónde caería: { donde: "barra"|"dock"|"fondo"|"fuera", … }
            property string adentro: ""    // la pieza abierta para ver qué trae
            property rect cerca
            property var agregar: null     // el catálogo: { x, y, zona? }
            property string aviso: ""
            // Para soltar no hace falta acertarle justo: cuánto más allá de la barra y del dock también cuenta.
            readonly property int alcanceBarra: 16
            readonly property size alcanceDock: Qt.size(20, 10)
            readonly property int iman: 9 // píxeles: a menos que esto, se pega
            readonly property int bordeBarra: 20 // la barra, a menos que esto del borde de la pantalla, va a su lugar de siempre
            readonly property int pasoDock: 4 // píxeles que cambia el ícono con cada muesca
            readonly property int dockMinimo: 26
            readonly property int dockMaximo: 72
            readonly property size comun: Qt.size(200, 100) // más o menos lo que mide una pieza: todavía no está dibujada
            readonly property int grosorMarca: 3 // la raya que muestra dónde va a caer
            readonly property int dedoAdentro: 18 // dónde queda el mouse en la etiqueta que se lleva
            readonly property int msDecir: 3500
            readonly property int msGuardado: 250 // lo que tarda en volver del motor la barra movida
            anchors.fill: parent
            focus: true
            Keys.onPressed: e => {
                if (e.key === Qt.Key_Escape) { if (lleva || barra.agarrada) cancelar(); else if (agregar) agregar = null; else if (adentro) adentro = ""; else Motor.panel = ""; }
                else if (e.key === Qt.Key_Z && e.modifiers & Qt.ControlModifier) Diseno.deshacer();
                else return;
                e.accepted = true;
            }
            NumberAnimation on opacity { from: 0; to: 1; duration: 140 /* ms */ }
            function decir(t: string): void { aviso = t; callarse.restart(); }
            Timer { id: callarse; interval: taller.msDecir; onTriggered: taller.aviso = "" }

            // ---- Arrastrar
            function tomar(pid: string, de: string, fx: real, fy: real): void { lleva = { pid, de, fx, fy }; aviso = ""; }
            function mover(x: real, y: real): void {
                if (!lleva) return; // se arrepintió con Escape y todavía no soltó el botón
                fantasma.dedo = Qt.point(x, y);
                const c = Catalogo.de(lleva.pid), b = barra;
                if (x > cesto.x && x < cesto.x + cesto.width && y > cesto.y && y < cesto.y + cesto.height) cae = { donde: "fuera" };
                else if (y > b.y - alcanceBarra && y < b.y + b.height + alcanceBarra && !c?.soloSuelta) cae = Object.assign({ donde: "barra" }, tira.destino(x - b.x, lleva.pid));
                else if (y > dock.y - alcanceDock.height && x > dock.x - alcanceDock.width && x < dock.x + dock.width + alcanceDock.width && lleva.pid.startsWith("app:")) cae = Object.assign({ donde: "dock" }, dock.destino(x - dock.x));
                else {
                    const w = fantasma.width, h = fantasma.height;
                    cae = Object.assign({ donde: "fondo" }, pegar(x - lleva.fx * w, y - lleva.fy * h, w, h));
                }
            }
            // Se pega a los bordes, al medio y a las otras piezas cuando está cerca.
            function pegar(x: real, y: real, w: real, h: real): var {
                const W = width, H = height, m = Diseno.margen, xs = [[m, m], [W - w - m, W - m], [(W - w) / 2, W / 2]], ys = [[m, m], [H - h - m, H - m], [(H - h) / 2, H / 2], [barra.y + barra.height + m, barra.y + barra.height + m], [barra.y - h - m, barra.y - m]];
                for (let i = 0; i < sueltas.count; ++i) {
                    const s = sueltas.itemAt(i);
                    if (!s || !s.visible || s.pid === lleva.pid) continue;
                    xs.push([s.x, s.x], [s.x + s.ancho - w, s.x + s.ancho], [s.x + s.ancho + m, s.x + s.ancho + m], [s.x - w - m, s.x - m]);
                    ys.push([s.y, s.y], [s.y + s.largo - h, s.y + s.largo], [s.y + s.largo + m, s.y + s.largo + m], [s.y - h - m, s.y - m]);
                }
                const mejor = (v, l) => l.filter(c => Math.abs(c[0] - v) < iman).sort((a, b) => Math.abs(a[0] - v) - Math.abs(b[0] - v))[0];
                const cx = mejor(x, xs), cy = mejor(y, ys);
                return { x: Math.max(0, Math.min(W - w, cx ? cx[0] : x)), y: Math.max(0, Math.min(H - h, cy ? cy[0] : y)), gx: cx ? cx[1] : -1, gy: cy ? cy[1] : -1 };
            }
            function cancelar(): void { lleva = null; cae = null; tomaBarra.arrepentida = true; barra.agarrada = false; }
            function soltar(): void {
                const l = lleva, c = cae, w = fantasma.width, h = fantasma.height;
                lleva = null; cae = null;
                if (!l || !c) return;
                if (l.de === "catalogo") agregar = null;
                // Después del clic: al cambiar el diseño desaparece la pieza que lo está manejando.
                Qt.callLater(() => poner(l, c, w, h));
            }
            function poner(l: var, c: var, w: real, h: real): void {
                const pid = l.de === "catalogo" ? Catalogo.nuevo(l.pid) : l.pid, cat = Catalogo.de(pid);
                if (c.donde === "fuera") quitar(pid, l.de);
                else if (c.donde === "dock") Diseno.enDock(pid.slice(4), c.antes);
                else if (c.donde === "barra") Diseno.enBarra(pid, c.zona, c.antes);
                else if (cat?.soloBarra) decir("Eso va solo en la barra");
                else { adentro = ""; Diseno.enFondo(pid, Diseno.aFraccion(c.x, width, w), Diseno.aFraccion(c.y, height, h)); }
            }
            function quitar(pid: string, de: string): void {
                if (de === "dock") Diseno.cambiar({ fijadas: Diseno.dock.filter(x => "app:" + x !== pid) });
                else if (de !== "catalogo" && de !== "menu") { Diseno.sacar(pid); decir("Se quitó “" + (Catalogo.de(pid)?.n ?? "") + "”. Ctrl+Z la devuelve"); }
            }

            // ---- Tocar
            function tocar(pid: string, de: string, r: rect): void {
                if (de === "catalogo") { sumar(pid); return; }
                if (de === "menu") return;
                const c = Catalogo.de(pid);
                agregar = null;
                if (!(c?.partes || (c?.tarjeta && Diseno.zona(pid) !== "suelta"))) { adentro = ""; decir("“" + (c?.n ?? "") + "” no trae nada adentro. Arrastralo para moverlo"); return; }
                cerca = r;
                adentro = adentro === pid ? "" : pid;
            }
            // Un clic en el catálogo la pone donde se hizo el clic derecho.
            function sumar(pid: string): void {
                const a = agregar, n = Catalogo.nuevo(pid), c = Catalogo.de(n);
                agregar = null;
                if (a.zona && !c.soloSuelta) Diseno.enBarra(n, a.zona, a.antes);
                else if (c.soloBarra) Diseno.enBarra(n, "derecha", null);
                else Diseno.enFondo(n, Diseno.aFraccion(a.x, width, comun.width), Diseno.aFraccion(a.y, height, comun.height));
            }
            function menuDe(pid: string, de: string, x: real, y: real): void {
                if (de === "catalogo" || de === "menu") return;
                const s = Diseno.suelta(pid), e = s?.escala ?? 1;
                Motor.menu = { pantalla: ventana.screen, x, y, lista: [
                    ...(s ? [{ t: "Más grande", i: "zoom-in-symbolic", f: () => rodar(pid, de, 1) }, { t: "Más chica", i: "zoom-out-symbolic", f: () => rodar(pid, de, -1) },
                             { t: s.encima ? "Que quede atrás de las ventanas" : "Que se vea siempre", i: "view-pin-symbolic", f: () => Diseno.retocar(pid, { encima: !s.encima }) },
                             ...(Catalogo.de(pid)?.soloSuelta ? [] : [{ t: "Pasar a la barra", i: "go-up-symbolic", f: () => Diseno.enBarra(pid, "derecha", null) }])] : []),
                    ...(!s && de !== "dock" && !Catalogo.de(pid)?.soloBarra ? [{ t: "Soltar en el escritorio", i: "go-down-symbolic", f: () => Diseno.enFondo(pid, 0.5, 0.4) }] : []),
                    ...(de !== "suelta" && de !== "dock" ? [{ t: "Agregar al lado…", i: "list-add-symbolic", f: () => abrirCatalogo(x, y, de, pid) }] : []),
                    ...(de === "dock" ? [] : Piezas.menu(pid, ventana.screen, x, y)),
                    { t: "Quitar", i: "list-remove-symbolic", f: () => quitar(pid, de) }] };
            }
            function rodar(pid: string, de: string, n: int): void {
                if (de === "suelta") Diseno.agrandar(pid, n);
                else if (de === "dock") Diseno.cambiar({ dockIcono: Math.max(dockMinimo, Math.min(dockMaximo, Diseno.dockIcono + n * pasoDock)) });
            }
            function abrirCatalogo(x: real, y: real, zona: var, antes: var): void { adentro = ""; agregar = { x, y, zona: zona ?? "", antes: antes ?? null }; }

            // ---- Lo que se ve
            Rectangle { anchors.fill: parent; gradient: Gradient { GradientStop { position: 0; color: Tema.fondo } GradientStop { position: 1; color: Qt.tint(Tema.fondo, Qt.alpha(Tema.acento, 0.35)) } } }
            Image { anchors.fill: parent; source: Tema.fondoPantalla; asynchronous: true; fillMode: Image.PreserveAspectCrop; sourceSize { width: ventana.width; height: ventana.height } }
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: e => { if (e.button === Qt.RightButton) taller.abrirCatalogo(e.x, e.y); else { taller.adentro = ""; taller.agregar = null; } }
            }

            Repeater {
                id: sueltas
                model: ScriptModel { values: Diseno.sueltas.map(s => s.id) }
                Item {
                    id: suelta
                    required property string modelData
                    readonly property string pid: modelData
                    readonly property var datos: Diseno.suelta(pid) ?? ({ x: 0, y: 0 })
                    readonly property real escala: datos.escala ?? 1
                    readonly property real ancho: copia.width * escala
                    readonly property real largo: copia.height * escala
                    x: Diseno.deFraccion(datos.x, taller.width, ancho)
                    y: Diseno.deFraccion(datos.y, taller.height, largo)
                    width: copia.width; height: copia.height
                    scale: escala
                    transformOrigin: Item.TopLeft
                    visible: copia.esta
                    Pieza { id: copia; pid: suelta.pid; donde: "fondo"; mesa: taller; salida: ventana.screen?.name ?? "" }
                    Agarre { mesa: taller; pid: suelta.pid; de: "suelta" }
                }
            }

            // La barra: se agarra de cualquier parte vacía.
            Vidrio {
                id: barra
                property bool agarrada: false
                readonly property real suya: Diseno.abajo ? taller.height - Diseno.barra.lejos - height : Diseno.barra.lejos
                x: Diseno.margen
                width: taller.width - 2 * Diseno.margen
                height: Diseno.alto
                radius: height / 2
                Binding { target: barra; property: "y"; value: barra.suya; when: !barra.agarrada; restoreMode: Binding.RestoreNone }
                border { width: tomaBarra.containsMouse || agarrada ? 2 : 1; color: tomaBarra.containsMouse || agarrada ? Tema.acento : Tema.borde }
                MouseArea {
                    id: tomaBarra
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                    property real desde
                    property bool arrepentida: false // Escape con la barra en la mano: no la sigue más hasta volver a agarrarla
                    onPressed: e => { desde = e.y; arrepentida = false; taller.adentro = ""; }
                    onPositionChanged: e => {
                        if (!(pressedButtons & Qt.LeftButton) || arrepentida) return;
                        barra.agarrada = true;
                        const y = mapToItem(taller, 0, e.y).y - desde, fin = taller.height - barra.height;
                        barra.y = y < taller.bordeBarra ? Diseno.pegada : y > fin - taller.bordeBarra ? fin - Diseno.pegada : Math.round(y);
                    }
                    onReleased: {
                        if (!barra.agarrada) return;
                        const abajo = barra.y + barra.height / 2 > taller.height / 2;
                        Diseno.cambiar({ barra: Object.assign({}, Diseno.barra, { borde: abajo ? "abajo" : "arriba", lejos: Math.round(abajo ? taller.height - barra.height - barra.y : barra.y) }) });
                        listo.restart();
                    }
                    onCanceled: barra.agarrada = false
                    Timer { id: listo; interval: taller.msGuardado; onTriggered: barra.agarrada = false } // hasta que vuelva guardado, para que no salte
                    onClicked: e => {
                        if (e.button !== Qt.RightButton) return;
                        const d = tira.destino(e.x, ""), p = mapToItem(taller, e.x, e.y), donde = (borde, lejos) => Diseno.cambiar({ barra: Object.assign({}, Diseno.barra, { borde, lejos }) });
                        Motor.menu = { pantalla: ventana.screen, x: p.x, y: p.y, lista: [
                            { t: "Agregar acá…", i: "list-add-symbolic", f: () => taller.abrirCatalogo(p.x, p.y, d.zona, d.antes) },
                            { t: "Barra arriba", i: "go-top-symbolic", f: () => donde("arriba", Diseno.pegada) },
                            { t: "Barra abajo", i: "go-bottom-symbolic", f: () => donde("abajo", Diseno.pegada) }] };
                    }
                }
                FilaBarra { id: tira; anchors.fill: parent; mesa: taller; salida: ventana.screen?.name ?? "" }
                Rectangle { visible: taller.cae?.donde === "barra"; x: (taller.cae?.x ?? 0) - width / 2; anchors.verticalCenter: parent.verticalCenter; width: taller.grosorMarca; height: Tema.altoPieza; radius: 2; color: Tema.segundo }
            }

            // El dock: los fijados. Se ordenan, se sacan y se suman.
            Vidrio {
                id: dock
                anchors.horizontalCenter: parent.horizontalCenter
                y: taller.height - height - Diseno.dockLejos - (Diseno.abajo && Diseno.reserva ? Diseno.barra.lejos + Diseno.alto : 0)
                width: Math.max(120, iconos.width + Diseno.dockLados)
                height: Diseno.dockAlto
                radius: Diseno.dockRadio
                MouseArea { anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: e => { if (e.button === Qt.RightButton) { const p = mapToItem(taller, e.x, e.y); taller.abrirCatalogo(p.x, p.y); } } }
                function destino(x: real): var {
                    for (let i = 0; i < fijadas.count; ++i) { const p = fijadas.itemAt(i); if (p && p.visible && x < iconos.x + p.x + p.width / 2) return { antes: p.modelData, x: iconos.x + p.x - iconos.spacing / 2 }; }
                    return { antes: null, x: iconos.x + iconos.width + iconos.spacing / 2 };
                }
                Row {
                    id: iconos
                    anchors.centerIn: parent
                    spacing: Tema.juntas
                    Repeater {
                        id: fijadas
                        model: ScriptModel { values: Diseno.dock }
                        Item {
                            id: fijada
                            required property string modelData
                            readonly property var c: Catalogo.de("app:" + modelData)
                            visible: c !== null
                            width: Diseno.dockLugarAncho; height: Diseno.dockLugarAlto
                            Icono { nombre: fijada.c?.app ?? ""; implicitSize: Diseno.dockIcono; anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: Diseno.dockSubeIcono } }
                            Agarre { mesa: taller; pid: "app:" + fijada.modelData; de: "dock" }
                        }
                    }
                }
                Rectangle { visible: taller.cae?.donde === "dock"; x: (taller.cae?.x ?? 0) - width / 2; anchors.verticalCenter: parent.verticalCenter; width: taller.grosorMarca; height: Diseno.dockIcono; radius: 2; color: Tema.segundo }
            }

            // Lo que trae adentro la pieza tocada: cada parte se puede arrastrar afuera.
            Vidrio {
                id: menu
                readonly property var c: taller.adentro ? Catalogo.de(taller.adentro) : null
                readonly property var partes: (c?.partes ?? (c ? [taller.adentro] : [])).filter(p => Catalogo.de(p)?.si?.() ?? true)
                readonly property bool encima: taller.cerca.y + taller.cerca.height / 2 > taller.height / 2
                readonly property int separa: 8 // de la pieza que se tocó
                readonly property int cabecera: 58 // el nombre y el renglón que explica
                readonly property int pie: 8
                readonly property real lugar: encima ? taller.cerca.y - 24 : taller.height - taller.cerca.y - taller.cerca.height - 40
                visible: c !== null
                opacity: taller.lleva?.de === "menu" ? Tema.apagado : 1
                width: 452 // entra la parte más ancha, Gasta, con su margen
                height: Math.min(contenido.height + cabecera + pie, lugar)
                x: Math.max(Diseno.margen, Math.min(taller.width - width - Diseno.margen, taller.cerca.x + (taller.cerca.width - width) / 2))
                y: encima ? taller.cerca.y - height - separa : taller.cerca.y + taller.cerca.height + separa
                color: Qt.alpha(Tema.fondo, 0.94)
                MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
                Letra { x: 16; y: 12; text: menu.c?.n ?? ""; tamano: Tema.letraGrande; fuerte: true }
                Letra { x: 16; y: 33; text: "Arrastrá una parte afuera, o a la barra"; tamano: Tema.letraChica; color: Tema.tenue }
                Flickable {
                    anchors { fill: parent; topMargin: menu.cabecera; leftMargin: 16; rightMargin: 16; bottomMargin: menu.pie }
                    contentHeight: contenido.height
                    clip: true
                    interactive: contentHeight > height
                    Flow {
                        id: contenido
                        width: parent.width
                        spacing: 12
                        Repeater {
                            model: ScriptModel { values: menu.partes }
                            Item {
                                id: parte
                                required property string modelData
                                width: suya.width; height: suya.height
                                Pieza { id: suya; pid: parte.modelData; donde: "menu"; mesa: taller }
                                Agarre { mesa: taller; pid: parte.modelData; de: "menu" }
                            }
                        }
                    }
                }
            }

            CatalogoVista { id: catalogo; mesa: taller; visible: taller.agregar !== null; opacity: taller.lleva ? 0 : 1 }

            // Las guías y lo que va en la mano.
            Rectangle { visible: taller.cae?.donde === "fondo" && taller.cae.gx >= 0; x: taller.cae?.gx ?? 0; width: 1; height: parent.height; color: Tema.segundo; opacity: 0.8 }
            Rectangle { visible: taller.cae?.donde === "fondo" && taller.cae.gy >= 0; y: taller.cae?.gy ?? 0; height: 1; width: parent.width; color: Tema.segundo; opacity: 0.8 }
            Item {
                id: fantasma
                property point dedo
                readonly property bool enFondo: taller.cae?.donde === "fondo"
                readonly property real escala: taller.lleva ? Diseno.suelta(taller.lleva.pid)?.escala ?? 1 : 1
                visible: taller.lleva !== null
                width: (mano.item?.width ?? 60) * escala
                height: (mano.item?.height ?? 40) * escala
                x: enFondo ? taller.cae.x : dedo.x - taller.dedoAdentro
                y: enFondo ? taller.cae.y : dedo.y - taller.dedoAdentro
                Loader {
                    id: mano
                    active: taller.lleva !== null
                    scale: fantasma.escala
                    transformOrigin: Item.TopLeft
                    visible: fantasma.enFondo
                    sourceComponent: Pieza { pid: taller.lleva?.pid ?? "espacio"; donde: "fondo"; mesa: taller; salida: ventana.screen?.name ?? "" }
                }
                Vidrio {
                    visible: !fantasma.enFondo
                    readonly property var c: taller.lleva ? Catalogo.de(taller.lleva.pid) : null
                    width: rotulo.width + 24; height: 36; radius: height / 2
                    color: taller.cae?.donde === "fuera" ? Qt.alpha(Tema.alerta, 0.85) : Qt.alpha(Tema.fondo, 0.92)
                    border.color: Tema.acento
                    Row { id: rotulo; anchors.centerIn: parent; spacing: 8; Icono { visible: !!parent.parent.c?.app; nombre: parent.parent.c?.app ?? ""; implicitSize: 20 } Simbolo { visible: !parent.parent.c?.app; nombre: parent.parent.c?.i ?? ""; anchors.verticalCenter: parent.verticalCenter } Letra { text: parent.parent.c?.n ?? ""; anchors.verticalCenter: parent.verticalCenter } }
                }
            }

            // Abajo: qué se puede hacer. Mientras se arrastra, es el cesto.
            Vidrio {
                id: cesto
                readonly property bool tirar: taller.lleva !== null && !["menu", "catalogo"].includes(taller.lleva.de)
                anchors.horizontalCenter: parent.horizontalCenter
                y: dock.y - height - 16
                width: (tirar ? tacho.width : ayuda.width) + 36
                height: 46
                radius: height / 2
                color: tirar ? Qt.alpha(Tema.alerta, taller.cae?.donde === "fuera" ? 0.75 : 0.4) : Qt.alpha(Tema.fondo, 0.92)
                visible: taller.agregar === null || taller.lleva !== null
                Row { id: tacho; visible: cesto.tirar; anchors.centerIn: parent; spacing: 10; Simbolo { nombre: "user-trash-symbolic"; anchors.verticalCenter: parent.verticalCenter } Letra { text: "Soltá acá para quitar"; tamano: Tema.letraMedia; anchors.verticalCenter: parent.verticalCenter } }
                Row {
                    id: ayuda
                    visible: !cesto.tirar
                    anchors.centerIn: parent
                    spacing: 8
                    // En una pantalla angosta se acorta el texto, no los botones.
                    Letra { width: Math.min(implicitWidth, taller.width - botones.width - 60); anchors.verticalCenter: parent.verticalCenter; rightPadding: 8; color: taller.aviso ? Tema.segundo : Tema.texto; text: taller.aviso || "Arrastrá para mover · clic para ver adentro · clic derecho para agregar · rueda para agrandar" }
                    Row {
                        id: botones
                        spacing: parent.spacing
                        anchors.verticalCenter: parent.verticalCenter
                        Boton { implicitHeight: Tema.altoBoton; anchors.verticalCenter: parent.verticalCenter; relleno: true; onTocado: taller.abrirCatalogo(taller.width / 2, taller.height / 2); Row { spacing: Tema.juntas; Simbolo { nombre: "list-add-symbolic"; implicitSize: 14; anchors.verticalCenter: parent.verticalCenter } Letra { text: "Agregar" } } }
                        Boton { visible: Diseno.pasado.length > 0; implicitHeight: Tema.altoBoton; anchors.verticalCenter: parent.verticalCenter; relleno: true; seguido: true; onTocado: Diseno.deshacer(); Letra { text: "Deshacer" } }
                        Boton { implicitHeight: Tema.altoBoton; anchors.verticalCenter: parent.verticalCenter; relleno: true; onTocado: { Diseno.restaurar(); taller.decir("Como venía de fábrica. “Deshacer” vuelve a lo tuyo"); } Letra { text: "Como venía" } }
                        Boton { implicitHeight: Tema.altoBoton; anchors.verticalCenter: parent.verticalCenter; activo: true; onTocado: Motor.panel = ""; Letra { text: "Listo (Esc)" } }
                    }
                }
            }
        }
    }
}
