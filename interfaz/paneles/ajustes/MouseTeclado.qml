// SPDX-License-Identifier: GPL-3.0-only
// Se aplica al momento. Mientras no se elija nada manda pc.kdl, y "Olvidar" vuelve a eso. El panel táctil sale solo si la PC tiene uno.
import QtQuick
import qs.componentes
import qs.servicios
import qs.servicios.equipo

Column {
    id: raiz
    visible: Motor.niri
    Component.onCompleted: Entrada.buscar("")
    component Uno: Renglon { width: raiz.width }
    // "de" es la parte de los ajustes (mouse, tactil) y "que", lo que cambia de ella.
    component SiNo: Uno {
        id: fila
        property string de
        property string que
        property bool fabrica
        Opciones { lista: [{ t: "Sí", v: true }, { t: "No", v: false }]; valor: Entrada[fila.de]?.[fila.que] ?? fila.fabrica; onElegido: v => Motor.ajustar({ [fila.de]: { [fila.que]: v } }) }
    }
    component Velocidad: Uno {
        id: rapidez
        property string de
        detalle: "En el medio, la de fábrica"
        Deslizador {
            width: 260
            valor: ((Entrada[rapidez.de]?.velocidad ?? 0) + 1) / 2
            onCambiado: v => { pronto.v = Math.round((v * 2 - 1) * 20) / 20; pronto.restart(); valor = v; }
            Timer { id: pronto; property real v; interval: 120 /* ms: que no mande uno por cada píxel que se arrastra */; onTriggered: Motor.ajustar({ [rapidez.de]: { velocidad: v } }) }
        }
    }
    component Olvidar: Uno {
        id: olvido
        property string de
        visible: Entrada[de] !== null
        detalle: "Olvida lo que elegiste acá"
        Boton { implicitHeight: Tema.altoBoton; relleno: true; onTocado: Motor.ajustar({ [olvido.de]: null }); Letra { text: "Olvidar" } }
    }

    Velocidad { de: "mouse"; texto: "Velocidad del mouse" }
    SiNo { de: "mouse"; que: "aceleracion"; fabrica: true; texto: "Aceleración"; detalle: "Más lejos si lo movés rápido. Para apuntar en juegos, muchos la sacan" }
    SiNo { de: "mouse"; que: "ruedaAlReves"; texto: "Rueda al revés"; detalle: "Como en el celular: la página sigue al dedo" }
    SiNo { de: "mouse"; que: "zurdo"; texto: "Para zurdos"; detalle: "Cambia el botón izquierdo por el derecho" }
    Olvidar { de: "mouse"; texto: "Volver el mouse a como venía" }

    Column {
        visible: Entrada.hayTactil
        spacing: raiz.spacing
        Velocidad { de: "tactil"; texto: "Velocidad del panel táctil" }
        SiNo { de: "tactil"; que: "tocar"; fabrica: true; texto: "Tocar es hacer clic"; detalle: "Con dos dedos, el clic derecho" }
        SiNo { de: "tactil"; que: "ruedaAlReves"; fabrica: true; texto: "La página sigue a los dedos"; detalle: "Al subir dos dedos, baja" }
        SiNo { de: "tactil"; que: "quietoAlEscribir"; fabrica: true; texto: "Quieto mientras escribís"; detalle: "Que la palma no mueva el puntero" }
        Olvidar { de: "tactil"; texto: "Volver el panel táctil a como venía" }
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
