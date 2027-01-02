// SPDX-License-Identifier: GPL-3.0-only
// Pantalla de bloqueo. IDEA de Dux y Caelestia (ext-session-lock): si la interfaz se cae, niri deja la pantalla tapada, y "iniciar" la vuelve a levantar bloqueada.
import QtQuick
import Qt5Compat.GraphicalEffects
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pam
import Quickshell.Wayland
import qs.componentes
import qs.servicios

Scope {
    id: raiz
    property string clave: ""
    property string mensaje: ""
    property int temblor: 0
    readonly property int seApaga: 60 // segundos sin tocar nada, ya bloqueada
    readonly property int msOtraGuardia: 5000
    readonly property int msInsistir: 500
    readonly property int sacudon: 9 // píxeles que se corre el campo con una contraseña equivocada
    readonly property size borrosa: Qt.size(960, 540) // la foto de atrás: va desenfocada, así que chica alcanza
    readonly property string pamPropio: Quickshell.env("HORYZON_PAM") ?? "" // solo para las pruebas
    readonly property int minutos: Motor.ajustes.bloquearMinutos ?? 5

    function probar(): void { if (!pam.active && clave) { mensaje = ""; pam.start(); } }

    PamContext {
        id: pam
        config: raiz.pamPropio ? "horyzon" : "login"
        configDirectory: raiz.pamPropio || "/etc/pam.d"
        onPamMessage: if (!responseRequired && message) raiz.mensaje = (raiz.mensaje + " " + message).trim() // puede llegar en varios renglones
        onResponseRequiredChanged: if (responseRequired) { respond(raiz.clave); raiz.clave = ""; }
        onCompleted: r => {
            raiz.clave = "";
            if (r === PamResult.Success) { raiz.mensaje = ""; Motor.bloqueado = false; return; }
            // Si el sistema explicó por qué no, vale eso: en Arch, tres errores traban la cuenta diez minutos y la buena tampoco entra.
            raiz.mensaje = r === PamResult.MaxTries ? "Demasiados intentos. Esperá un momento." : raiz.mensaje || "No es esa. Probá de nuevo.";
            raiz.temblor++;
        }
        onError: e => { raiz.clave = ""; raiz.mensaje = "No se pudo comprobar: " + PamError.toString(e); }
    }
    // Uno nuevo por cada tiempo elegido: a Quickshell 0.3.2, si se le cambia, no avisa nunca más. Con un juego o "No apagar" se mira acá: niri no cuenta el freno de la barra si está tapada.
    Variants {
        model: raiz.minutos > 0 ? [raiz.minutos] : []
        IdleMonitor { required property int modelData; enabled: !Motor.bloqueado && !Motor.juego && !Motor.cafe; timeout: modelData * 60 /* minutos */; respectInhibitors: true; onIsIdleChanged: if (isIdle) Motor.bloqueado = true }
    }
    IdleMonitor { enabled: Motor.bloqueado; timeout: raiz.seApaga; respectInhibitors: false; onIsIdleChanged: if (isIdle) Motor.pedir("apagarPantallas") }
    SystemClock { id: reloj; precision: SystemClock.Minutes }

    // El botón de encendido, la tapa o "systemctl suspend" duermen la PC sin pasar por el menú: se los demora hasta que la pantalla esté tapada.
    // Y "loginctl lock-session" la bloquea. "unlock-session" no la abre: lo puede pedir cualquier programa, y sería saltear la contraseña.
    readonly property string sesion: "/org/freedesktop/login1/session/" + (Quickshell.env("XDG_SESSION_ID") ?? "").replace(/^[0-9]|[^A-Za-z0-9]/g, x => "_" + x.charCodeAt(0).toString(16).padStart(2, "0"))
    property bool durmiendo: false
    function dejarDormir(): void { if (durmiendo && candado.secure) guardia.running = false; }
    onDurmiendoChanged: if (durmiendo) { Motor.bloqueado = true; dejarDormir(); }
    Process {
        id: guardia
        property bool sirve: false // si acá no hay logind, no se insiste
        running: true
        command: ["setpriv", "--pdeathsig", "TERM", "systemd-inhibit", "--what=sleep", "--mode=delay", "--who=Horyzon", "--why=Bloquear la pantalla antes de dormir",
            "gdbus", "monitor", "--system", "--dest", "org.freedesktop.login1"]
        stdout: SplitParser { onRead: l => { if (l.startsWith(raiz.sesion + ": org.freedesktop.login1.Session.Lock (")) Motor.bloqueado = true; else if (l.includes(".PrepareForSleep (true")) raiz.durmiendo = true; else if (!raiz.durmiendo) guardia.sirve = true; } }
        onExited: if (sirve) otraGuardia.start()
    }
    Timer { id: otraGuardia; interval: raiz.msOtraGuardia; onTriggered: { raiz.durmiendo = false; guardia.running = true; } } // no corre con la PC dormida: es al despertar

    // Hyprland rechaza el bloqueo si en 5 s no pudo dibujarlo: quedaba un cartel de error, sin dónde poner la contraseña. Se insiste hasta que entre.
    Timer { id: otraVez; interval: raiz.msInsistir; onTriggered: if (Motor.bloqueado) candado.locked = Qt.binding(() => Motor.bloqueado) }
    WlSessionLock {
        id: candado
        locked: Motor.bloqueado
        onSecureChanged: {
            if (secure && Motor.alBloquear) { Quickshell.execDetached(Motor.alBloquear); Motor.alBloquear = null; }
            raiz.dejarDormir();
            if (!secure && Motor.bloqueado) otraVez.start();
            // Que los demás programas sepan que está bloqueada. niri lo avisa solo; Hyprland no.
            if (Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE")) Quickshell.execDetached(["busctl", "--system", "--timeout=5", "call", "org.freedesktop.login1", "/org/freedesktop/login1/session/auto", "org.freedesktop.login1.Session", "SetLockedHint", "b", String(secure)]);
        }
        WlSessionLockSurface {
            color: Tema.fondo
            Image { id: foto; anchors.fill: parent; source: Tema.fondoPantalla; fillMode: Image.PreserveAspectCrop; sourceSize: raiz.borrosa; visible: false }
            FastBlur { anchors.fill: foto; source: foto; radius: 48; visible: foto.status === Image.Ready }
            Rectangle { anchors.fill: parent; color: Qt.alpha(Tema.fondo, 0.5) }
            Column {
                anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: parent.height * 0.17 }
                Letra { anchors.horizontalCenter: parent.horizontalCenter; text: reloj.date.toLocaleString(Qt.locale("es_AR"), "HH:mm"); tamano: 118; fuerte: true }
                Letra { anchors.horizontalCenter: parent.horizontalCenter; text: reloj.date.toLocaleString(Qt.locale("es_AR"), "dddd d 'de' MMMM"); tamano: 22; color: Tema.tenue }
            }
            Column {
                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: parent.height * 0.2 }
                spacing: 12
                Letra { anchors.horizontalCenter: parent.horizontalCenter; text: Quickshell.env("USER") ?? ""; tamano: Tema.letraTitulo; fuerte: true }
                Campo {
                    id: campo
                    anchors.horizontalCenter: parent.horizontalCenter // un aviso largo ensancha la columna
                    width: 320
                    implicitHeight: 46
                    modo: TextInput.Password
                    vacio: pam.active ? "Comprobando…" : "Contraseña"
                    texto: raiz.clave
                    onTextoChanged: raiz.clave = texto
                    onAceptado: raiz.probar()
                    Component.onCompleted: entrada.forceActiveFocus()
                    Connections {
                        target: raiz
                        function onClaveChanged(): void { if (campo.texto !== raiz.clave) campo.texto = raiz.clave; }
                        function onTemblorChanged(): void { sacudir.restart(); }
                    }
                    transform: Translate { id: corrido }
                    SequentialAnimation {
                        id: sacudir
                        loops: 3
                        NumberAnimation { target: corrido; property: "x"; to: raiz.sacudon; duration: 45 }
                        NumberAnimation { target: corrido; property: "x"; to: -raiz.sacudon; duration: 70 }
                        NumberAnimation { target: corrido; property: "x"; to: 0; duration: 45 }
                    }
                }
                Letra { anchors.horizontalCenter: parent.horizontalCenter; text: raiz.mensaje || " "; color: Tema.alerta }
            }
            Letra { visible: Avisos.lista.length > 0; anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 40 } text: Avisos.lista.length === 1 ? "1 aviso sin ver" : Avisos.lista.length + " avisos sin ver"; color: Tema.tenue }
        }
    }
}
