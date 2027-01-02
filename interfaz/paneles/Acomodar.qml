// SPDX-License-Identifier: GPL-3.0-only
// Todo lo que se puede hacer con la ventana y con su grupo, con el mouse. IDEA del menú de la barra de título de KDE,
// de Tiling Shell (GNOME) y de las plantillas de Windows 11.
import QtQuick
import qs.componentes
import qs.servicios

Panel {
    id: panel
    nombre: "acomodar"
    ancho: 420
    lado: Qt.AlignLeft
    Column {
        id: todo
        readonly property var v: Motor.ventanas.find(x => x.id === (Ventanas.senalada || Motor.actual)) ?? null
        Component.onDestruction: Ventanas.senalada = 0
        property real cerrando: 0 // a esta se le pidió que se cierre
        property bool noResponde: false
        readonly property bool insiste: noResponde && v?.id === cerrando // el botón no cambia de lugar: queda abajo del mouse
        readonly property bool sigue: Motor.ventanas.some(x => x.id === cerrando)
        onSigueChanged: if (cerrando && !sigue) Motor.panel = ""
        function cerrar(): void {
            if (insiste) { hacer("forzar"); return; }
            noResponde = false; cerrando = v.id; paciencia.restart(); Motor.pedir("cerrar", { id: v.id });
        }
        Timer { id: paciencia; interval: 1000 /* ms: lo que tarda en cerrarse uno sano */; onTriggered: todo.noResponde = true }
        readonly property real util: panel.ancho - 2 * padding
        readonly property var grupos: Motor.escritorios.filter(e => e.salida === Motor.escritorios.find(x => x.foco)?.salida)
        readonly property int cuantas: Motor.ventanas.filter(x => !x.flotante && x.escritorio === nombre.grupo?.id).length
        function hacer(que: string, datos: var): void { const id = v?.id; Motor.panel = ""; Motor.pedir(que, Object.assign({ id }, datos ?? {})); }
        padding: 20
        spacing: Tema.entrePartes

        Row {
            visible: todo.v !== null
            spacing: 10
            Icono { id: suyo; nombre: todo.v?.icono ?? ""; implicitSize: 24 }
            Letra { width: todo.util - suyo.width - parent.spacing; anchors.verticalCenter: parent.verticalCenter; text: (todo.insiste ? "Sigue abierta: " : "") + (todo.v?.titulo ?? ""); tamano: Tema.letraGrande; fuerte: true }
        }
        Row {
            visible: todo.v !== null
            spacing: 8
            Repeater {
                model: [{ t: "Un tercio", a: 33.3333 }, { t: "Mitad", a: 50 }, { t: "Dos tercios", a: 66.6667 }, { t: "Entera", a: 100 }]
                Plano { required property var modelData; width: (todo.util - 3 * parent.spacing) / 4; rotulo: modelData.t; partes: [[0, 0, modelData.a / 100, 1], ...(modelData.a < 100 ? [[modelData.a / 100, 0, 1 - modelData.a / 100, 1]] : [])]; onTocado: todo.hacer("ancho", { dato: modelData.a }) }
            }
        }
        Flow {
            visible: todo.v !== null
            width: todo.util
            spacing: Tema.juntas
            Repeater {
                model: [
                    { t: todo.v?.flotante ? "Que no flote" : "Que flote", f: () => todo.hacer("flotar") },
                    { t: todo.v?.pegada ? "Que no me siga" : "Que me siga", f: () => todo.hacer("seguir") },
                    { t: "Pantalla completa", f: () => todo.hacer("completa") }]
                Boton { required property var modelData; height: Tema.altoBoton; relleno: true; onTocado: modelData.f(); Letra { text: parent.parent.modelData.t } }
            }
            Boton { height: Tema.altoBoton; color: Qt.alpha(Tema.alerta, encima ? 0.6 : 0.35); onTocado: todo.cerrar(); Letra { text: todo.insiste ? "Forzar" : "Cerrar"; fuerte: true } }
        }
        Seccion { visible: todo.v !== null; text: "LLEVARLA A" }
        Flow {
            visible: todo.v !== null
            width: todo.util
            spacing: Tema.juntas
            Repeater {
                model: todo.grupos
                Boton {
                    id: grupo
                    required property var modelData
                    required property int index
                    readonly property bool ultimo: index === todo.grupos.length - 1 && !modelData.ventanas && !modelData.nombre
                    height: Tema.altoBoton
                    activo: modelData.id === todo.v?.escritorio
                    relleno: true
                    onTocado: todo.hacer("llevar", { escritorio: modelData.id })
                    Letra { text: grupo.ultimo ? "Grupo nuevo" : (grupo.index + 1) + (grupo.modelData.nombre || grupo.modelData.tipo ? " · " + (grupo.modelData.nombre || grupo.modelData.tipo) : "") }
                }
            }
        }
        Rectangle { width: todo.util; height: 1; color: Tema.borde }
        Seccion { text: "ESTE GRUPO" }
        Campo {
            id: nombre
            readonly property var grupo: todo.grupos.find(g => g.foco) ?? null
            visible: Motor.niri
            width: todo.util; implicitHeight: Tema.altoFila
            vacio: "Ponele un nombre y dale Enter"
            entrada.maximumLength: 24 // más no entra en la barra
            onGrupoChanged: if (!entrada.activeFocus) texto = grupo?.nombre ?? ""
            onAceptado: { Nombres.poner(grupo.id, texto); Motor.panel = ""; }
        }
        // Se guardan cuando lo pedís y no solos: si no, al cerrar uno el grupo se olvidaría de que lo tenía.
        Flow {
            id: suyos
            readonly property var faltan: Nombres.faltan(nombre.grupo)
            readonly property var hay: Nombres.actuales(nombre.grupo)
            readonly property bool distintos: hay.length > 0 && JSON.stringify(hay.map(x => x.id).sort()) !== JSON.stringify(Nombres.suyos(nombre.grupo?.nombre ?? "").map(x => x.id).sort())
            component Programas: Boton {
                property string rotulo
                property var lista
                readonly property int maximo: 6 // íconos que entran al lado del texto
                height: Tema.altoBoton
                relleno: true
                Row { height: 20; spacing: Tema.juntas; Letra { text: rotulo; anchors.verticalCenter: parent.verticalCenter } Repeater { model: lista.slice(0, maximo); Icono { required property var modelData; nombre: modelData.icono; implicitSize: 18; anchors.verticalCenter: parent.verticalCenter } } }
            }
            visible: nombre.visible && !!nombre.grupo?.nombre && (faltan.length > 0 || distintos)
            width: todo.util
            spacing: Tema.juntas
            Programas { visible: suyos.faltan.length > 0; rotulo: suyos.hay.length ? "Abrir los que faltan" : "Abrir sus programas"; lista: suyos.faltan; onTocado: { Nombres.abrir(nombre.grupo); Motor.panel = ""; } }
            Programas { visible: suyos.distintos; rotulo: "Recordar estos programas"; lista: suyos.hay; onTocado: Nombres.recordar(nombre.grupo) }
        }
        Row {
            enabled: todo.cuantas > 0 || Lienzo.hay // elegir una forma también saca de "sin bordes"
            opacity: enabled ? 1 : 0.4
            spacing: 8
            Repeater {
                model: [
                    { t: "Al lado", d: "lado", p: [[0, 0, 1 / 3, 1], [1 / 3, 0, 1 / 3, 1], [2 / 3, 0, 1 / 3, 1]] },
                    { t: "Cuadros", d: "grilla", p: [[0, 0, .5, .5], [.5, 0, .5, .5], [0, .5, .5, .5], [.5, .5, .5, .5]] },
                    { t: "Una grande", d: "principal", p: [[0, 0, .6, 1], [.6, 0, .4, .5], [.6, .5, .4, .5]] },
                    { t: "Pestañas", d: "pestanas", p: [[0, .22, 1, .78], [0, 0, .3, .18], [.3, 0, .3, .18], [.6, 0, .3, .18]] },
                    { t: "Espiral", d: "espiral", p: [[0, 0, .5, 1], [.5, 0, .5, .5], [.5, .5, .25, .5], [.75, .5, .25, .5]] }]
                Plano { required property var modelData; width: (todo.util - 4 * parent.spacing) / 5; rotulo: modelData.t; partes: modelData.p; onTocado: todo.hacer("acomodar", { dato: modelData.d }) }
            }
        }
        Boton {
            visible: Motor.lienzos
            width: todo.util; height: Tema.altoGrande; radius: Tema.radioCuadro
            relleno: true
            activo: Lienzo.hay
            onTocado: todo.hacer("acomodar", { dato: Lienzo.hay ? "grilla" : "sinbordes" })
            Row { height: 20; spacing: 10; Simbolo { nombre: "view-fullscreen-symbolic" } Letra { text: Lienzo.hay ? "Sin bordes. Tocá para volver a los cuadros" : "Sin bordes: un plano más grande que la pantalla"; anchors.verticalCenter: parent.verticalCenter } }
        }
        Boton {
            width: todo.util; height: Tema.altoGrande; radius: Tema.radioCuadro
            color: Qt.alpha(Tema.acento, encima ? 0.4 : 0.22)
            onTocado: { Motor.panel = ""; Motor.pedir("ordenar"); }
            Row { height: 20; spacing: 10; Simbolo { nombre: "view-grid-symbolic" } Letra { text: "Ordenar todo: juegos, internet, programar…"; anchors.verticalCenter: parent.verticalCenter } }
        }
    }
}
