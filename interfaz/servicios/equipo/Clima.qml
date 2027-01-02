// SPDX-License-Identifier: GPL-3.0-only
// Clima de Open-Meteo (gratis, sin cuenta). No pide nada hasta que elegís una ciudad; solo manda sus coordenadas.
pragma Singleton
import QtQuick
import Quickshell
import qs.servicios

Singleton {
    id: raiz
    readonly property var lugar: Motor.ajustes.clima ?? null // { nombre, lat, lon }
    property var ahora: null // { t, icono, texto }
    property var dias: []
    property var encontradas: []
    property string error: ""

    property bool falta: false // el pronóstico no llegó
    function pedir(url: string, f: var, mal = () => {}): void {
        const no = () => { error = "No pude leer el clima"; mal(); };
        Red.pedir(url, r => { try { f(r); error = ""; } catch (e) { no(); } }, no);
    }
    // Códigos del tiempo de la OMM, como los manda Open-Meteo (open-meteo.com/en/docs): 45 y 48 niebla, 51 a 67 lluvia, 71 a 77 nieve,
    // 80 a 82 chaparrones, 85 y 86 chaparrones de nieve, 95 a 99 tormenta.
    function codigo(c: int): var {
        if (c === 0) return ["weather-clear", "Despejado"];
        if (c <= 2) return ["weather-few-clouds", "Algo nublado"];
        if (c === 3) return ["weather-overcast", "Nublado"];
        if (c <= 48) return ["weather-fog", "Niebla"];
        if (c <= 67 || (c >= 80 && c <= 82)) return ["weather-showers", "Lluvia"];
        if (c <= 77 || c === 85 || c === 86) return ["weather-snow", "Nieve"];
        return ["weather-storm", "Tormenta"];
    }
    function buscar(ciudad: string): void {
        pedir("https://geocoding-api.open-meteo.com/v1/search?count=5&language=es&name=" + encodeURIComponent(ciudad), r => {
            encontradas = (r.results ?? []).map(x => ({ nombre: x.name, detalle: [x.admin1, x.country].filter(y => y).join(", "), lat: x.latitude, lon: x.longitude }));
            if (!encontradas.length) Qt.callLater(() => error = "No encontré esa ciudad");
        });
    }
    function actualizar(): void {
        if (!lugar) { ahora = null; dias = []; return; }
        pedir("https://api.open-meteo.com/v1/forecast?timezone=auto&forecast_days=5&current=temperature_2m,weather_code&daily=weather_code,temperature_2m_max,temperature_2m_min&latitude=" + lugar.lat + "&longitude=" + lugar.lon, r => {
            const [i, t] = codigo(r.current.weather_code);
            ahora = { t: Math.round(r.current.temperature_2m), icono: i, texto: t };
            dias = r.daily.time.map((d, k) => ({ dia: k ? new Date(d + "T12:00").toLocaleString(Qt.locale("es_AR"), "ddd") : "hoy", icono: codigo(r.daily.weather_code[k])[0], max: Math.round(r.daily.temperature_2m_max[k]), min: Math.round(r.daily.temperature_2m_min[k]) }));
            falta = false;
        }, () => { falta = true; });
    }
    onLugarChanged: actualizar()
    Renovar { falta: raiz.falta; running: raiz.lugar !== null && !Motor.juego; onTriggered: raiz.actualizar() }
}
