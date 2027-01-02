// SPDX-License-Identifier: GPL-3.0-only
// MEJORADO a partir de KRunner (plasma-workspace, runners/services: bitap.h, LGPL-3.0-only),
// (C) Harald Sitter y colaboradores de KDE. El uso como desempate viene de la idea de Scorer.js de Dux (MIT, Avenge Media).
// Qué cambia: tabla de 2 KB en vez de 512 KB, nombres preparados una sola vez, sin acentos, iniciales ("vsc"),
// errores de tipeo solo desde 5 letras (con 2 letras KRunner acepta casi cualquier cosa) y peso por uso.
#include "buscar/busqueda.hpp"
#include "base/texto.hpp"
#include <algorithm>
#include <bit>

namespace horyzon {
namespace {
constexpr int bits = std::numeric_limits<Letras>::digits;
constexpr size_t largoDePalabra = bits - 2; // parecido() usa un bit por letra y dos más
constexpr size_t letrasParaPerdonar = 5;    // con menos, casi todo se parece a algo ("gato" y "calculator")

// Cuánto vale encontrar la palabra, según dónde está. Importa el orden, y que lo parecido no le gane a nada exacto.
constexpr double principioEntera = 950, principio = 900; // del nombre
constexpr double palabraEntera = 850, palabra = 800;     // otra palabra del nombre
constexpr double iniciales = 700, inicialesDelMedio = 550;
constexpr double enElMedio = 500;
constexpr double parecida = 300;
constexpr double porLargo = 40; // se suma entero si la palabra ocupa todo el nombre, y en proporción si ocupa menos
static_assert(parecida + porLargo < sinErrores && sinErrores < enElMedio);
// Cuánto cuenta encontrarla en otro lado que no es el nombre.
constexpr double enGenerico = .6, enId = .5, enClaves = .4;
constexpr double nombreIdentico = 3000;            // más que cualquier otra suma
constexpr double porUso = 250, porUsoSolo = 1000;  // lo que más se usa, al buscar y sin escribir nada

bool esLetra(unsigned char c) { return (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9') || c >= finAscii; }
Letras bit(unsigned char c) { return Letras(1) << (c % bits); }

// Bitap con una edición (Damerau-Levenshtein): cambiar, agregar, sacar o dar vuelta dos letras.
bool parecido(const Letras (&mascara)[bytesDistintos], int largo, std::string_view s) {
    Letras r0 = ~Letras(1), r1 = r0, giro = r0;
    const Letras fin = Letras(1) << largo;
    // Una letra puede faltar al principio.
    r1 &= ~Letras(2);
    for (unsigned char c : s) {
        const Letras m = mascara[c], v0 = r0, v1 = r1;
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
    if (i == 0) return termina ? principioEntera : principio;
    if (!esLetra(t[i - 1])) return termina ? palabraEntera : palabra;
    return enElMedio;
}
// La palabra tal cual, o las iniciales ("vsc"). 0 = no está.
double exacta(const std::string &p, const Texto &x) {
    double mejor = 0;
    for (size_t i = x.t.find(p); i != std::string::npos; i = x.t.find(p, i + 1)) {
        mejor = std::max(mejor, lugar(x.t, i, p.size()));
        if (i == 0) break;
    }
    if (mejor) return mejor + porLargo * double(p.size()) / double(x.t.size());
    if (p.size() < 2 || x.iniciales.find(p) == std::string::npos) return 0;
    return x.iniciales.starts_with(p) ? iniciales : inicialesDelMedio;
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
            p.t = entera_.substr(i, std::min(f - i, largoDePalabra));
            std::fill(std::begin(p.mascara), std::end(p.mascara), ~Letras(0));
            for (size_t k = 0; k < p.t.size(); ++k) {
                p.mascara[(unsigned char)p.t[k]] &= ~(Letras(1) << k);
                p.letras |= bit(p.t[k]);
            }
            palabras_.push_back(std::move(p));
        }
        i = f + 1;
    }
}

double Consulta::campo(const Palabra &p, const Texto &x) {
    if (x.t.empty()) return 0;
    const Letras faltan = p.letras & ~x.letras;
    if (!faltan) if (const double v = exacta(p.t, x)) return v;
    // Con una sola edición puede faltar a lo sumo una letra distinta.
    if (p.t.size() >= letrasParaPerdonar && std::popcount(faltan) <= 1 && parecido(p.mascara, int(p.t.size()), x.t))
        return parecida + porLargo * double(p.t.size()) / double(std::max(p.t.size(), x.t.size()));
    return 0;
}

double Consulta::puntaje(const Ficha &f) const {
    if (palabras_.empty()) return 1. + f.uso * porUsoSolo;
    if (f.nombre.t == entera_) return nombreIdentico + f.uso;
    double suma = 0;
    for (const auto &p : palabras_) {
        const double m = std::max({campo(p, f.nombre), campo(p, f.generico) * enGenerico, campo(p, f.id) * enId, campo(p, f.claves) * enClaves});
        if (m <= 0) return 0; // tienen que estar todas las palabras
        suma += m;
    }
    return suma / double(palabras_.size()) + f.uso * porUso;
}
}
