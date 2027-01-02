// SPDX-License-Identifier: GPL-3.0-only
// Dónde están el sol, la luna y las estrellas a una hora y en un lugar. Fórmulas cortas (Paul Schlyter; Meeus): se equivocan en menos de medio grado.
#pragma once
#include <array>
#include <cmath>

namespace astros {
constexpr double SegundosDia = 86400;
constexpr double Dia1999 = 10956, J2000 = 10957.5; // días desde 1970: el 31-12-1999 a las 0, que usa Schlyter, y el 1-1-2000 a mediodía, que usa Meeus
struct V { double x = 0, y = 0, z = 0; };
inline V operator+(const V &a, const V &b) { return {a.x + b.x, a.y + b.y, a.z + b.z}; }
inline V operator*(const V &a, double k) { return {a.x * k, a.y * k, a.z * k}; }
inline double punto(const V &a, const V &b) { return a.x * b.x + a.y * b.y + a.z * b.z; }
inline V unidad(const V &a) { return a * (1 / std::sqrt(punto(a, a))); }
constexpr double grado = M_PI / 180;
inline double sen(double g) { return std::sin(g * grado); }
inline double cose(double g) { return std::cos(g * grado); }
inline V de(double lon, double lat) { return {cose(lon) * cose(lat), sen(lon) * cose(lat), sen(lat)}; } // ángulos a dirección

// Todo en coordenadas del cielo (ecuatoriales). `dia`: días desde el 31-12-1999 a las 0 UTC.
struct Astros {
    double dia, sideral; // sideral: hacia dónde apunta el meridiano, en grados
    V sol, luna;
    double llena; // cuánta luna se ve iluminada, 0 a 1

    Astros(double segundos, double lon) : dia(segundos / SegundosDia - Dia1999), sideral(0), llena(0) {
        // Cada número es un dato de la órbita de la Tierra o de la luna: dónde estaba ese día, en grados, y cuánto cambia por día.
        const double oblicua = 23.4393 - 3.563e-7 * dia;
        const auto ecuador = [&](const V &e) { return V{e.x, e.y * cose(oblicua) - e.z * sen(oblicua), e.y * sen(oblicua) + e.z * cose(oblicua)}; };
        const double w = 282.9404 + 4.70935e-5 * dia, ms = 356.0470 + .9856002585 * dia;
        const double ls = w + ms + 1.915 * sen(ms) + .020 * sen(2 * ms); // longitud verdadera del sol
        sol = ecuador(de(ls, 0));
        const double nodo = 125.1228 - .0529538083 * dia, wl = 318.0634 + .1643573223 * dia, ml = 115.3654 + 13.0649929509 * dia, e = .054900, inclina = 5.1454; // e: cuánto de óvalo tiene la órbita de la luna; inclina: respecto de la de la Tierra
        double E = ml + e / grado * sen(ml) * (1 + e * cose(ml));
        for (int i = 0; i < 4; ++i) E -= (E - e / grado * sen(E) - ml) / (1 - e * cose(E));
        const double x = cose(E) - e, y = std::sqrt(1 - e * e) * sen(E), v = std::atan2(y, x) / grado;
        const V o{cose(nodo) * cose(v + wl) - sen(nodo) * sen(v + wl) * cose(inclina), sen(nodo) * cose(v + wl) + cose(nodo) * sen(v + wl) * cose(inclina), sen(v + wl) * sen(inclina)};
        const double ll = nodo + wl + ml, D = ll - (w + ms), F = ll - nodo;
        // Lo que la corren el sol y la Tierra: las correcciones más grandes, en grados (Schlyter).
        const double lon2 = std::atan2(o.y, o.x) / grado - 1.274 * sen(ml - 2 * D) + .658 * sen(2 * D) - .186 * sen(ms) - .059 * sen(2 * ml - 2 * D) - .057 * sen(ml - 2 * D + ms) + .053 * sen(ml + 2 * D) + .046 * sen(2 * D - ms) + .041 * sen(ml - ms) - .035 * sen(D) - .031 * sen(ml + ms);
        const double lat2 = std::asin(o.z) / grado - .173 * sen(F - 2 * D) - .055 * sen(ml - F - 2 * D) - .046 * sen(ml + F - 2 * D) + .033 * sen(F + 2 * D) + .017 * sen(2 * ml + F);
        luna = ecuador(de(lon2, lat2));
        llena = (1 - punto(sol, luna)) / 2;
        sideral = std::fmod(280.46061837 + 360.98564736629 * (segundos / SegundosDia - J2000) + lon, 360);
    }
};

// La cámara: parada en una latitud, mirando a un rumbo (grados desde el norte hacia el este). x a la derecha, y arriba, z adelante.
struct Mirada {
    V x, y, z;
    Mirada(double sideral, double lat, double rumbo) {
        const V este{-sen(sideral), cose(sideral), 0}, norte{-sen(lat) * cose(sideral), -sen(lat) * sen(sideral), cose(lat)};
        y = de(sideral, lat); z = norte * cose(rumbo) + este * sen(rumbo); x = este * cose(rumbo) + norte * -sen(rumbo);
    }
    V operator()(const V &c) const { return {punto(x, c), punto(y, c), punto(z, c)}; }
};
inline double altura(const V &enCamara) { return std::asin(std::fmax(-1, std::fmin(1, enCamara.y))) / grado; }
inline double rumbo(const V &enCamara) { return std::atan2(enCamara.x, enCamara.z) / grado; }
}
