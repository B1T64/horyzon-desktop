// SPDX-License-Identifier: GPL-3.0-only
//@ pragma UseQApplication
//@ pragma IconTheme Yaru-purple-dark
// Cada parte se carga por separado: si una no abre, falta esa y las demás siguen.
import QtQuick
import Quickshell

ShellRoot {
    id: raiz
    // En modo seguro ("iniciar" lo prende si la interfaz se cae varias veces seguidas) queda solo lo indispensable.
    readonly property var partes: ["Buscador", "Emergentes", "Menu", "Sesion", "Permiso", "Bloqueo"].concat(Motor.seguro ? [] : [
        "VistaBusca", "Copiado", "PanelAvisos", "Control", "PanelSonido", "PanelPieza", "Edicion", "Captura", "Atajos", "PanelTiempo",
        "Notas", "Ajustes", "Musica", "Monitor", "Marcar", "Acomodar", "Indicador"])

    function parte(nombre: string): Component {
        const c = Qt.createComponent(nombre + ".qml", Component.PreferSynchronous, raiz);
        if (c.status !== Component.Error) return c;
        console.warn("no pude cargar " + nombre + ": " + c.errorString());
        Motor.rota(nombre);
        return null;
    }

    Variants { model: Quickshell.screens; delegate: raiz.parte("Fondo") }
    Variants { model: [...Quickshell.screens].reduce((l, p) => [...l, ...Diseno.sueltas.map(s => p.name + "|" + s.id)], []); delegate: raiz.parte("Suelta") }
    Variants { model: Quickshell.screens; delegate: raiz.parte("Barra") }
    Variants { model: Quickshell.screens; delegate: raiz.parte("Dock") }
    Variants { model: Motor.imagenes; delegate: raiz.parte("Fijada") }
    Variants {
        model: raiz.partes
        LazyLoader { required property string modelData; component: raiz.parte(modelData); active: true }
    }
}
