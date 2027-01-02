// SPDX-License-Identifier: GPL-3.0-only
// Lo que va adentro de la barra: tres zonas con sus piezas. La usan la barra de verdad y la del modo de edición.
import QtQuick
import Quickshell
import qs.servicios

Item {
    id: raiz
    property var mesa: null
    property string salida
    readonly property int punta: 6 // entre las puntas redondas de la barra y la primera pieza
    readonly property int aireTitulo: 44 // lo que queda libre entre el nombre de la ventana y el medio
    readonly property var rows: ({ izquierda: izq, medio: med, derecha: der })

    component Zona: Row {
        id: zona
        required property string cual
        property real libre: 300
        spacing: cual === "derecha" ? 2 : Tema.juntas
        height: raiz.height
        readonly property alias piezas: rep
        // Lo que ocupan las que no se estiran.
        readonly property real fijo: { let t = 0; for (let i = 0; i < rep.count; ++i) { const p = rep.itemAt(i); if (p && p.pid !== "titulo" && p.visible) t += p.width + spacing; } return t; }
        Repeater {
            id: rep
            model: ScriptModel { values: Diseno.barra[zona.cual] }
            Pieza {
                id: pieza
                required property string modelData
                pid: modelData
                mesa: raiz.mesa
                salida: raiz.salida
                libre: zona.libre
                anchors.verticalCenter: parent?.verticalCenter
                Agarre { mesa: raiz.mesa; pid: pieza.modelData; de: zona.cual }
            }
        }
    }
    Zona { id: izq; cual: "izquierda"; x: raiz.punta; libre: med.x - raiz.punta - fijo - raiz.aireTitulo }
    Zona { id: med; cual: "medio"; x: Math.max(izq.fijo + 14, Math.min((raiz.width - width) / 2, der.x - width - 8)) }
    Zona { id: der; cual: "derecha"; x: raiz.width - width - raiz.punta }

    // Para soltar: la zona y la pieza que queda atrás de donde cae x, y dónde dibujar la marca.
    function destino(x: real, menos: string): var {
        const fin = izq.x + izq.width, m1 = med.width ? med.x : raiz.width / 2, m2 = m1 + med.width;
        const z = x < (fin + m1) / 2 ? izq : x < (m2 + Math.max(m2, der.width ? der.x : raiz.width - raiz.punta)) / 2 ? med : der;
        let ultimo = null;
        for (let i = 0; i < z.piezas.count; ++i) {
            const p = z.piezas.itemAt(i);
            if (!p || !p.visible) continue;
            if (x < z.x + p.x + p.width / 2) return { zona: z.cual, antes: p.modelData, x: z.x + p.x - z.spacing / 2 };
            ultimo = p;
        }
        return { zona: z.cual, antes: null, x: ultimo ? z.x + ultimo.x + ultimo.width + z.spacing / 2 : z === der ? raiz.width - raiz.punta : z === med ? raiz.width / 2 : raiz.punta };
    }
}
