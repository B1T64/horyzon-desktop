// SPDX-License-Identifier: GPL-3.0-only
#include "ajustes.hpp"
#include "base/archivos.hpp"
#include "equipo/aparatos.hpp"
#include "equipo/entrada.hpp"
#include <algorithm>
#include <cstdio>

namespace horyzon {
namespace fs = std::filesystem;
using nlohmann::json;

namespace {
// Lo que el usuario puso con otra forma que lo de fábrica (un número donde va una lista) se saltea: un solo valor
// mal escrito dejaba al motor cayéndose en cada arranque.
bool mismaForma(const json &a, const json &b) { return a.type() == b.type() || (a.is_number() && b.is_number()); }
json conForma(const json &fabrica, const json &propio, const std::string &donde = "") {
    json r = propio;
    if (r.is_object()) {
        for (auto i = r.begin(); i != r.end();) {
            const auto f = fabrica.find(i.key());
            if (f == fabrica.end() || i->is_null()) { ++i; continue; }
            if (!mismaForma(*f, *i)) { std::fprintf(stderr, "horyzon: salteo el ajuste %s%s: no es del tipo que va\n", donde.c_str(), i.key().c_str()); i = r.erase(i); continue; }
            *i = conForma(*f, *i, donde + i.key() + "."); ++i;
        }
    } else if (r.is_array() && !fabrica.empty() && std::ranges::all_of(fabrica, [&](const json &x) { return mismaForma(x, fabrica[0]); }))
        r.erase(std::remove_if(r.begin(), r.end(), [&](const json &x) { return !mismaForma(x, fabrica[0]); }), r.end());
    return r;
}
}

Ajustes::Ajustes(json fabrica, fs::path propio) : fabrica_(std::move(fabrica)), ruta_(std::move(propio)) { leerPropios(); juntar(); }

void Ajustes::leerPropios() {
    std::error_code e;
    fs::path anterior = ruta_, roto = ruta_; anterior += ".anterior"; roto += ".roto";
    const auto entender = [&](const std::optional<std::string> &t) { propios_ = t ? json::parse(*t, nullptr, false, true) : json(); return propios_.is_object(); };
    const auto t = leerArchivo(ruta_);
    if (!t && fs::exists(ruta_, e)) { // está, y no se puede leer: no se pisa
        intocable_ = true;
        mal_ = "No los pude leer, y no los toco: " + ruta_.string();
    }
    if (entender(t)) { if (t && t != leerArchivo(anterior)) guardarArchivo(anterior, *t); }
    else if (t || intocable_) {
        if (t) { // queda al lado, por si lo escribió a mano
            fs::rename(ruta_, roto, e);
            mal_ = "No se entendían. Los guardé en " + roto.string();
        }
        if (entender(leerArchivo(anterior))) mal_ += ". Sigo con los últimos que anduvieron";
        std::fprintf(stderr, "horyzon: ajustes: %s\n", mal_.c_str());
    }
    if (!propios_.is_object()) propios_ = json::object();
}

void Ajustes::juntar() {
    todos_ = fabrica_;
    todos_.merge_patch(conForma(fabrica_, propios_));
}

bool Ajustes::cambiar(const json &p) {
    if (!p.is_object()) return false;
    json q = propios_;
    q.merge_patch(p);
    return reemplazar(std::move(q));
}
bool Ajustes::reemplazar(json p) {
    propios_ = std::move(p);
    juntar();
    return !intocable_ && guardarArchivo(ruta_, propios_.dump(2) + "\n");
}

bool Ajustes::escribirNiri(const fs::path &destino, const fs::path &efectos) const {
    const json t = todos_.value("tema", json::object());
    constexpr std::string_view molde = "#rrggbb"; // lo demás no entra en la configuración de niri
    const auto color = [&](const char *k, const std::string &si) {
        const std::string c = t.value(k, si);
        return c.size() == molde.size() && c[0] == molde[0] && std::all_of(c.begin() + 1, c.end(), [](unsigned char x) { return std::isxdigit(x); }) ? c : si;
    };
    std::string s = "// Lo escribe Horyzon desde Ajustes. Lo que cambies acá se pierde.\nlayout { focus-ring { active-gradient from=\"" + color("acento", "#b48cff") + "\" to=\"" + color("segundo", "#5fd7c4") + "\" angle=45; }; }\n";
    const std::string e = todos_.value("efecto", "");
    if (!e.empty() && std::ranges::all_of(e, [](unsigned char c) { return std::isalpha(c); }) && fs::exists(efectos / (e + ".kdl"))) s += "include \"" + (efectos / (e + ".kdl")).string() + "\"\n";
    s += pantallasNiri(todos_.value("pantallas", json::object())); // va antes que pc.kdl: de un mismo monitor, niri usa lo primero que lee
    return leerArchivo(destino) == s || guardarArchivo(destino, s);
}
bool Ajustes::escribirEntrada(const fs::path &destino) const {
    const std::string s = "// Lo escribe Horyzon desde Ajustes: mouse, panel táctil y teclado. Lo que cambies acá se pierde.\n" + entradaNiri(todos_.value("mouse", json()), todos_.value("teclado", json()), todos_.value("tactil", json()));
    return leerArchivo(destino) == s || guardarArchivo(destino, s);
}
}
