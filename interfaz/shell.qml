// SPDX-License-Identifier: GPL-3.0-only
//@ pragma UseQApplication
// Cada parte se carga por separado: si una no abre, falta esa y las demás siguen.
import QtQuick
import Quickshell
import qs.captura
import qs.paneles
import qs.pantalla
import qs.seguridad
import qs.servicios
import qs.servicios.equipo

ShellRoot {
    id: raiz
    Component.onCompleted: Quickshell.watchFiles = false // los cambios entran cuando "iniciar" la lanza de nuevo
    readonly property bool bateria: Bateria.hay // para que avise aunque su pieza no esté en la barra
    // Lo básico, y lo que se deja afuera un rato si la interfaz se cae varias veces seguidas (ver "iniciar").
    readonly property var partes: ["paneles/Buscador", "paneles/Emergentes", "paneles/Menu", "seguridad/Sesion", "seguridad/Permiso", "seguridad/Bloqueo"].concat(Motor.basico ? [] : [
        "paneles/VistaBusca", "paneles/Copiado", "paneles/PanelAvisos", "paneles/Control", "paneles/PanelSonido", "paneles/PanelPieza", "pantalla/Edicion",
        "captura/Captura", "paneles/Atajos", "paneles/PanelTiempo", "paneles/Notas", "paneles/Ajustes", "paneles/Musica", "paneles/Monitor",
        "captura/Marcar", "paneles/Acomodar", "pantalla/Indicador", "pantalla/Salida", "pantalla/Mapa", "paneles/Isla", "paneles/Bienvenida", "paneles/PanelComplemento"])

    function parte(archivo: string): Component {
        const nombre = archivo.split("/").pop();
        const c = Qt.createComponent(archivo + ".qml", Component.PreferSynchronous, raiz);
        if (c.status !== Component.Error) return c;
        console.warn("no pude cargar " + nombre + ": " + c.errorString());
        Motor.rota(nombre);
        return null;
    }

    Variants { model: Quickshell.screens; delegate: raiz.parte("pantalla/Fondo") }
    Variants { model: [...Quickshell.screens].reduce((l, p) => [...l, ...Diseno.sueltas.map(s => p.name + "|" + s.id)], []); delegate: raiz.parte("pantalla/Suelta") }
    Variants { model: Quickshell.screens; delegate: raiz.parte("pantalla/Barra") }
    Variants { model: Quickshell.screens; delegate: raiz.parte("pantalla/Dock") }
    Variants { model: Motor.imagenes; delegate: raiz.parte("pantalla/Fijada") }
    Variants {
        model: raiz.partes
        LazyLoader { required property string modelData; component: raiz.parte(modelData); active: true }
    }
}
