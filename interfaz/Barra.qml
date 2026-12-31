// SPDX-License-Identifier: GPL-3.0-only
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import Quickshell.Services.SystemTray
import Quickshell.Wayland
import Quickshell.Widgets
import qs.componentes

PanelWindow {
    id: barra
    required property var modelData
    screen: modelData
    anchors { top: true; left: true; right: true }
    margins { top: 8; left: 12; right: 12 }
    implicitHeight: 38
    color: "transparent"
    WlrLayershell.namespace: "tero-barra"
    BackgroundEffect.blurRegion: Region { item: fondo; radius: fondo.radius }

    readonly property var parlante: Pipewire.defaultAudioSink
    readonly property var musica: Sonido.musica?.isPlaying ? Sonido.musica : null
    PwObjectTracker { objects: [barra.parlante] }
    SystemClock { id: reloj; precision: SystemClock.Minutes }
    IdleInhibitor { window: barra; enabled: Motor.cafe || Motor.juego }

    // Un programa que recibe sonido: el micrófono, o lo que se escucha.
    readonly property var escuchan: Pipewire.nodes.values.filter(n => n.audio && n.isStream && !n.isSink && n.name !== "tero-rayas")
    readonly property var actual: Motor.ventanas.find(v => v.id === Motor.actual) ?? null
    property var llevada: null // la ventana que se arrastra de un grupo a otro
    property var encima: null
    property real dedo: 0
    function grupoEn(x: real): var {
        let mejor = null, d = 30;
        for (let i = 0; i < grupos.count; ++i) { const g = grupos.itemAt(i); if (!g) continue; const p = g.mapToItem(null, 0, 0).x, l = Math.max(p - x, x - p - g.width, 0); if (l < d) { d = l; mejor = g; } }
        return mejor;
    }
    component Dato: Letra { anchors.verticalCenter: parent?.verticalCenter }

    Vidrio {
        id: fondo
        anchors.fill: parent
        radius: height / 2

        Row {
            anchors { left: parent.left; leftMargin: 6; verticalCenter: parent.verticalCenter }
            spacing: 6
            Boton {
                activo: Motor.vista
                onTocado: Motor.pedir("vista")
                Simbolo { nombre: "view-grid-symbolic" }
            }
            Repeater {
                id: grupos
                model: ScriptModel { values: Motor.escritorios.filter(e => e.salida === barra.screen.name); objectProp: "id" }
                Grupo {
                    required property var modelData
                    anchors.verticalCenter: parent.verticalCenter
                    grupo: modelData
                    destino: barra.encima === this
                    onLleva: (v, x) => { barra.llevada = v; barra.dedo = x; barra.encima = barra.grupoEn(x); }
                    onSuelta: (v, x) => {
                        const g = v ? barra.grupoEn(x) : null;
                        barra.llevada = null; barra.encima = null;
                        if (g && g.grupo.id !== v.escritorio) Motor.pedir("llevar", { id: v.id, escritorio: g.grupo.id });
                    }
                }
            }
            // Los botones de la ventana: en este escritorio las ventanas no tienen barra propia. IDEA de Unite (GNOME) y Unity.
            Row {
                id: botones
                visible: barra.actual !== null
                spacing: 0
                Boton { onTocado: Motor.pedir("minimizar", { id: barra.actual.id }); Simbolo { nombre: "window-minimize-symbolic"; implicitSize: 15 } }
                Boton { onTocado: Motor.pedir("agrandar", { id: barra.actual.id }); Simbolo { nombre: "window-maximize-symbolic"; implicitSize: 15 } }
                Boton { fondoActivo: Qt.alpha(Tema.alerta, 0.5); activo: encima; onTocado: Motor.pedir("cerrar", { id: barra.actual.id }); Simbolo { nombre: "window-close-symbolic"; implicitSize: 15 } }
            }
            Boton {
                readonly property real lugar: medio.x - botones.x - botones.width - 50
                visible: barra.actual !== null && lugar > 40
                activo: Motor.panel === "acomodar"
                onTocado: b => { if (b === Qt.MiddleButton) Motor.pedir("cerrar", { id: barra.actual.id }); else Motor.alternarPanel("acomodar"); }
                onRueda: p => Motor.pedir("andar", { dato: p > 0 ? "izquierda" : "derecha" })
                Letra {
                    id: titulo
                    width: Math.min(implicitWidth, 420, parent.parent.lugar)
                    elide: Text.ElideRight
                    color: Tema.tenue
                    text: barra.actual?.titulo ?? ""
                }
            }
        }
        Icono { visible: barra.llevada !== null; z: 2; nombre: barra.llevada?.icono ?? ""; implicitSize: 26; x: barra.dedo - 13; anchors.verticalCenter: parent.verticalCenter }

        Boton {
            id: medio
            anchors.centerIn: parent
            activo: Motor.panel === "avisos"
            onTocado: Motor.alternarPanel("avisos")
            Row {
                spacing: 8
                Dato { text: reloj.date.toLocaleString(Qt.locale("es_AR"), "ddd d MMM  HH:mm") }
                Simbolo { visible: Clima.ahora !== null; nombre: (Clima.ahora?.icono ?? "weather-clear") + "-symbolic"; tinta: Tema.tenue }
                Dato { visible: Clima.ahora !== null; text: (Clima.ahora?.t ?? 0) + "°"; color: Tema.tenue }
                Rectangle { visible: Avisos.lista.length > 0; width: 7; height: 7; radius: 4; color: Tema.segundo; anchors.verticalCenter: parent.verticalCenter }
            }
        }

        Row {
            anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
            spacing: 2
            Boton {
                visible: barra.musica !== null
                activo: Motor.panel === "musica"
                onTocado: b => b === Qt.RightButton ? barra.musica.next() : b === Qt.MiddleButton ? barra.musica.togglePlaying() : Motor.alternarPanel("musica")
                Row {
                    spacing: 6
                    Simbolo { nombre: "audio-x-generic-symbolic"; tinta: Tema.segundo }
                    Dato { width: Math.min(implicitWidth, 160); elide: Text.ElideRight; text: barra.musica?.trackTitle ?? "" }
                }
            }
            Repeater {
                model: ScriptModel { values: Motor.cajon; objectProp: "nombre" }
                Boton {
                    required property var modelData
                    activo: modelData.visible
                    onTocado: Motor.pedir("cajon", { dato: modelData.nombre })
                    Icono { nombre: parent.parent.modelData.icono; implicitSize: 20; opacity: parent.parent.modelData.abierta ? 1 : 0.55 }
                    Rectangle { visible: parent.parent.modelData.urgente || Avisos.cuantos(parent.parent.modelData.nombre, parent.parent.modelData.titulo ?? "") > 0; x: 14; width: 7; height: 7; radius: 4; color: Tema.alerta }
                }
            }
            Repeater {
                model: SystemTray.items
                Boton {
                    id: bandeja
                    required property var modelData
                    onTocado: b => {
                        if (b === Qt.LeftButton && !modelData.onlyMenu) modelData.activate();
                        else if (b === Qt.MiddleButton) modelData.secondaryActivate();
                        else if (modelData.hasMenu) menu.open();
                    }
                    IconImage { source: bandeja.modelData.icon; implicitSize: 18 }
                    QsMenuAnchor { id: menu; menu: bandeja.modelData.menu; anchor { item: bandeja; edges: Edges.Bottom; gravity: Edges.Bottom } }
                }
            }
            Boton {
                activo: Motor.panel === "sistema"
                onTocado: Motor.alternarPanel("sistema")
                Row {
                    spacing: 10
                    readonly property var s: Motor.sistema
                    Dato { text: Math.round((parent.s.cpu ?? 0) * 100) + "%" }
                    Dato { text: (parent.s.memoriaGB ?? 0).toFixed(1).replace(".", ",") + " GB"; color: (parent.s.memoria ?? 0) > 0.85 ? Tema.alerta : Tema.texto }
                    Dato { text: Math.round(Math.max(parent.s.temp ?? 0, parent.s.tempPlaca ?? 0)) + "°"; color: Math.max(parent.s.temp ?? 0, parent.s.tempPlaca ?? 0) > 80 ? Tema.alerta : Tema.segundo }
                }
            }
            Boton {
                activo: Motor.panel === "sonido"
                onTocado: b => { if (b === Qt.LeftButton) Motor.alternarPanel("sonido"); else if (barra.parlante?.audio) barra.parlante.audio.muted = !barra.parlante.audio.muted; }
                onRueda: p => { if (barra.parlante?.audio) barra.parlante.audio.volume = Math.max(0, Math.min(1, barra.parlante.audio.volume + p * 0.05)); }
                Row {
                    spacing: 6
                    Rayas { visible: Sonido.suena && !parent.mudo; anchors.verticalCenter: parent.verticalCenter }
                    readonly property real v: barra.parlante?.audio?.volume ?? 0
                    readonly property bool mudo: barra.parlante?.audio?.muted ?? true
                    Simbolo { nombre: "audio-volume-" + (parent.mudo ? "muted" : parent.v < 0.34 ? "low" : parent.v < 0.67 ? "medium" : "high") + "-symbolic" }
                    Dato { visible: !parent.mudo; text: Math.round(parent.v * 100) }
                }
            }
            Boton { visible: Grabadora.grabando; activo: true; fondoActivo: Qt.alpha(Tema.alerta, 0.3); onTocado: Grabadora.alternar(); Row { spacing: 6; Simbolo { nombre: "media-record-symbolic"; tinta: Tema.alerta } Dato { text: Grabadora.texto } } }
            Boton { visible: Cuenta.falta > 0; activo: Motor.panel === "tiempo"; onTocado: Motor.alternarPanel("tiempo"); Row { spacing: 6; Simbolo { nombre: "alarm-symbolic"; tinta: Tema.segundo } Dato { text: Cuenta.texto } } }
            Boton { visible: barra.escuchan.length > 0; onTocado: Motor.alternarPanel("sonido"); Simbolo { nombre: "audio-input-microphone-symbolic"; tinta: Tema.alerta } }
            Boton { visible: Motor.miran && !Grabadora.grabando; Simbolo { nombre: "screen-shared-symbolic"; tinta: Tema.alerta } }
            Boton { visible: Motor.cafe; onTocado: Motor.cafe = false; Simbolo { nombre: "preferences-desktop-screensaver-symbolic"; tinta: Tema.acento } }
            Boton { activo: Motor.panel === "copiado"; onTocado: Motor.alternarPanel("copiado"); Simbolo { nombre: "edit-paste-symbolic" } }
            Boton { activo: Motor.panel === "buscador"; onTocado: Motor.alternarPanel("buscador"); Simbolo { nombre: "system-search-symbolic" } }
            Boton { activo: Motor.panel === "control"; onTocado: Motor.alternarPanel("control"); Simbolo { nombre: "preferences-system-symbolic" } }
            Boton { activo: Motor.panel === "sesion"; onTocado: Motor.alternarPanel("sesion"); Simbolo { nombre: "system-shutdown-symbolic" } }
        }
    }
}
