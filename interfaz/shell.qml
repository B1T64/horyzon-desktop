// SPDX-License-Identifier: GPL-3.0-only
//@ pragma UseQApplication
//@ pragma IconTheme Yaru-purple-dark
import Quickshell

ShellRoot {
    Variants { model: Quickshell.screens; Fondo {} }
    Variants { model: [...Quickshell.screens].reduce((l, p) => [...l, ...Diseno.sueltas.map(s => p.name + "|" + s.id)], []); Suelta {} }
    Variants { model: Quickshell.screens; Barra {} }
    Variants { model: Quickshell.screens; Dock {} }
    Variants { model: Motor.imagenes; Fijada {} }
    VistaBusca {}
    Buscador {}
    Copiado {}
    PanelAvisos {}
    Emergentes {}
    Control {}
    PanelSonido {}
    PanelPieza {}
    Edicion {}
    Captura {}
    Atajos {}
    PanelTiempo {}
    Notas {}
    Ajustes {}
    Musica {}
    Monitor {}
    Marcar {}
    Acomodar {}
    Menu {}
    Sesion {}
    Indicador {}
    Permiso {}
    Bloqueo {}
}
