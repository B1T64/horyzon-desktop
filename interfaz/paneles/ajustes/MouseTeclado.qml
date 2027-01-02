// SPDX-License-Identifier: GPL-3.0-only
// Se aplica al momento. Mientras no se elija nada manda pc.kdl, y "Olvidar" vuelve a eso.
import QtQuick
import qs.componentes
import qs.servicios
import qs.servicios.equipo

Column {
    id: raiz
    visible: Motor.niri
    Component.onCompleted: Entrada.buscar("")
    readonly property var siNo: [{ t: "Sí", v: true }, { t: "No", v: false }]
    component Uno: Renglon { width: raiz.width }

    Uno {
        texto: "Velocidad del mouse"
        detalle: "En el medio, la de fábrica"
        Deslizador {
            width: 260
            valor: ((Entrada.mouse?.velocidad ?? 0) + 1) / 2
            onCambiado: v => { pronto.v = Math.round((v * 2 - 1) * 20) / 20; pronto.restart(); valor = v; }
            Timer { id: pronto; property real v; interval: 120 /* ms: que no mande uno por cada píxel que se arrastra */; onTriggered: Entrada.ajustarMouse({ velocidad: v }) }
        }
    }
    Uno {
        texto: "Aceleración"
        detalle: "Más lejos si lo movés rápido. Para apuntar en juegos, muchos la sacan"
        Opciones { lista: raiz.siNo; valor: Entrada.mouse?.aceleracion ?? true; onElegido: v => Entrada.ajustarMouse({ aceleracion: v }) }
    }
    Uno {
        texto: "Rueda al revés"
        detalle: "Como en el celular: la página sigue al dedo"
        Opciones { lista: raiz.siNo; valor: Entrada.mouse?.ruedaAlReves ?? false; onElegido: v => Entrada.ajustarMouse({ ruedaAlReves: v }) }
    }
    Uno {
        texto: "Para zurdos"
        detalle: "Cambia el botón izquierdo por el derecho"
        Opciones { lista: raiz.siNo; valor: Entrada.mouse?.zurdo ?? false; onElegido: v => Entrada.ajustarMouse({ zurdo: v }) }
    }
    Uno {
        visible: Entrada.mouse !== null
        texto: "Volver el mouse a como venía"
        detalle: "Olvida lo que elegiste acá"
        Boton { implicitHeight: Tema.altoBoton; relleno: true; onTocado: Motor.ajustar({ mouse: null }); Letra { text: "Olvidar" } }
    }
    Uno {
        texto: "Idioma del teclado"
        detalle: Entrada.puesto
        Row {
            spacing: 8
            Campo { id: cual; width: 230; implicitHeight: Tema.altoFila; vacio: "Buscar otro"; onTextoChanged: Entrada.buscar(texto) }
            Boton { visible: Entrada.teclado !== null; implicitHeight: Tema.altoFila; onTocado: Entrada.elegir(null); Letra { text: "Olvidar"; color: Tema.tenue } }
        }
    }
    Column {
        visible: Entrada.encontrados.length > 0
        Repeater {
            model: Entrada.encontrados
            Boton { required property var modelData; implicitHeight: Tema.altoBoton; onTocado: { const t = modelData; cual.texto = ""; Entrada.elegir(t); } Letra { text: parent.parent.modelData.nombre } }
        }
    }
    Uno {
        texto: "Probar cómo escribe"
        Campo { width: 230; implicitHeight: Tema.altoFila; vacio: "ñ á @ ¿ …" }
    }
}
