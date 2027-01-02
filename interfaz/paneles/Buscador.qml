// SPDX-License-Identifier: GPL-3.0-only
// IDEA de KRunner: un solo lugar para abrir, calcular y convertir. Sin texto muestra lo que más se usa, o todos los programas.
import QtQuick
import Quickshell
import qs.componentes
import qs.servicios
import qs.servicios.equipo

Panel {
    id: panel
    nombre: "buscador"
    ancho: 620
    arriba: 220
    Column {
        id: raiz
        property int elegido: 0
        property bool todos // de la A a la Z, mientras no haya nada escrito
        readonly property var resultados: Moneda.sumar(entrada.text, Motor.resultados)
        padding: 10
        readonly property int renglon: 48
        readonly property int letra: 18 // lo que se escribe: es lo que hay que ver
        spacing: Tema.juntas
        readonly property int paso: renglon + spacing
        readonly property int entran: Math.max(2, Math.floor((Window.height - panel.arriba - panel.sobra - 2 * padding) / paso) - 1) // filas, sin contar donde se escribe
        focus: true
        function buscar(): void { elegido = 0; lista.positionViewAtBeginning(); Motor.pedir("buscar", { texto: entrada.text, todos }); }
        function verTodos(): void {
            todos = !!entrada.text || !todos;
            if (entrada.text) entrada.text = ""; else buscar();
        }
        function mover(n: int): void {
            elegido = Math.max(0, Math.min(elegido + n, resultados.length - 1));
            lista.positionViewAtIndex(elegido, ListView.Contain);
        }
        function usar(i: int): void {
            const r = resultados[i];
            if (!r) return;
            if (r.cuenta) Motor.pedir("copiar", { texto: r.cuenta.replace(/\u202F/g, "") });
            else if (r.comando) Motor.pedir("lanzar", { comando: r.comando });
            else Motor.pedir("abrir", { id: r.id });
            Motor.panel = "";
        }
        // Clic derecho: la carpeta de un archivo, o el menú de un programa: fijarlo en el dock, cerrarlo.
        function masCosas(r: var, donde: point, pantalla: var): bool {
            if (r.archivo) Motor.correr(["xdg-open", r.archivo.replace(/\/[^/]*$/, "")]);
            else if (!Ventanas.menu(r.id ?? "", donde, pantalla)) return false;
            Motor.panel = "";
            return true;
        }
        Component.onCompleted: { entrada.text = Motor.textoInicial; buscar(); entrada.forceActiveFocus(); }
        Connections { target: Motor; function onTextoInicialChanged(): void { if (Motor.textoInicial) entrada.text = Motor.textoInicial; } }
        readonly property bool conTeclado: Window.active
        onConTecladoChanged: if (conTeclado) Motor.esperando = false
        Component.onDestruction: Motor.esperando = false
        Rectangle {
            width: raiz.width - 2 * raiz.padding
            height: raiz.renglon
            radius: Tema.radioCampo
            color: Tema.campo
            Simbolo { id: lupa; nombre: "system-search-symbolic"; tinta: Tema.acento; x: 15; anchors.verticalCenter: parent.verticalCenter }
            TextInput {
                id: entrada
                anchors { left: lupa.right; right: boton.left; margins: 12; verticalCenter: parent.verticalCenter }
                color: Tema.texto
                selectionColor: Tema.acento
                clip: true
                font { family: Tema.letra; pixelSize: raiz.letra }
                onTextChanged: { raiz.buscar(); if (Moneda.entender(text)) Moneda.pedir(); }
                onAccepted: raiz.usar(raiz.elegido)
                Keys.onDownPressed: raiz.mover(1)
                Keys.onUpPressed: raiz.mover(-1)
                Keys.onTabPressed: raiz.verTodos()
                Keys.onPressed: e => { const n = { [Qt.Key_PageDown]: raiz.entran - 1, [Qt.Key_PageUp]: 1 - raiz.entran }[e.key]; if (n) { raiz.mover(n); e.accepted = true; } }
                Letra { visible: !entrada.text; text: "Programas, archivos, cuentas, dólares…"; color: Tema.tenue; tamano: raiz.letra }
            }
            Boton { id: boton; anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } activo: raiz.todos && !entrada.text; onTocado: raiz.verTodos(); Letra { text: "Todos"; color: boton.activo ? Tema.texto : Tema.tenue } }
        }
        ListView {
            id: lista
            visible: count
            width: raiz.width - 2 * raiz.padding
            height: (count > raiz.entran ? raiz.entran - 0.5 : count) * raiz.paso - spacing // media fila asomada: se ve que la lista sigue
            spacing: raiz.spacing
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            // Al correr la lista con la rueda, lo elegido queda siempre a la vista: Enter no abre algo que no se ve.
            onContentYChanged: raiz.elegido = Math.max(Math.ceil(contentY / raiz.paso), Math.min(raiz.elegido, Math.floor((contentY + height - raiz.renglon) / raiz.paso)))
            model: raiz.resultados.length // y no la lista: con cada letra se harían todas las filas de nuevo
            delegate: Rectangle {
                id: fila
                required property int index
                readonly property var modelData: raiz.resultados[index] ?? ({})
                width: lista.width
                height: raiz.renglon
                radius: Tema.radioCampo
                color: index === raiz.elegido ? Qt.alpha(Tema.acento, 0.24) : "transparent"
                Icono { id: dibujo; nombre: fila.modelData.icono; implicitSize: 34; x: 8; anchors.verticalCenter: parent.verticalCenter }
                Column {
                    anchors { left: dibujo.right; right: parent.right; margins: 12; verticalCenter: parent.verticalCenter }
                    Text { width: parent.width; elide: Text.ElideRight; text: fila.modelData.nombre; textFormat: Text.PlainText; color: fila.modelData.cuenta ? Tema.segundo : Tema.texto; font { family: Tema.letra; pixelSize: fila.modelData.cuenta ? 19 : 15; weight: Font.Medium } }
                    Text { width: parent.width; elide: Text.ElideRight; visible: text; text: fila.modelData.detalle; textFormat: Text.PlainText; color: Tema.tenue; font { family: Tema.letra; pixelSize: Tema.letraChica } }
                }
                MouseArea { anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; acceptedButtons: Qt.LeftButton | Qt.RightButton; onPositionChanged: raiz.elegido = fila.index; onClicked: e => { if (e.button === Qt.LeftButton || !raiz.masCosas(fila.modelData, mapToItem(null, e.x, e.y), fila.QsWindow.window.screen)) raiz.usar(fila.index); } }
            }
        }
    }
}
