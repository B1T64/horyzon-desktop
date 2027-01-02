// SPDX-License-Identifier: GPL-3.0-only
// Panel de control. IDEA de los ajustes rápidos de GNOME y de las extensiones Removable Drive Menu, Caffeine y Clean Uptime.
import QtQuick
import Quickshell
import Quickshell.Networking
import qs.componentes
import qs.piezas.tarjetas
import qs.servicios
import qs.servicios.equipo

Panel {
    nombre: "control"
    ancho: Tema.anchoUtil + 2 * 16
    lado: Qt.AlignRight
    Flickable {
        id: rollo
        implicitHeight: todo.implicitHeight
        contentHeight: todo.implicitHeight
        clip: true
        Column {
            id: todo
            property string abierto: "" // red, bluetooth
            readonly property real util: Tema.anchoUtil
            readonly property int masCercanas: 8 // redes o aparatos que se muestran
            readonly property var wifi: Catalogo.wifi
            readonly property var azul: Catalogo.azul
            padding: 16
            spacing: Tema.entrePartes
            function abrir(que: string): void { abierto = abierto === que ? "" : que; }

            Grid {
                columns: 2
                spacing: 12
                Interruptor { pid: "red"; c: Catalogo.cosas.red; alTocar: () => { todo.abrir("red"); if (todo.wifi) todo.wifi.scannerEnabled = todo.abierto === "red"; } }
                Interruptor { visible: todo.azul !== null; pid: "bluetooth"; c: Catalogo.cosas.bluetooth; alTocar: () => todo.abrir("bluetooth") }
                Repeater { model: ["nomolestar", "luz", "cafe", "energia"]; Pieza { required property string modelData; pid: modelData; donde: "menu" } }
            }

            Column {
                visible: todo.abierto === "red"
                spacing: 2
                Letra { visible: todo.wifi === null; text: "Esta PC no tiene wifi"; color: Tema.tenue; leftPadding: 10 }
                Fila { visible: todo.wifi !== null; icono: "network-wireless-symbolic"; texto: "Wifi"; detalle: Networking.wifiEnabled ? "Apagar" : "Prender"; onTocado: Networking.wifiEnabled = !Networking.wifiEnabled }
                Repeater {
                    // Con ScriptModel cada fila queda como está al cambiar la señal de otra: si no, se borraba la clave a medio escribir.
                    model: ScriptModel { values: (todo.wifi?.networks.values ?? []).filter(r => r.name && Networking.wifiEnabled).sort((x, y) => y.connected - x.connected || y.signalStrength - x.signalStrength).slice(0, todo.masCercanas) }
                    Column {
                        id: red
                        required property var modelData
                        property bool pide: false
                        property bool mala: false // la clave que se puso no era
                        // La red queda guardada aunque la clave esté mal: sin esto, otro clic insistiría siempre con la misma.
                        Connections { target: red.modelData; function onConnectionFailed(por: int): void { if (por === ConnectionFailReason.NoSecrets || por === ConnectionFailReason.WifiAuthTimeout) red.mala = red.pide = true; } }
                        Fila {
                            icono: "network-wireless-symbolic"
                            texto: red.modelData.name
                            detalle: red.modelData.connected ? "Conectado" : red.modelData.stateChanging ? "Conectando…" : red.mala ? "Clave equivocada" : Math.round(red.modelData.signalStrength * 100) + "%"
                            activo: red.modelData.connected
                            onTocado: {
                                if (red.modelData.connected) red.modelData.disconnect();
                                else if (!red.mala && red.modelData.known || red.modelData.security === WifiSecurityType.Open) red.modelData.connect();
                                else red.pide = red.mala || !red.pide;
                            }
                        }
                        Campo { visible: red.pide; width: todo.util; vacio: "Contraseña de la red"; modo: TextInput.Password; onVisibleChanged: if (visible) entrada.forceActiveFocus(); onAceptado: { red.mala = false; red.modelData.connectWithPsk(texto); texto = ""; red.pide = false; } }
                    }
                }
            }
            Column {
                visible: todo.abierto === "bluetooth"
                spacing: 2
                Fila { icono: "bluetooth-active-symbolic"; texto: "Bluetooth"; detalle: todo.azul?.enabled ? "Apagar" : "Prender"; onTocado: todo.azul.enabled = !todo.azul.enabled }
                Fila { visible: todo.azul?.enabled ?? false; icono: "list-add-symbolic"; texto: todo.azul?.discovering ? "Buscando…" : "Buscar aparatos"; onTocado: todo.azul.discovering = !todo.azul.discovering }
                Repeater {
                    model: (todo.azul?.devices.values ?? []).filter(d => d.deviceName).sort((x, y) => y.connected - x.connected || y.paired - x.paired).slice(0, todo.masCercanas)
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

            Volumen { nodo: Sonido.parlante; largo: todo.util; masDe: "sonido" }

            Pieza { pid: "reproductor"; donde: "menu" }
            Pieza { pid: "usb"; donde: "menu" }

            Rectangle { width: todo.util; height: 1; color: Tema.borde }
            Grid {
                columns: 4
                spacing: 8
                Repeater { model: ["captura", "copiartexto", "copiarcolor", "grabar", "notas", "atajos", "ajustes", "bloquear"]; Pieza { required property string modelData; pid: modelData; donde: "menu" } }
            }
            Pieza { pid: "prendida"; donde: "menu" }
        }
    }
}
