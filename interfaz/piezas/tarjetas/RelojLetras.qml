// SPDX-License-Identifier: GPL-3.0-only
// La hora escrita, de a cinco minutos: una frase, o un cuadro de letras donde se prenden las que la dicen.
import QtQuick
import Quickshell
import qs.componentes
import qs.servicios

Item {
    id: raiz
    property var o: ({})
    property color tinta: Tema.acento
    readonly property int ancho: 12 // letras por renglón
    readonly property int casilla: 21 // píxeles
    readonly property int cada: 5 // minutos
    // Las palabras en el orden en que se leen; lo que sobra del renglón se rellena. h: hora, m: minutos.
    readonly property var renglones: [["ES", "SON", "LA", "LAS"], ["h1:UNA", "h2:DOS", "h3:TRES"], ["h4:CUATRO", "h5:CINCO"], ["h6:SEIS", "h7:SIETE"], ["h8:OCHO", "h9:NUEVE"], ["h10:DIEZ", "h11:ONCE"], ["h12:DOCE", "Y", "MENOS"], ["m15:CUARTO", "m20:VEINTE"], ["m25:VEINTICINCO"], ["m10:DIEZ", "m5:CINCO"], ["m30:MEDIA"]]
    readonly property string relleno: "RTNLOKAMUPSEIDCBGFNAETOLRSMUPIAEDNCOTRLSEUIAMNBVTORESALDIPEUNCA"
    readonly property int quinto: Math.round((reloj.hours * 60 + reloj.minutes) / cada) * cada
    readonly property int pasados: quinto % 60
    readonly property int hora: (Math.floor(quinto / 60) + (pasados > 30 ? 1 : 0) + 11) % 12 + 1
    readonly property int minutos: pasados > 30 ? 60 - pasados : pasados
    readonly property var dichas: [hora === 1 ? "ES" : "SON", hora === 1 ? "LA" : "LAS", "h" + hora, ...(minutos ? [pasados > 30 ? "MENOS" : "Y", "m" + minutos] : [])]
    readonly property var nombres: Object.assign({}, ...[].concat(...renglones).filter(p => p.includes(":")).map(p => { const [k, t] = p.split(":"); return { [k]: t }; }))
    readonly property string frase: { const t = dichas.map(d => nombres[d] ?? d).join(" ").toLowerCase(); return t[0].toUpperCase() + t.slice(1); }
    readonly property bool cuadro: o.forma !== "frase"
    // { l: letra, p: la palabra a la que pertenece }
    readonly property var letras: {
        const r = []; let k = 0;
        for (const ren of renglones) {
            const ps = ren.map(p => p.includes(":") ? p.split(":") : [p, p]);
            let sobra = ancho - ps.reduce((n, p) => n + p[1].length, 0);
            ps.forEach(([id, t], i) => {
                // El relleno va repartido entre palabra y palabra, siempre igual.
                const n = i ? Math.min(sobra, 1) : 0;
                for (let j = 0; j < n; ++j) r.push({ l: relleno[k++ % relleno.length], p: "" });
                sobra -= n;
                for (const l of t) r.push({ l, p: id });
            });
            while (sobra-- > 0) r.push({ l: relleno[k++ % relleno.length], p: "" });
        }
        return r;
    }
    implicitWidth: cuadro ? ancho * casilla : 260
    implicitHeight: cuadro ? renglones.length * casilla : dicho.implicitHeight
    SystemClock { id: reloj; precision: SystemClock.Minutes }
    Letra { id: dicho; visible: !raiz.cuadro; width: parent.width; text: raiz.frase; wrapMode: Text.Wrap; tamano: 30; fuerte: true; color: raiz.tinta; lineHeight: 0.95 }
    Grid {
        visible: raiz.cuadro
        columns: raiz.ancho
        Repeater {
            model: raiz.cuadro ? raiz.letras : []
            Letra {
                required property var modelData
                readonly property bool prendida: raiz.dichas.includes(modelData.p)
                width: raiz.casilla; height: raiz.casilla
                horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                text: modelData.l; tamano: Tema.letraGrande; fuerte: prendida
                color: prendida ? raiz.tinta : Qt.alpha(Tema.texto, 0.16)
            }
        }
    }
}
