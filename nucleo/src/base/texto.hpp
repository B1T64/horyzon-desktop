// SPDX-License-Identifier: GPL-3.0-only
#pragma once
#include <string>
#include <string_view>

namespace horyzon {
constexpr char suprimir = 0x7F; // el único carácter de control que no está antes del espacio
constexpr unsigned char finAscii = 0x80; // desde acá, los bytes de UTF-8 son pedazos de una letra

// Minúsculas y sin acentos ("Programación" -> "programacion"). Lo que no es latino se deja igual.
inline std::string normalizar(std::string_view s) {
    static constexpr std::string_view latin = // U+00C0..U+00FF
        "aaaaaaaceeeeiiiidnooooo*ouuuuypsaaaaaaaceeeeiiiidnooooo/ouuuuypy";
    constexpr unsigned char empieza = 0xC3, lugar = 0x3F; // en UTF-8 esas letras son un 0xC3 y otro byte, con el lugar en sus seis bits de abajo
    std::string r;
    r.reserve(s.size());
    for (size_t i = 0; i < s.size(); ++i) {
        const unsigned char c = s[i];
        if (c < finAscii) r += (c >= 'A' && c <= 'Z') ? char(c - 'A' + 'a') : char(c);
        else if (c == empieza && i + 1 < s.size()) r += latin[(unsigned char)s[++i] & lugar];
        else r += char(c);
    }
    return r;
}

// En UTF-8 una letra puede llevar varios bytes: todos menos el primero empiezan con los bits 10.
constexpr bool sigueLetra(char c) {
    constexpr unsigned char dosDeArriba = 0xC0, sonUnoCero = 0x80;
    return (static_cast<unsigned char>(c) & dosDeArriba) == sonUnoCero;
}
}
