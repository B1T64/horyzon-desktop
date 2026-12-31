// SPDX-License-Identifier: GPL-3.0-only
#pragma once
#include <array>
#include <memory>

namespace horyzon {
std::array<double, 3> blanco(int kelvin); // cuánto rojo, verde y azul deja pasar (0..1)

// Luz nocturna: cambia el blanco de la pantalla. Al soltarla vuelve al original.
class Luz {
public:
    Luz();
    ~Luz();
    bool poner(int kelvin); // 6500 o más = normal; false si la pantalla no deja
private:
    struct Dentro;
    std::unique_ptr<Dentro> d_;
};
}
