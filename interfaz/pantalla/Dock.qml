// SPDX-License-Identifier: GPL-3.0-only
// IDEA de Dash to Dock: fijadas + abiertas, y se corre cuando una ventana lo tapa. El cálculo está en nucleo/src/ventanas/estado.cpp.
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.componentes
import qs.servicios

PanelWindow {
    id: dock
    required property var modelData
    screen: modelData
    readonly property bool tapado: Motor.escritorios.some(e => e.activo && e.tapaDock && e.salida === screen?.name) // cada monitor mira lo suyo
    readonly property bool visto: Motor.ajustes.dockSiempre || !tapado || Motor.vista || retenido
    // Se queda un ratito después de irse el mouse, para poder cruzar desde el borde.
    readonly property bool llamado: borde.hovered || zona.hovered || opciones.visible || vistas.visible
    property bool retenido: false
    onLlamadoChanged: { if (llamado) { soltar.stop(); retenido = true; } else soltar.restart(); }
    readonly property int msCruzar: 350 // lo que se tarda en ir del borde de la pantalla al dock, o de un ícono a su vista
    readonly property int msMenu: 450 // lo mismo para el menú, que queda más lejos
    readonly property int msOtraVista: 120 // con una vista ya abierta, pasar a la de al lado es casi al instante
    readonly property int aire: 76 // sobre los íconos: ahí se agrandan y sale el nombre
    readonly property int sobreElDock: 42 // de los íconos para arriba, hasta donde apoyan el menú y las vistas
    readonly property int borde: 8 // lo menos que queda entre las vistas y el costado de la pantalla
    readonly property int puntos: 4 // cuántos como mucho, uno por ventana
    readonly property int avisosMaximo: 9
    readonly property int vistasMaximo: Math.max(1, Math.min(5, Math.floor((width - 2 * dock.borde - vistas.margen) / (vistas.ancho + tiras.spacing)))) // las que entren
    readonly property int libre: (screen?.height ?? 0) - sube - Diseno.dockIcono - sobreElDock - dock.borde // lo que puede medir de alto el menú
    readonly property int nombreMaximo: 40 // letras
    Timer { id: soltar; interval: dock.msCruzar; onTriggered: dock.retenido = false }
    readonly property var lista: {
        const r = (Motor.ajustes.fijadas ?? []).filter(i => Motor.fichas[i]).map(i => ({ clave: i, id: i, icono: Motor.fichas[i].icono, nombre: Motor.fichas[i].nombre, ventanas: [] }));
        for (const v of Motor.ventanas) {
            if (v.escondida && v.deGaveta !== false) continue; // las minimizadas siguen en el dock
            const clave = v.aplicacion || v.app;
            let e = r.find(x => x.clave === clave);
            if (!e) r.push(e = { clave, id: v.aplicacion, icono: v.icono, nombre: v.titulo, ventanas: [], suelta: true });
            e.ventanas.push(v);
        }
        return r;
    }
    // Ocupa todo el ancho y nunca cambia de tamaño: si crecía antes del primer dibujo, a veces quedaba estirado. "mask" deja pasar los clics.
    anchors { bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    implicitHeight: Diseno.dockIcono + aire
    readonly property int sube: Diseno.abajo && Diseno.reserva ? Diseno.barra.lejos + Diseno.alto : 0 // la barra está abajo: el dock va encima de ella
    margins.bottom: sube
    color: "transparent"
    WlrLayershell.namespace: "horyzon-dock"
    WlrLayershell.keyboardFocus: teclado.foco
    Teclado { id: teclado; encima: zona.hovered }
    WlrLayershell.layer: WlrLayer.Top
    mask: Region { item: fondo }
    BackgroundEffect.blurRegion: Region { item: dock.visto ? fondo : null; radius: Diseno.dockRadio }

    function encajonar(a: var): void {
        const c = Motor.ajustes.cajon ?? [];
        const ya = c.some(g => g.apps.includes(a.id));
        Motor.ajustar({ cajon: ya ? c.filter(g => !g.apps.includes(a.id)) : [...c, { nombre: a.id, titulo: a.nombre, apps: [a.id, ...a.ventanas.map(v => v.app).filter(x => x !== a.id)], alto: 0.8 }] });
    }
    function avisarTamano(): void { Motor.pedir("dock", { ancho: fondo.width, alto: fondo.height + Diseno.dockLejos + sube }); }
    onSubeChanged: avisarTamano()
    Component.onCompleted: avisarTamano()

    function rodar(e: var, paso: int): void {
        const n = e.ventanas.length;
        if (!n) return;
        const i = e.ventanas.findIndex(v => v.foco);
        if (i < 0 || n > 1) Motor.pedir("enfocar", { id: e.ventanas[i < 0 ? 0 : (i + paso + n) % n].id });
    }
    function tocar(e: var, boton: int, centro: real): void {
        vistas.visible = false;
        if (boton === Qt.RightButton) { opciones.abrir(e, centro); return; }
        if (boton === Qt.MiddleButton || !e.ventanas.length) { Motor.pedir("abrir", { id: e.id }); return; }
        // Si ya está adelante, pasa a la siguiente ventana de la misma aplicación.
        const i = e.ventanas.findIndex(v => v.foco);
        Motor.pedir("enfocar", { id: e.ventanas[(i + 1) % e.ventanas.length].id });
    }

    // Tira de 2 píxeles en el borde que llama al dock cuando está escondido.
    PanelWindow {
        screen: dock.screen
        anchors.bottom: true
        exclusionMode: ExclusionMode.Ignore
        implicitWidth: fondo.width
        implicitHeight: 2
        color: "transparent"
        WlrLayershell.namespace: "horyzon-borde"
        Item { anchors.fill: parent; HoverHandler { id: borde } }
    }
    Redibujo { mira: dock.width }
    Vidrio {
        id: fondo
        visible: dock.lista.length > 0 // sin nada fijado ni abierto quedaba una tirita vacía
        HoverHandler { id: zona }
        radius: Diseno.dockRadio
        width: fila.width + Diseno.dockLados
        height: Diseno.dockAlto
        scale: Math.min(1, (dock.width - 2 * dock.borde) / width) // con muchos programas abiertos se achica, para que entren todos
        transformOrigin: Item.Bottom
        onWidthChanged: dock.avisarTamano()
        anchors.horizontalCenter: parent.horizontalCenter
        y: dock.visto ? dock.height - height - Diseno.dockLejos : dock.height + 6
        Behavior on y { Mover {} }
        Row {
            id: fila
            anchors.centerIn: parent
            spacing: Tema.juntas
            Repeater {
                model: ScriptModel { values: dock.lista; objectProp: "clave" }
                Item {
                    id: item
                    required property var modelData
                    readonly property bool foco: modelData.ventanas.some(v => v.foco)
                    width: Diseno.dockLugarAncho
                    height: Diseno.dockLugarAlto
                    Rectangle { anchors { fill: parent; bottomMargin: 2 } radius: 13; color: item.foco ? Qt.alpha(Tema.acento, 0.22) : raton.containsMouse ? Qt.alpha(Tema.texto, 0.08) : "transparent" }
                    Icono {
                        nombre: item.modelData.icono
                        implicitSize: Diseno.dockIcono
                        anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: Diseno.dockSubeIcono }
                        scale: raton.pressed ? 0.9 : raton.containsMouse ? 1.1 : 1
                        Behavior on scale { Mover { tipo: "abrir" } }
                    }
                    Row {
                        anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter }
                        spacing: 3
                        Repeater {
                            model: Math.min(item.modelData.ventanas.length, dock.puntos)
                            Rectangle { width: item.foco ? 8 : 4; height: 4; radius: height / 2; color: item.foco ? Tema.acento : Tema.tenue }
                        }
                    }
                    Rectangle {
                        readonly property int n: Avisos.cuantos(item.modelData.id, item.modelData.nombre)
                        visible: n > 0
                        anchors { right: parent.right; top: parent.top }
                        width: Math.max(18, cuantos.implicitWidth + 9); height: 18; radius: height / 2
                        color: Tema.alerta
                        Letra { id: cuantos; anchors.centerIn: parent; text: parent.n > dock.avisosMaximo ? dock.avisosMaximo + "+" : parent.n; tamano: Tema.letraMini; fuerte: true; color: Tema.fondo }
                    }
                    MouseArea {
                        id: raton
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                        onContainsMouseChanged: if (containsMouse && item.modelData.ventanas.length) vistas.pedir(item.modelData, item.mapToItem(null, item.width / 2, 0).x); else vistas.espera.stop()
                        onWheel: e => { const n = Muesca.sumar(e.angleDelta.y); if (n) dock.rodar(item.modelData, n > 0 ? -1 : 1); }
                        onClicked: e => dock.tocar(item.modelData, e.button, item.mapToItem(null, item.width / 2, 0).x)
                        onDoubleClicked: {} // uno solo, ver Boton: si no, abría el programa dos veces
                    }
                    Vidrio {
                        visible: raton.containsMouse && !opciones.visible && !vistas.visible
                        color: Tema.fondo
                        radius: 9
                        width: nombre.width + 18
                        height: 26
                        anchors { bottom: parent.top; bottomMargin: 10; horizontalCenter: parent.horizontalCenter }
                        Text { id: nombre; anchors.centerIn: parent; text: parent.visible ? item.modelData.nombre.slice(0, dock.nombreMaximo) : ""; textFormat: Text.PlainText; color: Tema.texto; font { family: Tema.letra; pixelSize: Tema.letraNormal } }
                    }
                }
            }
        }
    }
    PopupWindow {
        id: opciones
        property var app: null
        property real centro: 0
        function abrir(e: var, x: real): void { visible = false; centro = x; app = e; visible = true; }
        // Apoyado por abajo y al medio: al abrirse todavía no sabe su tamaño. Con cuentas de alto y ancho aparecía encima del ícono y después subía,
        // y Hyprland seguía creyendo que el mouse estaba sobre "Cerrar".
        anchor { window: dock; gravity: Edges.Top; rect.x: opciones.centro; rect.y: dock.height - Diseno.dockIcono - dock.sobreElDock }
        implicitWidth: 260
        implicitHeight: columna.height + 2 * columna.anchors.margins
        readonly property int alMenos: 3 * Tema.altoBoton // renglones de ventanas que siempre se ven
        color: "transparent"
        // Se cierra solo al alejar el mouse del dock y del menú.
        Timer { interval: dock.msMenu; running: opciones.visible && !zona.hovered && !encimaMenu.hovered; onTriggered: opciones.visible = false }
        Vidrio {
            anchors.fill: parent
            HoverHandler { id: encimaMenu }
            color: Tema.fondo
            Column {
                id: columna
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 6 }
                component Opcion: Boton {
                    required property var modelData
                    width: columna.width
                    height: Tema.altoBoton
                    radius: 9
                    onTocado: { modelData.f(); opciones.visible = false; }
                    Text { width: columna.width - 20; elide: Text.ElideRight; text: parent.parent.modelData.t; textFormat: Text.PlainText; color: parent.parent.modelData.peligro ? Tema.alerta : Tema.texto; font { family: Tema.letra; pixelSize: Tema.letraNormal } }
                }
                // Las ventanas se pueden bajar con la rueda; lo que se hace con ellas queda siempre a la vista. Con veinte abiertas, "Cerrar" caía fuera de la pantalla.
                Flickable {
                    width: parent.width
                    height: Math.min(contentHeight, Math.max(opciones.alMenos, dock.libre - acciones.height - 2 * columna.anchors.margins))
                    contentHeight: abiertas.height
                    clip: true
                    Column { id: abiertas; Repeater { model: (opciones.app?.ventanas ?? []).map(v => ({ t: v.titulo, f: () => Motor.pedir("enfocar", { id: v.id }) })); Opcion {} } }
                }
                Column { id: acciones; Repeater {
                    model: opciones.app ? [
                        ...(opciones.app.id ? [{ t: "Ventana nueva", f: () => Motor.pedir("abrir", { id: opciones.app.id }) },
                            Diseno.opcionFijar(opciones.app.id),
                            { t: (Motor.ajustes.cajon ?? []).some(g => g.apps.includes(opciones.app.id)) ? "Sacar del cajón" : "Poner en el cajón", f: () => dock.encajonar(opciones.app) }] : []),
                        ...(opciones.app.ventanas.length ? [
                            ...Ventanas.opciones(opciones.app.ventanas)] : [])
                    ] : []
                    Opcion {}
                } }
            }
        }
    }
    // Vista previa de las ventanas. IDEA de Dash to Panel y de la barra de Windows. Las fotos las saca el motor (miniaturas.cpp).
    PopupWindow {
        id: vistas
        property var app: null
        property var otra: null
        property real centro: 0
        property real otroCentro: 0
        property alias espera: demora
        readonly property var ventanas: (dock.lista.find(x => x.clave === app?.clave)?.ventanas ?? []).slice(0, dock.vistasMaximo)
        function pedir(e: var, x: real): void { otra = e; otroCentro = x; demora.interval = visible ? dock.msOtraVista : dock.msCruzar; demora.restart(); }
        Timer {
            id: demora
            onTriggered: {
                if (opciones.visible || (vistas.visible && vistas.app?.clave === vistas.otra?.clave)) return;
                vistas.visible = false;
                Motor.miniaturas = ({});
                vistas.app = vistas.otra;
                vistas.centro = vistas.otroCentro;
                Motor.pedir("miniaturas", { ids: vistas.ventanas.map(v => v.id) });
                vistas.visible = true;
            }
        }
        onVentanasChanged: if (!ventanas.length) visible = false
        // Al cerrarse se borran: son fotos de tus ventanas.
        onVisibleChanged: if (!visible) Motor.pedir("miniaturas", { ids: [] })
        anchor { window: dock; gravity: Edges.Top; rect.x: vistas.centro; rect.y: dock.height - Diseno.dockIcono - dock.sobreElDock }
        readonly property int margen: 10
        readonly property int ancho: 256 // de cada una
        implicitWidth: tiras.width + 2 * margen
        implicitHeight: tiras.height + 2 * margen
        color: "transparent"
        Timer { interval: dock.msCruzar; running: vistas.visible && !zona.hovered && !encimaVistas.hovered; onTriggered: vistas.visible = false }
        Vidrio {
            anchors.fill: parent
            color: Tema.fondo
            HoverHandler { id: encimaVistas }
            Row {
                id: tiras
                anchors.centerIn: parent
                spacing: 8
                Repeater {
                    model: ScriptModel { values: vistas.ventanas; objectProp: "id" }
                    Rectangle {
                        id: tira
                        required property var modelData
                        readonly property var foto: Motor.miniaturas[modelData.id] ?? null
                        width: vistas.ancho; height: 192; radius: Tema.radioCuadro
                        color: modelData.foco ? Qt.alpha(Tema.acento, 0.22) : sobre.containsMouse ? Tema.sobre : Qt.alpha(Tema.superficie, 0.6)
                        Letra { x: 10; y: 8; width: parent.width - 44; text: tira.modelData.titulo }
                        Item {
                            anchors { fill: parent; topMargin: 32; margins: 8 }
                            Image { anchors.centerIn: parent; visible: tira.foto !== null; source: Motor.direccion(tira.foto?.ruta ?? ""); width: tira.foto?.ancho ?? 0; height: tira.foto?.alto ?? 0; cache: false }
                            Icono { anchors.centerIn: parent; visible: tira.foto === null; nombre: tira.modelData.icono; implicitSize: 56 }
                        }
                        MouseArea { id: sobre; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; acceptedButtons: Qt.LeftButton | Qt.MiddleButton; onClicked: e => { Motor.pedir(e.button === Qt.MiddleButton ? "cerrar" : "enfocar", { id: tira.modelData.id }); if (e.button === Qt.LeftButton) vistas.visible = false; } }
                        Boton { anchors { right: parent.right; top: parent.top; margins: 3 } onTocado: Motor.pedir("cerrar", { id: tira.modelData.id }); Simbolo { nombre: "window-close-symbolic"; implicitSize: 13 } }
                    }
                }
            }
        }
    }
}
