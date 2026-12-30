// SPDX-License-Identifier: GPL-3.0-only
// Panel de control. IDEA de los ajustes rápidos de GNOME y de las extensiones Sound Device Chooser, Removable Drive Menu, Caffeine y Clean Uptime.
import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io
import Quickshell.Networking
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import qs.componentes

Panel {
    nombre: "control"
    ancho: 412
    lado: Qt.AlignRight
    Flickable {
        id: rollo
        implicitHeight: todo.implicitHeight
        contentHeight: todo.implicitHeight
        clip: true
        Column {
            id: todo
            property string abierto: "" // red, bluetooth, salida
            readonly property real util: 380
            readonly property var parlante: Pipewire.defaultAudioSink
            readonly property var micro: Pipewire.defaultAudioSource
            readonly property var nodos: Pipewire.nodes.values.filter(n => n.audio)
            readonly property var programas: nodos.filter(n => n.isStream && n.isSink)
            readonly property var aparatos: Networking.devices.values
            readonly property var cable: aparatos.find(d => d.type === DeviceType.Wired && d.connected) ?? null
            readonly property var wifi: aparatos.find(d => d.type === DeviceType.Wifi) ?? null
            readonly property var redWifi: wifi?.networks.values.find(r => r.connected) ?? null
            readonly property var azul: Bluetooth.defaultAdapter
            readonly property var musica: Mpris.players.values.find(m => m.isPlaying) ?? Mpris.players.values[0] ?? null
            padding: 16
            spacing: 14
            function nombreDe(n: var): string { return n?.description || n?.nickname || n?.name || ""; }
            function abrir(que: string): void { abierto = abierto === que ? "" : que; }
            PwObjectTracker { objects: todo.nodos }

            component Fila: Boton {
                id: fila
                property string icono
                property string texto
                property string detalle
                width: todo.util
                implicitHeight: 34
                radius: 10
                Item {
                    width: todo.util - 20; height: 20
                    Simbolo { id: fi; nombre: fila.icono; implicitSize: 16; anchors.verticalCenter: parent.verticalCenter; tinta: fila.activo ? Tema.acento : Tema.texto }
                    Letra { anchors { left: fi.right; leftMargin: 10; right: fd.left; rightMargin: 8; verticalCenter: parent.verticalCenter } text: fila.texto }
                    Letra { id: fd; anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: fila.detalle; color: Tema.tenue; tamano: 12 }
                }
            }
            component Volumen: Row {
                id: vol
                property var nodo
                property string icono
                property bool flecha
                spacing: 10
                Boton { width: 32; height: 32; onTocado: if (vol.nodo?.audio) vol.nodo.audio.muted = !vol.nodo.audio.muted; Simbolo { nombre: vol.nodo?.audio?.muted ? "audio-volume-muted-symbolic" : vol.icono } }
                Deslizador { width: todo.util - (vol.flecha ? 126 : 84); anchors.verticalCenter: parent.verticalCenter; valor: vol.nodo?.audio?.volume ?? 0; opacity: vol.nodo?.audio?.muted ? 0.4 : 1; onCambiado: v => { if (vol.nodo?.audio) vol.nodo.audio.volume = v; } }
                Letra { width: 30; horizontalAlignment: Text.AlignRight; anchors.verticalCenter: parent.verticalCenter; text: Math.round((vol.nodo?.audio?.volume ?? 0) * 100) }
                Boton { visible: vol.flecha; width: 32; height: 32; activo: todo.abierto === "salida"; onTocado: todo.abrir("salida"); Simbolo { nombre: "go-down-symbolic"; implicitSize: 14 } }
            }

            Grid {
                columns: 2
                spacing: 12
                Llave {
                    readonly property var red: todo.cable ?? todo.wifi
                    icono: todo.cable ? "network-wired-symbolic" : todo.redWifi ? "network-wireless-symbolic" : "network-offline-symbolic"
                    titulo: todo.cable ? "Cable" : todo.redWifi?.name ?? (todo.wifi ? "Wifi" : "Red")
                    detalle: todo.cable || todo.redWifi ? (Networking.connectivity === NetworkConnectivity.Limited || Networking.connectivity === NetworkConnectivity.Portal ? "Sin internet" : "Conectado") : "Sin conexión"
                    prendido: todo.cable !== null || todo.redWifi !== null
                    onTocado: { todo.abrir("red"); if (todo.wifi) todo.wifi.scannerEnabled = todo.abierto === "red"; }
                }
                Llave {
                    visible: todo.azul !== null
                    readonly property int conectados: todo.azul?.devices.values.filter(d => d.connected).length ?? 0
                    icono: prendido ? "bluetooth-active-symbolic" : "bluetooth-disabled-symbolic"
                    titulo: "Bluetooth"
                    detalle: !prendido ? "Apagado" : conectados === 1 ? "1 conectado" : conectados ? conectados + " conectados" : "Prendido"
                    prendido: todo.azul?.enabled ?? false
                    onTocado: todo.abrir("bluetooth")
                }
                Llave { icono: "notifications-disabled-symbolic"; titulo: "No molestar"; detalle: Motor.juego ? "Automático: estás jugando" : prendido ? "Se guardan sin avisar" : ""; prendido: Avisos.noMolestar || Motor.juego; onTocado: Avisos.noMolestar = !Avisos.noMolestar }
                Llave { icono: "night-light-symbolic"; titulo: "Luz nocturna"; detalle: !Noche.sirve ? "Esta pantalla no deja" : Noche.modo === "horario" ? "De " + Noche.desde + " a " + Noche.hasta + " h" : ""; prendido: Noche.activa; puede: Noche.sirve; onTocado: Noche.alternar() }
                Llave { icono: "preferences-desktop-screensaver-symbolic"; titulo: "No apagar"; detalle: prendido ? "La pantalla queda prendida" : ""; prendido: Motor.cafe || Motor.juego; onTocado: Motor.cafe = !Motor.cafe }
                Llave {
                    readonly property int p: PowerProfiles.profile
                    icono: p === PowerProfile.Performance ? "power-profile-performance-symbolic" : p === PowerProfile.PowerSaver ? "power-profile-power-saver-symbolic" : "power-profile-balanced-symbolic"
                    titulo: p === PowerProfile.Performance ? "Rendimiento" : p === PowerProfile.PowerSaver ? "Ahorro" : "Equilibrado"
                    detalle: "Tocá para cambiar"
                    prendido: p !== PowerProfile.Balanced
                    onTocado: PowerProfiles.profile = p === PowerProfile.PowerSaver ? PowerProfile.Balanced : p === PowerProfile.Balanced && PowerProfiles.hasPerformanceProfile ? PowerProfile.Performance : PowerProfile.PowerSaver
                }
            }

            Column {
                visible: todo.abierto === "red"
                spacing: 2
                Letra { visible: todo.wifi === null; text: "Esta PC no tiene wifi"; color: Tema.tenue; leftPadding: 10 }
                Fila { visible: todo.wifi !== null; icono: "network-wireless-symbolic"; texto: "Wifi"; detalle: Networking.wifiEnabled ? "Apagar" : "Prender"; onTocado: Networking.wifiEnabled = !Networking.wifiEnabled }
                Repeater {
                    model: (todo.wifi?.networks.values ?? []).filter(r => r.name).sort((x, y) => y.connected - x.connected || y.signalStrength - x.signalStrength).slice(0, 8)
                    Column {
                        id: red
                        required property var modelData
                        property bool pide: false
                        Fila {
                            icono: "network-wireless-symbolic"
                            texto: red.modelData.name
                            detalle: red.modelData.connected ? "Conectado" : red.modelData.stateChanging ? "Conectando…" : Math.round(red.modelData.signalStrength * 100) + "%"
                            activo: red.modelData.connected
                            onTocado: {
                                if (red.modelData.connected) red.modelData.disconnect();
                                else if (red.modelData.known || red.modelData.security === WifiSecurityType.Open) red.modelData.connect();
                                else red.pide = !red.pide;
                            }
                        }
                        Campo { visible: red.pide; width: todo.util; vacio: "Contraseña de la red"; modo: TextInput.Password; onVisibleChanged: if (visible) entrada.forceActiveFocus(); onAceptado: { red.modelData.connectWithPsk(texto); texto = ""; red.pide = false; } }
                    }
                }
            }
            Column {
                visible: todo.abierto === "bluetooth"
                spacing: 2
                Fila { icono: "bluetooth-active-symbolic"; texto: "Bluetooth"; detalle: todo.azul?.enabled ? "Apagar" : "Prender"; onTocado: todo.azul.enabled = !todo.azul.enabled }
                Fila { visible: todo.azul?.enabled ?? false; icono: "list-add-symbolic"; texto: todo.azul?.discovering ? "Buscando…" : "Buscar aparatos"; onTocado: todo.azul.discovering = !todo.azul.discovering }
                Repeater {
                    model: (todo.azul?.devices.values ?? []).filter(d => d.deviceName).sort((x, y) => y.connected - x.connected || y.paired - x.paired).slice(0, 8)
                    Fila {
                        required property var modelData
                        icono: "bluetooth-active-symbolic"
                        texto: modelData.name
                        activo: modelData.connected
                        detalle: modelData.pairing ? "Vinculando…" : modelData.connected ? (modelData.batteryAvailable ? Math.round(modelData.battery * 100) + "%" : "Conectado") : modelData.paired ? "" : "Nuevo"
                        onTocado: modelData.connected ? modelData.disconnect() : modelData.paired ? modelData.connect() : modelData.pair()
                    }
                }
            }

            Column {
                spacing: 6
                Volumen { nodo: todo.parlante; icono: "audio-volume-high-symbolic"; flecha: true }
                Volumen { visible: todo.micro !== null; nodo: todo.micro; icono: "audio-input-microphone-symbolic" }
                Column {
                    visible: todo.abierto === "salida"
                    spacing: 2
                    Letra { text: "Dónde se escucha"; color: Tema.tenue; tamano: 12; leftPadding: 10 }
                    Repeater {
                        model: todo.nodos.filter(n => !n.isStream && n.isSink)
                        Fila { required property var modelData; icono: "audio-speakers-symbolic"; texto: todo.nombreDe(modelData); activo: modelData === todo.parlante; onTocado: Pipewire.preferredDefaultAudioSink = modelData }
                    }
                    Letra { visible: micros.count > 1; text: "Micrófono"; color: Tema.tenue; tamano: 12; leftPadding: 10; topPadding: 6 }
                    Repeater {
                        id: micros
                        model: todo.nodos.filter(n => !n.isStream && !n.isSink)
                        Fila { required property var modelData; visible: micros.count > 1; icono: "audio-input-microphone-symbolic"; texto: todo.nombreDe(modelData); activo: modelData === todo.micro; onTocado: Pipewire.preferredDefaultAudioSource = modelData }
                    }
                    Letra { visible: todo.programas.length > 0; text: "Cada programa"; color: Tema.tenue; tamano: 12; leftPadding: 10; topPadding: 6 }
                    Repeater {
                        model: todo.programas
                        Column {
                            required property var modelData
                            Letra { leftPadding: 42; width: todo.util; text: modelData.properties["application.name"] || todo.nombreDe(modelData); tamano: 12 }
                            Volumen { nodo: parent.modelData; icono: "audio-volume-high-symbolic" }
                        }
                    }
                }
            }

            Rectangle {
                visible: todo.musica !== null
                width: todo.util
                height: 72
                radius: 14
                color: Qt.alpha(Tema.superficie, 0.7)
                Image { id: tapa; x: 10; y: 10; width: 52; height: 52; source: todo.musica?.trackArtUrl ?? ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize { width: 104; height: 104 } }
                Icono { visible: tapa.status !== Image.Ready; anchors.fill: tapa; nombre: todo.musica?.desktopEntry || "audio-x-generic" }
                Column {
                    anchors { left: tapa.right; leftMargin: 12; right: controles.left; verticalCenter: parent.verticalCenter }
                    Letra { width: parent.width; text: todo.musica?.trackTitle || todo.musica?.identity || ""; fuerte: true }
                    Letra { width: parent.width; text: todo.musica?.trackArtist ?? ""; color: Tema.tenue; tamano: 12 }
                }
                Row {
                    id: controles
                    anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
                    Boton { visible: todo.musica?.canGoPrevious ?? false; onTocado: todo.musica.previous(); Simbolo { nombre: "media-skip-backward-symbolic" } }
                    Boton { onTocado: todo.musica.togglePlaying(); Simbolo { nombre: todo.musica?.isPlaying ? "media-playback-pause-symbolic" : "media-playback-start-symbolic" } }
                    Boton { visible: todo.musica?.canGoNext ?? false; onTocado: todo.musica.next(); Simbolo { nombre: "media-skip-forward-symbolic" } }
                }
            }

            Column {
                id: discos
                property var lista: []
                visible: lista.length > 0
                spacing: 2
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
                Repeater {
                    model: discos.lista
                    Row {
                        id: disco
                        required property var modelData
                        Fila {
                            width: todo.util - 40
                            icono: "drive-removable-media-symbolic"
                            texto: (disco.modelData.label || "Memoria USB") + "  " + disco.modelData.size
                            detalle: ""
                            onTocado: Motor.correr(["sh", "-c", 'm=$2; [ -n "$m" ] || { udisksctl mount --no-user-interaction -b "$1"; m=$(lsblk -no MOUNTPOINT "$1"); }; xdg-open "$m"', "tero", disco.modelData.path, disco.modelData.mountpoint ?? ""])
                        }
                        Boton { width: 40; height: 34; onTocado: { sacar.command = ["sh", "-c", 'udisksctl unmount --no-user-interaction -b "$1" && udisksctl power-off --no-user-interaction -b "$1"', "tero", disco.modelData.path]; sacar.running = true; } Simbolo { nombre: "media-eject-symbolic" } }
                    }
                }
                Process { id: sacar; onExited: c => { Avisos.nota(c === 0 ? "Ya la podés sacar" : "No se pudo expulsar", c === 0 ? "" : "Algún programa la está usando", "drive-removable-media", false); mirar.running = true; } }
            }

            Rectangle { width: todo.util; height: 1; color: Tema.borde }
            Grid {
                columns: 4
                spacing: 8
                Repeater {
                    model: [
                        { t: "Captura", i: "camera-photo-symbolic", f: () => { Motor.panel = ""; Motor.pedir("captura"); } },
                        { t: "Copiar texto", i: "scanner-symbolic", f: () => Motor.correr(["tero", "texto"]) },
                        { t: "Copiar color", i: "color-select-symbolic", f: () => Motor.correr(["tero", "color"]) },
                        { t: Grabadora.grabando ? "Parar" : "Grabar", i: "media-record-symbolic", f: () => { Motor.panel = ""; Grabadora.alternar(); } },
                        { t: "Notas", i: "accessories-text-editor-symbolic", f: () => { Motor.panel = "notas"; } },
                        { t: "Atajos", i: "input-keyboard-symbolic", f: () => { Motor.panel = ""; Motor.pedir("atajos"); } },
                        { t: "Ajustes", i: "emblem-system-symbolic", f: () => { Motor.panel = "ajustes"; } },
                        { t: "Bloquear", i: "system-lock-screen-symbolic", f: () => { Motor.bloqueado = true; } }
                    ]
                    Rectangle {
                        id: cosa
                        required property var modelData
                        width: 89; height: 62; radius: 12
                        color: Qt.alpha(Tema.superficie, toque.containsMouse ? 1 : 0.6)
                        Column {
                            anchors.centerIn: parent
                            spacing: 6
                            Simbolo { anchors.horizontalCenter: parent.horizontalCenter; nombre: cosa.modelData.i; implicitSize: 19 }
                            Letra { anchors.horizontalCenter: parent.horizontalCenter; text: cosa.modelData.t; tamano: 11 }
                        }
                        MouseArea { id: toque; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: cosa.modelData.f() }
                    }
                }
            }
            Letra {
                id: prendida
                color: Tema.tenue
                tamano: 12
                FileView { path: "/proc/uptime"; blockLoading: true; Component.onCompleted: { const m = Math.floor(parseFloat(text()) / 60), h = Math.floor(m / 60), d = Math.floor(h / 24); prendida.text = "Prendida hace " + (d ? d + " d " + h % 24 + " h" : h ? h + " h " + m % 60 + " min" : m + " min"); } }
            }
        }
    }
}
