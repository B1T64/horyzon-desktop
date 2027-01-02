// SPDX-License-Identifier: GPL-3.0-only
// Lo que cae del cielo: cuántas gotas o copos hay de cada tamaño, a qué velocidad caen y cuánto tapan la vista. Sin tocar la placa.
#pragma once
#include <algorithm>
#include <cmath>
#include <numbers>

namespace caida {
// Tamaños en milímetros (en la nieve, el de la gota que queda al derretirla), velocidades en m/s, intensidad en milímetros de agua por hora.
struct Caida {
    bool nieve = false; double fuerza = 0; // 0: no cae nada
    static constexpr double Chica = .8, ChicaNieve = .6, Grande = 6; // más chicas no se ven una por una; más grandes se parten

    // De cada tamaño hay menos cuanto más grande: desde * exp(-baja * d), por metro cúbico y por milímetro. Lluvia: Marshall y Palmer, 1948. Nieve: Gunn y Marshall, 1958.
    double desde() const { return nieve ? 3800 * std::pow(fuerza, -.87) : 8000; }
    double baja() const { return nieve ? 2.55 * std::pow(fuerza, -.48) : 4.1 * std::pow(fuerza, -.21); }
    double minimo() const { return nieve ? ChicaNieve : Chica; }
    double cuantas() const { return fuerza > 0 ? desde() / baja() * std::exp(-baja() * minimo()) : 0; } // las que se ven, por metro cúbico
    // El copo es mucho más ancho que su gota: masa = .037 ancho^1,9, en mg y mm, medido hasta 12 mm (Locatelli y Hobbs, 1974: cristales pegados y escarchados).
    static constexpr double CopoMax = 12;
    double ancho(double d) const { return nieve ? std::min(CopoMax, std::pow(std::numbers::pi / 6 * d * d * d / .037, 1 / 1.9)) : d; }
    // Cuánta luz se pierde por km: cada una tapa el doble de su sombra.
    double tapa() const {
        constexpr int Partes = 200; double s = 0; if (fuerza <= 0) return 0;
        for (int i = 0; i < Partes; ++i) { const double d = (i + .5) * Grande / Partes, a = ancho(d); s += desde() * std::exp(-baja() * d) * std::numbers::pi / 2 * a * a * Grande / Partes; }
        return s * 1e-3; // de mm² por m³ a 1/km
    }
};
}
