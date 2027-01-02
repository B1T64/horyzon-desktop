// SPDX-License-Identifier: GPL-3.0-only
// Lo que suena, de grave a agudo. Las diez bandas de Horyzon, más juntas y cayendo despacio.
#include "complemento.hpp"
#include <algorithm>

using namespace complemento;

int main() {
    constexpr size_t barras = 28;
    constexpr int caida = 6; // por cuadro
    std::vector<int> v(barras, 0);
    return correr({.sonido = [&](const std::vector<int> &b) -> Muestra {
        const bool nada = std::ranges::all_of(b, [](int x) { return x == 0; });
        for (size_t i = 0; i < barras; ++i) {
            const double donde = double(i) * double(b.size() - 1) / (barras - 1); // entre qué dos bandas cae
            const size_t k = std::min(size_t(donde), b.size() - 2);
            const int ahora = int(b[k] + (b[k + 1] - b[k]) * (donde - double(k)));
            v[i] = nada ? 0 : std::max(ahora, v[i] - caida);
        }
        return {.ayuda = "lo que suena", .dibujo = Dibujo{"espectro", v}};
    }});
}
