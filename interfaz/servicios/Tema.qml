// SPDX-License-Identifier: GPL-3.0-only
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    readonly property var _t: Motor.ajustes.tema ?? ({})
    readonly property color fondo: _t.fondo ?? "#1b1830"
    readonly property color superficie: _t.superficie ?? "#2a2545"
    readonly property color texto: _t.texto ?? "#eeeaff"
    readonly property color tenue: _t.tenue ?? "#a49dc4"
    readonly property color acento: _t.acento ?? "#b48cff"
    readonly property color segundo: _t.segundo ?? "#5fd7c4"
    readonly property color alerta: _t.alerta ?? "#ff7b9c"
    readonly property string pedida: _t.letra ?? "Ubuntu Sans"
    // Es la misma letra con su nombre anterior, que es el que tiene en Arch.
    readonly property string letra: pedida === "Ubuntu Sans" && !Qt.fontFamilies().includes(pedida) ? "Ubuntu" : pedida
    readonly property int radio: _t.radio ?? 16
    readonly property string fondoPantalla: Fondos.imagen(Motor.ajustes.fondo ?? "")
    readonly property color vidrio: Qt.alpha(fondo, 0.78)
    readonly property color borde: Qt.alpha(texto, 0.09)

    // Los colores de siempre, más o menos transparentes: 0 no se ve, 1 tapa todo.
    readonly property color tarjeta: Qt.alpha(superficie, 0.7) // un recuadro o un botón con relleno; con el mouse encima, superficie entera
    readonly property color campo: Qt.alpha(superficie, 0.8) // donde se escribe
    readonly property color sobre: Qt.alpha(texto, 0.1) // el mouse encima de algo sin relleno
    readonly property color elegido: Qt.alpha(acento, 0.28) // prendido, o el que está puesto
    readonly property real apagado: 0.35 // cuánto se ve un botón que ahora no se puede usar

    // Tamaños de letra, en píxeles.
    readonly property int letraMini: 11 // números y detalles al pie de otra cosa
    readonly property int letraChica: 12 // explicaciones y títulos de una parte
    readonly property int letraNormal: 13
    readonly property int letraMedia: 14 // el nombre de un renglón que lleva su explicación abajo
    readonly property int letraGrande: 15 // el título de una pieza, y lo que se escribe
    readonly property int letraTitulo: 17
    readonly property int letraPanel: 20 // el título de un panel grande

    // Cuánto se redondea cada cosa, de más grande a más chica. "radio" es la de los paneles.
    readonly property int radioTarjeta: 14 // un recuadro adentro de un panel
    readonly property int radioCuadro: 12 // un botón cuadrado, con dibujo y nombre
    readonly property int radioCampo: 11 // donde se escribe, y los renglones grandes de una lista
    readonly property int radioFila: 10 // un renglón de una lista o de un menú

    // Altos de lo que se toca.
    readonly property int altoPieza: 28 // en la barra; es el de un botón común
    readonly property int altoBoton: 32 // un botón con relleno
    readonly property int altoFila: 34 // un renglón de una lista, y el campo o el botón que va a su lado
    readonly property int altoGrande: 40 // el botón principal, y donde se escribe una contraseña

    readonly property int anchoUtil: 380 // lo de adentro de los paneles del costado: renglones, volumen, reproductor
    readonly property int juntas: 6 // entre cosas del mismo grupo: un ícono y su texto, los botones de una fila
    readonly property int entrePartes: 14 // entre una parte y otra de un panel

    // Animaciones, en milisegundos. Las que se mueven usan el resorte de Mover.qml.
    readonly property int msRapido: 90 // aparecer un panel, o una punta que se agranda al tocarla: se tiene que sentir al instante
    readonly property int msSuave: 120 // el color al pasar el mouse
}
