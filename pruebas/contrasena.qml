// SPDX-License-Identifier: GPL-3.0-only
// ¿La contraseña de verdad del sistema desbloquea? Solo para el contenedor de la CI: las otras pruebas usan una regla de mentira y eso no se entera de cómo es cada sistema.
// Prueba en orden las de HORYZON_CLAVES y dice "entra" o "no entra" con lo que haya explicado el sistema. Las mismas opciones que interfaz/seguridad/Bloqueo.qml.
import QtQuick
import Quickshell
import Quickshell.Services.Pam

ShellRoot {
    id: raiz
    property var claves: Quickshell.env("HORYZON_CLAVES").split(" ")
    property string mensaje: ""
    PamContext {
        id: pam
        config: "login"
        configDirectory: "/etc/pam.d"
        onPamMessage: if (!responseRequired && message) raiz.mensaje = (raiz.mensaje + " " + message).trim() // puede llegar en varios renglones
        onResponseRequiredChanged: if (responseRequired) respond(raiz.claves[0])
        onCompleted: r => {
            console.log(raiz.claves.shift() + ": " + (r === PamResult.Success ? "entra" : "no entra") + " " + raiz.mensaje);
            raiz.mensaje = "";
            if (raiz.claves.length) siguiente.start(); else Qt.quit();
        }
        onError: e => { console.log("no se pudo comprobar: " + PamError.toString(e)); Qt.quit(); }
    }
    Timer { id: siguiente; interval: 100; onTriggered: pam.start() }
    Component.onCompleted: siguiente.start()
}
