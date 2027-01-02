// SPDX-License-Identifier: GPL-3.0-only
#pragma once
#include <cstdint>
#include <limits>
#include <string>
#include <string_view>
#include <vector>

namespace horyzon {
using Letras = std::uint64_t; // un bit por letra
constexpr int bytesDistintos = std::numeric_limits<unsigned char>::max() + 1;
constexpr double sinErrores = 400; // un puntaje así o más es de algo que está tal cual; lo parecido, con un error de tipeo, da menos

// Texto preparado una sola vez: normalizado, con el comienzo de cada palabra y las iniciales.
struct Texto {
    std::string t, iniciales;
    Letras letras = 0; // qué letras contiene; descarta sin recorrer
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
        Letras letras = 0;
        Letras mascara[bytesDistintos];
    };
    static double campo(const Palabra &p, const Texto &x);
    std::vector<Palabra> palabras_;
    std::string entera_;
};
}
