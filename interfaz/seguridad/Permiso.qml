// SPDX-License-Identifier: GPL-3.0-only
// IDEA de la ventana de permisos de GNOME, Dux y end-4. La contraseña va directo a polkit y se borra; no se guarda ni se anota.
import QtQuick
import Quickshell
import qs.componentes
import qs.servicios

Panel {
    id: panel
    nombre: "permiso"
    ancho: 440
    arriba: 300
    readonly property var pedido: Permisos.pedido
    abierto: Permisos.activo && pedido !== null
    alCerrar: () => pedido?.cancelAuthenticationRequest()
    Column {
        id: raiz
        padding: 22
        spacing: 12
        focus: true
        property bool esperando: false
        readonly property real util: panel.ancho - 44
        function mandar(): void {
            if (esperando || !panel.pedido?.isResponseRequired) return;
            esperando = true;
            panel.pedido.submit(clave.texto);
            clave.texto = "";
        }
        Component.onCompleted: clave.entrada.forceActiveFocus()
        Connections {
            target: panel.pedido
            function onAuthenticationFailed(): void { raiz.esperando = false; mal.visible = true; clave.entrada.forceActiveFocus(); }
            function onIsResponseRequiredChanged(): void { if (panel.pedido?.isResponseRequired) raiz.esperando = false; }
        }
        Row {
            spacing: 14
            Icono { nombre: panel.pedido?.iconName || "dialog-password"; implicitSize: 44 }
            Column {
                spacing: 3
                width: raiz.util - 58
                Letra { text: "Hace falta tu permiso"; tamano: 17; fuerte: true }
                Letra { width: parent.width; text: panel.pedido?.message ?? ""; wrapMode: Text.Wrap; color: Tema.tenue }
            }
        }
        Campo { id: clave; width: raiz.util; modo: panel.pedido?.responseVisible ? TextInput.Normal : TextInput.Password; vacio: "Contraseña de " + (panel.pedido?.selectedIdentity?.displayName || panel.pedido?.selectedIdentity?.string || "administrador"); onAceptado: raiz.mandar() }
        Letra { id: mal; visible: false; text: "No es esa. Probá de nuevo."; color: Tema.alerta }
        Letra { visible: text; width: raiz.util; wrapMode: Text.Wrap; text: panel.pedido?.supplementaryMessage ?? ""; color: panel.pedido?.supplementaryIsError ? Tema.alerta : Tema.tenue }
        Letra { width: raiz.util; text: panel.pedido?.actionId ?? ""; tamano: 11; color: Qt.alpha(Tema.tenue, 0.7) }
        Row {
            spacing: 8
            anchors.right: parent.right
            anchors.rightMargin: 22
            Boton { implicitHeight: 34; onTocado: panel.alCerrar(); Letra { text: "Cancelar"; color: Tema.tenue } }
            Boton { implicitHeight: 34; activo: true; onTocado: raiz.mandar(); Letra { text: raiz.esperando ? "Comprobando…" : "Permitir" } }
        }
    }
}
