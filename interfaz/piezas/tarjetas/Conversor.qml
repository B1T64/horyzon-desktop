// SPDX-License-Identifier: GPL-3.0-only
// Pasar de una medida a otra. Las cuentas las hace el motor; acá está qué unidades se ofrecen.
import QtQuick
import qs.componentes
import qs.servicios

Column {
    id: raiz
    property string pid
    property color tinta: Tema.acento
    // De cada clase, las unidades con el nombre que entiende el motor (calculo.cpp). Las dos primeras son las que vienen elegidas.
    readonly property var clases: [
        { n: "Largo", u: ["cm", "pulgadas", "m", "pies", "km", "millas"] },
        { n: "Peso", u: ["kg", "libras", "g", "onzas"] },
        { n: "Calor", u: ["celsius", "fahrenheit", "kelvin"] },
        { n: "Líquido", u: ["litros", "galones", "ml"] },
        { n: "Rapidez", u: ["km/h", "mph", "m/s"] },
        { n: "Tiempo", u: ["horas", "min", "s", "dias", "semanas"] },
        { n: "Datos", u: ["GB", "GiB", "MB", "TB"] }]
    readonly property var suyo: Piezas.suyo(pid)
    readonly property var clase: clases.find(c => c.n === suyo.clase) ?? clases[0]
    readonly property string de: clase.u.includes(suyo.de) ? suyo.de : clase.u[0]
    readonly property string a: clase.u.includes(suyo.a) ? suyo.a : clase.u[1]
    width: 290
    spacing: 8
    // El motor contesta con doce cifras; acá alcanzan seis.
    readonly property int cifras: 6
    function corto(r: string): string {
        const m = r.match(/^([-\d.,\u202F]+)(.*)$/), n = m ? Number(m[1].replace(/\u202F/g, "").replace(",", ".")) : NaN;
        if (!isFinite(n)) return r;
        const c = Number(n.toPrecision(cifras)), tras = n ? Math.max(0, Math.min(12, cifras - 1 - Math.floor(Math.log10(Math.abs(n))))) : 0;
        return c.toLocaleString(Qt.locale("es_AR"), "f", tras).replace(/,?0+$/, x => x.startsWith(",") ? "" : c % 1 ? "" : x) + m[2];
    }
    component Unidades: Flow {
        id: fila
        property string cual
        signal elegida(string u)
        width: raiz.width
        spacing: 4
        Repeater { model: raiz.clase.u; Boton { required property string modelData; activo: modelData === fila.cual; relleno: true; onTocado: fila.elegida(modelData); Letra { text: parent.parent.modelData.replace("celsius", "°C").replace("fahrenheit", "°F").replace("kelvin", "K").replace("dias", "días"); tamano: Tema.letraChica } } }
    }
    Calculo { id: cuenta; texto: campo.texto.trim() ? campo.texto.trim() + " " + raiz.de + " a " + raiz.a : "" }
    Flow { width: raiz.width; spacing: 2; Repeater { model: raiz.clases; Boton { id: una; required property var modelData; activo: modelData === raiz.clase; onTocado: Piezas.guardar(raiz.pid, { clase: modelData.n, de: null, a: null }); Letra { text: una.modelData.n; tamano: Tema.letraChica; color: una.activo ? Tema.texto : Tema.tenue } } } }
    Campo { id: campo; width: raiz.width; implicitHeight: Tema.altoFila; vacio: "Cuánto"; texto: "1" }
    Unidades { cual: raiz.de; onElegida: u => Piezas.guardar(raiz.pid, { de: u, a: u === raiz.a ? raiz.de : raiz.a }) }
    Row {
        spacing: 8
        Boton { anchors.verticalCenter: parent.verticalCenter; onTocado: Piezas.guardar(raiz.pid, { de: raiz.a, a: raiz.de }); Simbolo { nombre: "object-flip-vertical-symbolic"; tinta: Tema.tenue } }
        Letra { anchors.verticalCenter: parent.verticalCenter; width: raiz.width - 44; text: cuenta.resultado ? raiz.corto(cuenta.resultado) : "—"; tamano: 22; fuerte: true; color: raiz.tinta }
    }
    Unidades { cual: raiz.a; onElegida: u => Piezas.guardar(raiz.pid, { a: u, de: u === raiz.de ? raiz.a : raiz.de }) }
}
