// SPDX-License-Identifier: GPL-3.0-only
#include "base/archivos.hpp"
#include "base/unidades.hpp"
#include <array>
#include <fstream>

namespace horyzon {
namespace fs = std::filesystem;
namespace { constexpr std::size_t deUnaVez = 16 * kibi; }

std::optional<std::string> leerArchivo(const fs::path &ruta) {
    std::ifstream f(ruta, std::ios::binary);
    if (!f) return {};
    std::string t;
    std::array<char, deUnaVez> b{};
    // Con read y no con un iterador: si el disco falla, o es una carpeta, el iterador tira una excepción.
    while (f.read(b.data(), b.size()) || f.gcount()) t.append(b.data(), size_t(f.gcount()));
    return f.bad() ? std::nullopt : std::optional(std::move(t));
}

std::optional<std::string> leerAjeno(const fs::path &ruta, std::size_t tope) {
    std::error_code e; // un caño dejaría al motor esperando, y /dev/zero no termina nunca
    return fs::is_regular_file(ruta, e) && fs::file_size(ruta, e) <= tope && !e ? leerArchivo(ruta) : std::nullopt;
}

bool guardarArchivo(const fs::path &ruta, const std::string &t) {
    std::error_code e;
    // Hay quien guarda sus ajustes en otra carpeta y acá deja un enlace: se escribe donde apunta.
    const fs::path destino = fs::is_symlink(ruta, e) ? fs::weakly_canonical(ruta, e) : ruta;
    fs::create_directories(destino.parent_path(), e);
    fs::path nuevo = destino; nuevo += ".nuevo";
    { std::ofstream f(nuevo, std::ios::binary); if (!(f << t) || !f.flush()) return false; }
    fs::rename(nuevo, destino, e);
    return !e;
}
}
