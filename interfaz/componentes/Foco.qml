// SPDX-License-Identifier: GPL-3.0-only
// Para las ventanas que toman el teclado. Qt recién le da el foco al contenido una vuelta después de que llega la ventana:
// con la PC ocupada, el Escape o las primeras letras caían en el medio y se perdían. Con esto el contenido ya lo tiene.
import QtQuick

Item {
    readonly property Item raiz: Window.contentItem
    onRaizChanged: if (raiz) raiz.focus = true
}
