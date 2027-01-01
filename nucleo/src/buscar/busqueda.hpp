// SPDX-License-Identifier: GPL-3.0-only
#pragma once
#include <cstdint>
#include <string>
#include <string_view>
#include <vector>

namespace horyzon {
// Texto preparado una sola vez: normalizado, con el comienzo de cada palabra y las iniciales.
struct Texto {
    std::string t, iniciales;
    std::uint64_t letras = 0; // qué letras contiene; descarta sin recorrer
    Texto() = default;
    explicit Texto(std::string_view original);
};

struct Ficha {
    Texto nombre, generico, claves, id;
    double uso = 0; // 0..1
};

class Consulta {
public:
    explicit Consulta(std::string_view texto);
    bool vacia() const { return palabras_.empty(); }
    double puntaje(const Ficha &f) const; // 0 = no coincide

private:
    struct Palabra {
        std::string t;
        std::uint64_t letras = 0;
        std::uint64_t mascara[256];
    };
    static double campo(const Palabra &p, const Texto &x);
    std::vector<Palabra> palabras_;
    std::string entera_;
};
}
