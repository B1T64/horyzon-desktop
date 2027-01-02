// SPDX-License-Identifier: GPL-3.0-only
// "100 usd a pesos" en el buscador. IDEA de KRunner. Solo baja la tabla del día (nunca cuánto escribiste) y la guarda 6 horas.
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: raiz
    property var tasas: null // por dólar
    property var blue: null  // pesos por dólar: { compra, venta }
    property real cuando: 0
    property real cuandoBlue: 0
    property bool pidiendo: false
    property bool pidiendoBlue: false
    readonly property int msTabla: 6 * 3600 * 1000 // la oficial cambia una vez por día
    readonly property int msBlue: 10 * 60 * 1000 // el blue, a cada rato
    readonly property int sinCentavos: 1000 // desde acá los centavos molestan
    readonly property var nombres: ({ usd: "USD", dolar: "USD", dolares: "USD", ars: "ARS", peso: "ARS", pesos: "ARS", eur: "EUR", euro: "EUR", euros: "EUR", brl: "BRL", real: "BRL", reales: "BRL", clp: "CLP", uyu: "UYU", mxn: "MXN", cop: "COP", pen: "PEN", gbp: "GBP", jpy: "JPY", yen: "JPY", yenes: "JPY", cny: "CNY", cad: "CAD", aud: "AUD", chf: "CHF" })

    function numero(t: string): real {
        if (t.includes(",")) return parseFloat(t.replace(/\./g, "").replace(",", "."));
        return parseFloat(/^\d{1,3}(\.\d{3})+$/.test(t) ? t.replace(/\./g, "") : t);
    }
    // { n, de, a } o null. Sin destino, dólares y pesos se cruzan y lo demás va a pesos.
    function entender(texto: string): var {
        const t = texto.toLowerCase().replace(/[áéíóú]/g, c => "aeiou"["áéíóú".indexOf(c)]).replace(/u\$s|us\$/g, "usd").trim();
        const m = t.match(/^(\d[\d.,]*)\s*([a-z]+)(?:\s+(?:a|en)\s+([a-z]+))?$/);
        if (!m) return null;
        const de = nombres[m[2]], a = m[3] ? nombres[m[3]] : de === "ARS" ? "USD" : "ARS", n = numero(m[1]);
        return de && a && de !== a && isFinite(n) ? { n, de, a } : null;
    }
    function escribir(n: real): string { return n.toLocaleString(Qt.locale("es_AR"), "f", n >= sinCentavos ? 0 : 2); }
    function pedir(): void {
        const ya = Date.now();
        if (!pidiendo && (!tasas || ya - cuando >= msTabla)) {
            pidiendo = true;
            Red.pedir("https://open.er-api.com/v6/latest/USD", r => { pidiendo = false; tasas = r.rates ?? null; cuando = ya; }, () => { pidiendo = false; });
        }
        if (!pidiendoBlue && (!blue || ya - cuandoBlue >= msBlue)) {
            pidiendoBlue = true;
            Red.pedir("https://dolarapi.com/v1/dolares/blue", r => { pidiendoBlue = false; blue = r.venta ? { compra: r.compra, venta: r.venta } : null; cuandoBlue = ya; }, () => { pidiendoBlue = false; blue = null; });
        }
    }
    function sumar(texto: string, lista: var): var {
        const q = entender(texto);
        if (!q || !tasas?.[q.de] || !tasas[q.a]) return lista;
        const r = q.n / tasas[q.de] * tasas[q.a];
        const fila = (n, detalle) => ({ cuenta: escribir(n), nombre: escribir(n) + " " + q.a, detalle, icono: "accessories-calculator" });
        const mias = [fila(r, "Cambio oficial de hoy")];
        if (blue && q.de === "USD" && q.a === "ARS") mias.push(fila(q.n * blue.compra, "Blue, si vendés dólares"));
        if (blue && q.de === "ARS" && q.a === "USD") mias.push(fila(q.n / blue.venta, "Blue, si comprás dólares"));
        return [...mias, ...lista];
    }
}
