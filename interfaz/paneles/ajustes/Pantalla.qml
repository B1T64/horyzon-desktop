// SPDX-License-Identifier: GPL-3.0-only
// Tamaño de las cosas, resolución y frecuencia de cada monitor. Tocar una la prueba; se guarda recién al decir que se ve bien.
import QtQuick
import qs.componentes
import qs.servicios
import qs.servicios.equipo

Column {
    id: raiz
    readonly property real parecidas: 0.01 // niri redondea la escala a 120 partes
    visible: Pantallas.lista.length > 0
    Component.onCompleted: Pantallas.mirar()
    Repeater {
        model: Pantallas.lista
        Column {
            id: una
            required property var modelData
            readonly property var tamano: modelData.tamanos.find(t => t.ancho === modelData.ancho && t.alto === modelData.alto)
            width: raiz.width
            spacing: raiz.spacing
            Letra { visible: Pantallas.lista.length > 1; text: una.modelData.titulo; tamano: Tema.letraMedia; fuerte: true }
            Renglon {
                width: una.width
                texto: "Tamaño de las cosas"
                detalle: "Letras, ventanas y botones"
                Opciones {
                    lista: una.tamano.escalas.map(v => ({ t: Math.round(v * 100) + "%", v }))
                    valor: una.tamano.escalas.find(v => Math.abs(v - una.modelData.escala) < raiz.parecidas)
                    onElegido: v => { if (v !== valor) Pantallas.probar(una.modelData, { escala: v }); }
                }
            }
            Renglon {
                visible: una.tamano.veces.length > 1
                width: una.width
                texto: "Veces por segundo"
                detalle: "Más es más suave"
                Opciones {
                    lista: una.tamano.veces.map(x => ({ t: x.hz + " Hz", v: x.mhz }))
                    valor: una.modelData.mhz
                    onElegido: v => { if (v !== valor) Pantallas.probar(una.modelData, { mhz: v }); }
                }
            }
            Column {
                visible: una.modelData.tamanos.length > 1
                width: una.width
                spacing: Tema.juntas
                Renglon { width: una.width; texto: "Resolución"; detalle: "La más grande es la más nítida" }
                Flow {
                    width: una.width
                    spacing: 4
                    Repeater {
                        model: una.modelData.tamanos
                        Boton {
                            required property var modelData
                            activo: modelData.ancho === una.modelData.ancho && modelData.alto === una.modelData.alto
                            relleno: true
                            onTocado: if (!activo) Pantallas.tamano(una.modelData, modelData)
                            Letra { text: parent.parent.modelData.ancho + " × " + parent.parent.modelData.alto }
                        }
                    }
                }
            }
            Renglon {
                visible: Pantallas.guardada(una.modelData)
                width: una.width
                texto: "Volver a como venía"
                detalle: "Olvida lo que elegiste acá para este monitor"
                Boton { implicitHeight: Tema.altoBoton; relleno: true; onTocado: Pantallas.olvidar(una.modelData); Letra { text: "Olvidar" } }
            }
        }
    }
}
