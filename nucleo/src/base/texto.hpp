// SPDX-License-Identifier: GPL-3.0-only
#pragma once
#include <string>
#include <string_view>

namespace horyzon {
// Minúsculas y sin acentos ("Programación" -> "programacion"). Lo que no es latino se deja igual.
inline std::string normalizar(std::string_view s) {
    static constexpr std::string_view latin = // U+00C0..U+00FF
        "aaaaaaaceeeeiiiidnooooo*ouuuuypsaaaaaaaceeeeiiiidnooooo/ouuuuypy";
    std::string r;
    r.reserve(s.size());
    for (size_t i = 0; i < s.size(); ++i) {
        const unsigned char c = s[i];
        if (c < 0x80) r += (c >= 'A' && c <= 'Z') ? char(c + 32) : char(c);
        else if (c == 0xC3 && i + 1 < s.size()) r += latin[(unsigned char)s[++i] & 0x3F];
        else r += char(c);
    }
    return r;
}

// En UTF-8 una letra puede llevar varios bytes: todos menos el primero empiezan con los bits 10.
constexpr bool sigueLetra(char c) { return (static_cast<unsigned char>(c) & 0xC0) == 0x80; }
}
