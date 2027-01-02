// SPDX-License-Identifier: GPL-3.0-only
#pragma once
#include <array>
#include <memory>

namespace horyzon {
using Colores = std::array<double, 3>;
Colores blanco(int kelvin); // cuánto rojo, verde y azul deja pasar (0..1)

// Luz nocturna: cambia el blanco de la pantalla. Al soltarla vuelve al original.
class Luz {
public:
    static constexpr int normal = 6500; // kelvin: blanco puro, sin teñir
    Luz();
    ~Luz();
    bool poner(int kelvin); // de "normal" para arriba no tiñe; false si la pantalla no deja
private:
    struct Dentro;
    std::unique_ptr<Dentro> d_;
};
}
