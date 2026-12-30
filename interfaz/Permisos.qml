// SPDX-License-Identifier: GPL-3.0-only
// Registra al escritorio como el que pide la contraseña de administrador (polkit).
pragma Singleton
import Quickshell
import Quickshell.Services.Polkit

Singleton {
    readonly property alias pedido: agente.flow
    readonly property bool activo: agente.isActive
    PolkitAgent { id: agente }
}
