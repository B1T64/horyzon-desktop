// SPDX-License-Identifier: GPL-3.0-only
// La hora, al minuto. El de Quickshell 0.3.2 no se entera de que la PC durmió: al despertar seguía hasta un minuto con la de antes.
import QtQuick
import Quickshell
import qs.servicios

SystemClock {
    id: raiz
    precision: SystemClock.Minutes
    readonly property Connections salto: Connections { target: Motor; function onSaltoHora(): void { raiz.enabled = false; raiz.enabled = true; } }
}
