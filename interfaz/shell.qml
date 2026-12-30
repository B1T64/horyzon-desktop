// SPDX-License-Identifier: GPL-3.0-only
//@ pragma UseQApplication
//@ pragma IconTheme Yaru-purple-dark
import Quickshell

ShellRoot {
    Variants { model: Quickshell.screens; Barra {} }
    Variants { model: Quickshell.screens; Dock {} }
    Buscador {}
    Copiado {}
    PanelAvisos {}
    Emergentes {}
    Sesion {}
}
