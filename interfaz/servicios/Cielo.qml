// SPDX-License-Identifier: GPL-3.0-only
// La luna y el sol, calculados acá: no piden nada a internet. Comparado con ephem de 2025 a 2030: el sol, hasta 4 minutos de diferencia en Ushuaia y 2,5 en
// ciudades más al medio; el momento de la luna llena, hasta 37 minutos. Alcanza para mirar el cielo, no para navegar.
// Luna: Meeus, Astronomical Algorithms, capítulo 48 (la fórmula corta). Sol: la ecuación del amanecer de siempre, con la refracción del aire.
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: raiz
    readonly property real msDia: 86400000
    readonly property real j2000: 10957.5 // el mediodía del 1/1/2000, en días desde 1970
    readonly property real lunacion: 29.530588 // días de una luna nueva a la otra
    readonly property real bordeDelSol: -0.833 // grados: cuando asoma, contando lo que dobla la luz el aire

    function rad(g: real): real { return g * Math.PI / 180; }
    function dias(f: date): real { return f.getTime() / msDia - j2000; }
    function fecha(d: real): date { return new Date((d + j2000) * msDia); }
    function vuelta(g: real): real { return (g % 360 + 360) % 360; }

    // Cuánto se separó del sol, en grados: 0 nueva, 90 cuarto creciente, 180 llena, 270 cuarto menguante.
    function angulo(f: date): real {
        const t = dias(f) / 36525, D = rad(vuelta(297.8501921 + 445267.1114034 * t)), S = rad(vuelta(357.5291092 + 35999.0502909 * t)), L = rad(vuelta(134.9633964 + 477198.8675055 * t));
        return vuelta(D * 180 / Math.PI + 6.289 * Math.sin(L) - 2.1 * Math.sin(S) + 1.274 * Math.sin(2 * D - L) + 0.658 * Math.sin(2 * D) + 0.214 * Math.sin(2 * L) + 0.11 * Math.sin(D));
    }
    function luz(a: real): real { return (1 - Math.cos(rad(a))) / 2; } // qué parte se ve iluminada, de 0 a 1
    // La próxima vez que llega a ese ángulo. Se acerca de a saltos: la luna no va siempre igual de rápido.
    function proxima(grados: real, desde: date): date {
        let d = dias(desde) + vuelta(grados - angulo(desde)) / 360 * lunacion;
        for (let i = 0; i < 6; ++i) { const falta = vuelta(grados - angulo(fecha(d)) + 180) - 180; d += falta / 360 * lunacion; }
        return fecha(d);
    }
    readonly property var nombres: ["Luna nueva", "Luna creciente", "Cuarto creciente", "Gibosa creciente", "Luna llena", "Gibosa menguante", "Cuarto menguante", "Luna menguante"]
    readonly property int exacta: 7 // grados: medio día para cada lado, en que se dice "llena" y no "casi"
    function nombre(a: real): string {
        const cerca = Math.round(a / 90) * 90;
        return nombres[(Math.abs(a - cerca) <= exacta ? cerca / 45 : Math.floor(a / 90) * 2 + 1) % nombres.length];
    }

    // { sale, sube, pone } del día de esa fecha. En los polos puede no salir o no ponerse: entonces { siempre: true o false }.
    function sol(f: date, lat: real, lon: real): var {
        const n = Math.round(dias(new Date(f.getFullYear(), f.getMonth(), f.getDate(), 12)) + lon / 360) - lon / 360;
        const M = rad(vuelta(357.5291 + 0.98560028 * n)), c = 1.9148 * Math.sin(M) + 0.02 * Math.sin(2 * M) + 0.0003 * Math.sin(3 * M);
        const l = rad(vuelta(M * 180 / Math.PI + c + 180 + 102.9372)), sube = n + 0.0053 * Math.sin(M) - 0.0069 * Math.sin(2 * l);
        const s = Math.sin(l) * Math.sin(rad(23.4397)), x = (Math.sin(rad(bordeDelSol)) - Math.sin(rad(lat)) * s) / (Math.cos(rad(lat)) * Math.cos(Math.asin(s)));
        if (Math.abs(x) > 1) return { siempre: x < 0 };
        const medio = Math.acos(x) / (2 * Math.PI);
        return { sale: fecha(sube - medio), sube: fecha(sube), pone: fecha(sube + medio) };
    }
}
