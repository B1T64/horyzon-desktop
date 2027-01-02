// SPDX-License-Identifier: GPL-3.0-only
import QtQuick
import QtQml.Models
import Quickshell
import qs.componentes
import qs.servicios
import qs.servicios.equipo

Panel {
    id: panel
    nombre: "ajustes"
    ancho: 720
    arriba: 70
    // Al cerrarse, Qt tira las muestras de los fondos, y achicar fotos 4K es casi todo lo que cuesta abrir esto: las que ya se vieron quedan acá, chiquitas (88 KB cada una).
    readonly property size muestra: Qt.size(200, 112)
    property var vistas: []
    property Instantiator guardadas: Instantiator { model: ScriptModel { values: panel.vistas } delegate: Muestra { required property string modelData; de: modelData } }
    component Muestra: Image { property string de; source: Fondos.imagen(de); asynchronous: true; fillMode: Image.PreserveAspectCrop; sourceSize: panel.muestra }
    Flickable {
        implicitHeight: todo.implicitHeight
        contentHeight: todo.implicitHeight
        clip: true
        // Las ciudades aparecen al final: que se vean sin tener que bajar.
        onContentHeightChanged: if (Clima.encontradas.length) contentY = Math.max(0, contentHeight - height)
        Column {
            id: todo
            readonly property var a: Motor.ajustes
            readonly property real util: panel.ancho - 2 * padding
            padding: 24
            spacing: 18

            function elegirCiudad(c: var): void { ciudad.texto = ""; Clima.encontradas = []; Motor.ajustar({ clima: { nombre: c.nombre, lat: c.lat, lon: c.lon } }); }

            component Renglon: Item {
                property string texto
                property string detalle
                default property alias contenido: derecha.data
                width: todo.util
                height: Math.max(derecha.childrenRect.height, rotulos.height)
                Column {
                    id: rotulos
                    anchors.verticalCenter: parent.verticalCenter
                    width: todo.util - derecha.width - 16
                    Letra { text: parent.parent.texto; tamano: Tema.letraMedia }
                    Letra { visible: text; width: parent.width; text: parent.parent.detalle; tamano: Tema.letraChica; color: Tema.tenue }
                }
                Item { id: derecha; anchors { right: parent.right; verticalCenter: parent.verticalCenter } width: childrenRect.width; height: childrenRect.height }
            }
            component Titulo: Seccion { topPadding: 4 }

            Letra { text: "Ajustes"; tamano: Tema.letraPanel; fuerte: true }

            Titulo { text: "FONDO" }
            ListView {
                id: fondos
                width: todo.util
                height: 104
                orientation: ListView.Horizontal
                spacing: 10
                clip: true
                model: Fondos.lista
                Component.onCompleted: Fondos.leer(() => Qt.callLater(() => { if (todo) fondos.positionViewAtIndex(Math.max(0, Fondos.lista.indexOf(todo.a.fondo)), ListView.Center); }))
                // Encima de todo: un WheelHandler acá no se entera, la rueda se la queda el panel.
                MouseArea { parent: fondos; z: 1; anchors.fill: parent; acceptedButtons: Qt.NoButton; onWheel: e => { fondos.contentX = Math.max(fondos.originX, Math.min(fondos.originX + fondos.contentWidth - fondos.width, fondos.contentX - e.angleDelta.y)); } }
                delegate: Rectangle {
                    id: muestra
                    required property string modelData
                    readonly property bool puesto: todo.a.fondo === modelData
                    width: 170; height: 100; radius: 10
                    color: Tema.superficie
                    border { width: puesto ? 3 : 0; color: Tema.acento }
                    Muestra { anchors { fill: parent; margins: 5 } de: muestra.modelData; onStatusChanged: if (status === Image.Ready && !panel.vistas.includes(de)) panel.vistas = [...panel.vistas, de] }
                    Rectangle { visible: muestra.modelData === "horizonte"; anchors { left: parent.left; bottom: parent.bottom; margins: 10 } width: sigue.width + 16; height: 22; radius: height / 2; color: Tema.vidrio; Letra { id: sigue; anchors.centerIn: parent; text: muestra.puesto ? "Tocá para otro lugar" : "Siempre nuevo"; tamano: Tema.letraChica } }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { if (muestra.puesto && Fondos.propio) Horizonte.nuevo(); else Motor.ajustar({ fondo: muestra.modelData, fondoUltimo: Date.now() }); } }
                }
            }
            Letra { text: "El primero lo dibuja la PC: un lugar que no existe, con el sol, la luna y las estrellas de ese momento. Los tuyos van en Imágenes/Fondos."; width: todo.util; wrapMode: Text.WordWrap; tamano: Tema.letraChica; color: Tema.tenue }

            Renglon {
                texto: "Cambiarlo solo"
                detalle: "Otro lugar, o rota entre tus fotos. Jugando no"
                Opciones { lista: [{ t: "No", v: 0 }, { t: "Cada hora", v: 60 }, { t: "Cada 3 horas", v: 180 }, { t: "Cada día", v: 1440 }]; valor: Fondos.cada; onElegido: v => Motor.ajustar({ fondoCada: v, fondoUltimo: Date.now() }) }
            }

            Titulo { text: "ESCRITORIO" }
            Renglon {
                texto: "Acomodarlo con el mouse"
                detalle: "Mover la barra y los íconos, y agregar relojes, notas, medidores…"
                Boton { implicitHeight: Tema.altoBoton; activo: true; onTocado: Motor.panel = "editar"; Letra { text: "Editar el escritorio" } }
            }

            Titulo { text: "COLORES" }
            Renglon {
                texto: "Color principal"
                detalle: "Cambia la barra, los paneles y el borde de las ventanas"
                Row {
                    spacing: 8
                    Repeater {
                        model: [["#b48cff", "#5fd7c4"], ["#6fb7ff", "#7de3a1"], ["#5fd7c4", "#b48cff"], ["#8fd66a", "#f2cf63"], ["#ffb35c", "#ff7b9c"], ["#ff8fb8", "#8fc7ff"]]
                        Rectangle {
                            required property var modelData
                            readonly property bool puesto: String(Tema.acento) === modelData[0] && String(Tema.segundo) === modelData[1]
                            width: 32; height: width; radius: width / 2
                            border { width: puesto ? 3 : 0; color: Tema.texto }
                            gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0.35; color: modelData[0] } GradientStop { position: 1; color: modelData[1] } }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Motor.ajustar({ coloresDelFondo: false, tema: { acento: parent.modelData[0], segundo: parent.modelData[1], fondo: null, superficie: null } }) }
                        }
                    }
                }
            }
            Renglon {
                texto: "Sacar los colores del fondo"
                detalle: "Elige dos colores de la imagen, y los cambia si cambia el fondo"
                Opciones { lista: [{ t: "Sí", v: true }, { t: "No", v: false }]; valor: todo.a.coloresDelFondo ?? false; onElegido: v => Motor.ajustar({ coloresDelFondo: v }) }
            }
            Renglon {
                texto: "Efecto al abrir y cerrar ventanas"
                Opciones { lista: [{ t: "Suave", v: "" }, { t: "Brasas", v: "brasas" }, { t: "Lámpara", v: "lampara" }]; valor: todo.a.efecto ?? ""; onElegido: v => Motor.ajustar({ efecto: v }) }
            }

            Titulo { text: "DOCK" }
            Renglon {
                texto: "Cuándo se ve"
                Opciones { lista: [{ t: "Se corre si molesta", v: false }, { t: "Siempre", v: true }]; valor: todo.a.dockSiempre ?? false; onElegido: v => Motor.ajustar({ dockSiempre: v }) }
            }
            Renglon {
                texto: "Tamaño"
                detalle: "Clic derecho en un ícono del dock para fijarlo o ponerlo en el cajón"
                Opciones { lista: [{ t: "Chico", v: 34 }, { t: "Mediano", v: 42 }, { t: "Grande", v: 52 }]; valor: Diseno.dockIcono; onElegido: v => Motor.ajustar({ dockIcono: v }) }
            }

            Titulo { text: "COMODIDAD" }
            Renglon {
                texto: "Rayas del sonido"
                detalle: "Al lado del volumen, cuando suena algo"
                Opciones { lista: [{ t: "Sí", v: true }, { t: "No", v: false }]; valor: todo.a.rayas ?? true; onElegido: v => Motor.ajustar({ rayas: v }) }
            }
            Renglon {
                texto: "Achicar las ventanas para que entren todas"
                detalle: "Cada una nueva se queda con la mitad de otra. Si no, las que sobran van para el costado"
                Opciones { lista: [{ t: "Sí", v: true }, { t: "No", v: false }]; valor: todo.a.achicar ?? true; onElegido: v => Motor.ajustar({ achicar: v }) }
            }
            Renglon {
                texto: "Reabrir lo que tenías al entrar"
                detalle: "Los programas y en qué espacio estaban. Los juegos no"
                Opciones { lista: [{ t: "Sí", v: true }, { t: "No", v: false }]; valor: todo.a.reabrir ?? false; onElegido: v => Motor.ajustar({ reabrir: v }) }
            }

            Titulo { text: "PANTALLA" }
            Renglon {
                texto: "Bloquear si no la usás"
                detalle: "Mientras jugás no se bloquea"
                Opciones { lista: [{ t: "Nunca", v: 0 }, { t: "5 min", v: 5 }, { t: "10", v: 10 }, { t: "30", v: 30 }]; valor: todo.a.bloquearMinutos ?? 5; onElegido: v => Motor.ajustar({ bloquearMinutos: v }) }
            }
            Renglon {
                texto: "Luz nocturna"
                detalle: Noche.sirve ? "Menos azul para la vista" : "Esta pantalla no deja cambiarla"
                Opciones { lista: [{ t: "No", v: "no" }, { t: "De 20 a 7 h", v: "horario" }, { t: "Siempre", v: "si" }]; valor: Noche.modo; onElegido: v => Motor.ajustar({ noche: { modo: v } }) }
            }
            Renglon {
                visible: Noche.modo !== "no"
                texto: "Qué tan cálida"
                Deslizador {
                    readonly property int rango: Noche.menosCalida - Noche.masCalida
                    width: 260
                    valor: (Noche.menosCalida - Noche.calida) / rango
                    onCambiado: v => { tibio.k = Math.round((Noche.menosCalida - v * rango) / 100) * 100; tibio.restart(); valor = v; }
                    Timer { id: tibio; property int k; interval: 120 /* ms: que no mande uno por cada píxel que se arrastra */; onTriggered: Motor.ajustar({ noche: { kelvin: k } }) }
                }
            }

            Titulo { text: "CLIMA Y BUSCADOR" }
            Renglon {
                texto: "Ciudad"
                detalle: Clima.error || (Clima.lugar ? Clima.lugar.nombre + (Clima.ahora ? " · " + Clima.ahora.t + "°" : "") : "Sin ciudad no se conecta a nada")
                Row {
                    spacing: 8
                    Campo { id: ciudad; width: 230; implicitHeight: Tema.altoFila; vacio: "Escribí y dale Enter"; onAceptado: Clima.buscar(texto) }
                    Boton { visible: Clima.lugar !== null; implicitHeight: Tema.altoFila; onTocado: { Motor.ajustar({ clima: null }); Clima.encontradas = []; } Letra { text: "Quitar"; color: Tema.tenue } }
                }
            }
            Column {
                visible: Clima.encontradas.length > 0
                Repeater {
                    model: Clima.encontradas
                    Boton { required property var modelData; implicitHeight: Tema.altoBoton; onTocado: { todo.elegirCiudad(modelData); } Letra { text: parent.parent.modelData.nombre + ", " + parent.parent.modelData.detalle } }
                }
            }
            Renglon {
                texto: "Buscar también en mis archivos"
                Opciones { lista: [{ t: "Sí", v: true }, { t: "No", v: false }]; valor: todo.a.buscarArchivos ?? true; onElegido: v => Motor.ajustar({ buscarArchivos: v }) }
            }
        }
    }
}
