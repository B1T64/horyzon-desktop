// SPDX-License-Identifier: GPL-3.0-only
#include "ajustes.hpp"
#include <algorithm>
#include <cstdio>
#include <fstream>
#include <iterator>

namespace horyzon {
namespace fs = std::filesystem;
using nlohmann::json;

bool guardarArchivo(const fs::path &ruta, const std::string &t) {
    std::error_code e;
    fs::create_directories(ruta.parent_path(), e);
    fs::path nuevo = ruta; nuevo += ".nuevo";
    { std::ofstream f(nuevo); if (!(f << t) || !f.flush()) return false; }
    fs::rename(nuevo, ruta, e);
    return !e;
}

Ajustes::Ajustes(json fabrica, fs::path propio) : fabrica_(std::move(fabrica)), ruta_(std::move(propio)) {
    if (std::ifstream f(ruta_); f) {
        propios_ = json::parse(f, nullptr, false, true);
        if (!propios_.is_object()) { // no se pisa: queda al lado por si lo escribió a mano
            std::error_code e;
            fs::path roto = ruta_; roto += ".roto";
            fs::rename(ruta_, roto, e);
            std::fprintf(stderr, "horyzon: %s no es JSON válido; se guardó como %s\n", ruta_.c_str(), roto.c_str());
            propios_ = json::object();
        }
    }
    todos_ = fabrica_;
    todos_.merge_patch(propios_);
}

bool Ajustes::cambiar(const json &p) {
    if (!p.is_object()) return false;
    propios_.merge_patch(p);
    todos_ = fabrica_;
    todos_.merge_patch(propios_);
    return guardarArchivo(ruta_, propios_.dump(2) + "\n");
}

bool Ajustes::escribirNiri(const fs::path &destino, const fs::path &efectos) const {
    const json t = todos_.value("tema", json::object());
    // Solo colores #rrggbb: lo demás no entra en la configuración de niri.
    const auto color = [&](const char *k, const std::string &si) {
        const std::string c = t.value(k, si);
        return c.size() == 7 && c[0] == '#' && std::all_of(c.begin() + 1, c.end(), [](unsigned char x) { return std::isxdigit(x); }) ? c : si;
    };
    std::string s = "// Lo escribe Horyzon desde Ajustes. Lo que cambies acá se pierde.\nlayout { focus-ring { active-gradient from=\"" + color("acento", "#b48cff") + "\" to=\"" + color("segundo", "#5fd7c4") + "\" angle=45; }; }\n";
    const std::string e = todos_.value("efecto", "");
    if (!e.empty() && std::ranges::all_of(e, [](unsigned char c) { return std::isalpha(c); }) && fs::exists(efectos / (e + ".kdl"))) s += "include \"" + (efectos / (e + ".kdl")).string() + "\"\n";
    std::ifstream f(destino);
    if (std::string(std::istreambuf_iterator<char>(f), {}) == s) return true;
    return guardarArchivo(destino, s);
}
}
