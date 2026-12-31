// SPDX-License-Identifier: GPL-3.0-only
// Cuenta regresiva (pomodoro y recordatorios de Dux, end-4 y Noctalia, reducidos a lo que se usa).
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: raiz
    property int falta: 0 // segundos
    readonly property string texto: Math.floor(falta / 60) + ":" + String(falta % 60).padStart(2, "0")
    property double _fin: 0
    function sumar(minutos: real): void { _fin = (falta > 0 ? _fin : Date.now()) + minutos * 60000; falta = Math.round((_fin - Date.now()) / 1000); }
    function parar(): void { falta = 0; }
    Timer {
        interval: 1000; repeat: true; running: raiz.falta > 0
        onTriggered: {
            raiz.falta = Math.max(0, Math.round((raiz._fin - Date.now()) / 1000)); // con la hora real: sirve aunque se haya suspendido
            if (raiz.falta) return;
            Avisos.nota("Terminó el tiempo", "", "alarm-symbolic", true);
            Quickshell.execDetached(["pw-play", "/usr/share/sounds/freedesktop/stereo/complete.oga"]);
        }
    }
}
