// SPDX-License-Identifier: GPL-3.0-only
// Cuenta regresiva (pomodoro y recordatorios de Dux, end-4 y Noctalia, reducidos a lo que se usa).
pragma Singleton
import QtQuick
import Quickshell
import qs.servicios

Singleton {
    id: raiz
    property int falta: 0 // segundos
    readonly property string texto: Math.floor(falta / 60) + ":" + String(falta % 60).padStart(2, "0")
    property int total: 0   // con cuánto empezó, para dibujar cuánto va
    property bool pausada: false
    property double _fin: 0
    function sumar(minutos: real): void { total = (falta > 0 ? total : 0) + minutos * 60; falta += minutos * 60; if (!pausada) seguir(); }
    function seguir(): void { _fin = Date.now() + falta * 1000; pausada = false; }
    function pausar(): void { if (pausada) seguir(); else pausada = true; }
    function parar(): void { falta = 0; pausada = false; }
    Timer {
        interval: 1000; repeat: true; running: raiz.falta > 0 && !raiz.pausada
        onTriggered: {
            raiz.falta = Math.max(0, Math.round((raiz._fin - Date.now()) / 1000)); // con la hora real: sirve aunque se haya suspendido
            if (raiz.falta) return;
            Avisos.nota("Terminó el tiempo", "", "alarm-symbolic", true);
            Quickshell.execDetached(["pw-play", "/usr/share/sounds/freedesktop/stereo/complete.oga"]);
        }
    }
}
