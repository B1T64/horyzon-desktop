// SPDX-License-Identifier: GPL-3.0-only
// MEJORADO a partir de KRunner (plasma-workspace, runners/services: bitap.h, LGPL-3.0-only),
// (C) Harald Sitter y colaboradores de KDE. El uso como desempate viene de la idea de Scorer.js de Dux (MIT, Avenge Media).
// Qué cambia: tabla de 2 KB en vez de 512 KB, nombres preparados una sola vez, sin acentos, iniciales ("vsc"),
// errores de tipeo solo desde 4 letras (con 2 letras KRunner acepta casi cualquier cosa) y peso por uso.
#include "buscar/busqueda.hpp"
#include "base/texto.hpp"
#include <algorithm>
#include <bit>

namespace horyzon {
namespace {
bool esLetra(unsigned char c) { return (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9') || c >= 0x80; }
std::uint64_t bit(unsigned char c) { return std::uint64_t(1) << (c & 63); }

// Bitap con una edición (Damerau-Levenshtein): cambiar, agregar, sacar o dar vuelta dos letras.
bool parecido(const std::uint64_t (&mascara)[256], int largo, std::string_view s) {
    std::uint64_t r0 = ~std::uint64_t(1), r1 = r0, giro = r0;
    const std::uint64_t fin = std::uint64_t(1) << largo;
    // Una letra puede faltar al principio.
    r1 &= ~std::uint64_t(2);
    for (unsigned char c : s) {
        const std::uint64_t m = mascara[c], v0 = r0, v1 = r1;
        r0 = (r0 | m) << 1;
        r1 = ((v1 | m) << 1) & (v0 << 1) & (r0 << 1) & v0 & ((giro | (m << 1)) << 1);
        giro = (v0 << 1) | m;
        if (!(r1 & fin)) return true;
    }
    return false;
}

// Cuánto vale encontrar la palabra en ese lugar: más al principio del nombre o de otra palabra, y si no sigue de largo.
double lugar(std::string_view t, size_t i, size_t largo) {
    const bool termina = i + largo == t.size() || !esLetra(t[i + largo]);
    if (i == 0) return termina ? 950. : 900.;
    if (!esLetra(t[i - 1])) return termina ? 850. : 800.;
    return 500.;
}
// La palabra tal cual, o las iniciales ("vsc"). 0 = no está.
double exacta(const std::string &p, const Texto &x) {
    double mejor = 0;
    for (size_t i = x.t.find(p); i != std::string::npos; i = x.t.find(p, i + 1)) {
        mejor = std::max(mejor, lugar(x.t, i, p.size()));
        if (i == 0) break;
    }
    if (mejor) return mejor + 40. * double(p.size()) / double(x.t.size());
    if (p.size() < 2 || x.iniciales.find(p) == std::string::npos) return 0;
    return x.iniciales.starts_with(p) ? 700. : 550.;
}
}

Texto::Texto(std::string_view original) : t(normalizar(original)) {
    for (size_t i = 0; i < t.size(); ++i) {
        letras |= bit(t[i]);
        const bool mayusculaInterna = i && i < original.size() && t.size() == original.size() && original[i] >= 'A' && original[i] <= 'Z'
            && original[i - 1] >= 'a' && original[i - 1] <= 'z';
        if (esLetra(t[i]) && (!i || !esLetra(t[i - 1]) || mayusculaInterna)) iniciales += t[i];
    }
}

Consulta::Consulta(std::string_view texto) : entera_(normalizar(texto)) {
    while (!entera_.empty() && entera_.back() == ' ') entera_.pop_back();
    entera_.erase(0, entera_.find_first_not_of(' ') == std::string::npos ? entera_.size() : entera_.find_first_not_of(' '));
    for (size_t i = 0; i < entera_.size();) {
        const size_t f = std::min(entera_.find(' ', i), entera_.size());
        if (f > i) {
            Palabra p;
            p.t = entera_.substr(i, std::min<size_t>(f - i, 62));
            std::fill(std::begin(p.mascara), std::end(p.mascara), ~std::uint64_t(0));
            for (size_t k = 0; k < p.t.size(); ++k) {
                p.mascara[(unsigned char)p.t[k]] &= ~(std::uint64_t(1) << k);
                p.letras |= bit(p.t[k]);
            }
            palabras_.push_back(std::move(p));
        }
        i = f + 1;
    }
}

double Consulta::campo(const Palabra &p, const Texto &x) {
    if (x.t.empty()) return 0;
    const std::uint64_t faltan = p.letras & ~x.letras;
    if (!faltan) if (const double v = exacta(p.t, x)) return v;
    // Con menos de cinco letras casi todo se parece a algo ("gato" y "calculator"). Con una sola edición puede faltar a lo sumo una letra distinta.
    if (p.t.size() >= 5 && std::popcount(faltan) <= 1 && parecido(p.mascara, int(p.t.size()), x.t))
        return 300. + 40. * double(p.t.size()) / double(std::max(p.t.size(), x.t.size()));
    return 0;
}

double Consulta::puntaje(const Ficha &f) const {
    if (palabras_.empty()) return 1. + f.uso * 1000.;
    if (f.nombre.t == entera_) return 3000. + f.uso;
    double suma = 0;
    for (const auto &p : palabras_) {
        const double m = std::max({campo(p, f.nombre), campo(p, f.generico) * .6, campo(p, f.id) * .5, campo(p, f.claves) * .4});
        if (m <= 0) return 0; // tienen que estar todas las palabras
        suma += m;
    }
    return suma / double(palabras_.size()) + f.uso * 250.;
}
}
