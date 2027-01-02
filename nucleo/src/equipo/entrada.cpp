// SPDX-License-Identifier: GPL-3.0-only
#include "equipo/entrada.hpp"
#include "base/archivos.hpp"
#include "base/texto.hpp"
#include <algorithm>
#include <format>
#include <fstream>
#include <libintl.h>
#include <ranges>
#include <sstream>
#include <string_view>
#include <vector>

namespace horyzon {
using nlohmann::json;
namespace fs = std::filesystem;
namespace {
constexpr std::size_t letrasClave = 32; // las del sistema no pasan de veinte
constexpr std::size_t aLaVista = 8;     // los que se muestran: si hay más, se sigue escribiendo

// "latam", "us", "deadtilde": lo que puede nombrar un teclado. Vacío también vale en la variante.
bool clave(const std::string &s) { return s.size() <= letrasClave && std::ranges::all_of(s, [](char c) { return (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || (c >= '0' && c <= '9') || c == '_' || c == '-'; }); }
bool prendido(const json &o, const char *k, bool siNo = false) { const auto i = o.find(k); return i != o.end() && i->is_boolean() ? i->get<bool>() : siNo; }
std::string velocidad(const json &o) {
    const auto v = o.find("velocidad");
    return v != o.end() && v->is_number() && v->get<double>() >= -1 && v->get<double>() <= 1 ? std::format("accel-speed {:.2f}; ", v->get<double>()) : "";
}

std::string mouseNiri(const json &m) {
    std::string s = velocidad(m);
    if (const auto a = m.find("aceleracion"); a != m.end() && a->is_boolean()) s += std::format("accel-profile \"{}\"; ", a->get<bool>() ? "adaptive" : "flat");
    if (prendido(m, "ruedaAlReves")) s += "natural-scroll; ";
    if (prendido(m, "zurdo")) s += "left-handed; ";
    return std::format("mouse {{ {}}}; ", s);
}
std::string tactilNiri(const json &t) { // lo que no se eligió queda como en niri/horyzon.kdl: esta sección la tapa entera
    std::string s = velocidad(t);
    if (prendido(t, "tocar", true)) s += "tap; ";
    if (prendido(t, "ruedaAlReves", true)) s += "natural-scroll; ";
    if (prendido(t, "quietoAlEscribir", true)) s += "dwt; ";
    return std::format("touchpad {{ {}}}; ", s);
}
std::string tecladoNiri(const json &t) {
    const auto i = t.find("idioma"), v = t.find("variante");
    if (i == t.end() || !i->is_string()) return "";
    const std::string idioma = *i, variante = v != t.end() && v->is_string() ? v->get<std::string>() : "";
    if (idioma.empty() || !clave(idioma) || !clave(variante)) return "";
    return std::format("keyboard {{ xkb {{ layout \"{}\"; {}}}; }}; ", idioma, variante.empty() ? "" : std::format("variant \"{}\"; ", variante));
}
}

std::string entradaNiri(const json &mouse, const json &teclado, const json &tactil) {
    std::string s;
    if (mouse.is_object() && !mouse.empty()) s += mouseNiri(mouse);
    if (tactil.is_object() && !tactil.empty()) s += tactilNiri(tactil);
    if (teclado.is_object()) s += tecladoNiri(teclado);
    return s.empty() ? "" : std::format("input {{ {}}}\n", s);
}

bool hayTactil(const fs::path &aparatos) {
    std::error_code e;
    for (const auto &a : fs::directory_iterator(aparatos, e))
        if (a.path().filename().string().starts_with("c13:")) // los de entrada
            if (const auto t = leerArchivo(a.path()); t && t->contains("ID_INPUT_TOUCHPAD=1")) return true;
    return false;
}

std::string nombreTeclado(const std::string &enIngles) {
    if (enIngles.empty()) return ""; // gettext contestaría los datos del traductor
    constexpr const char *catalogo = "xkeyboard-config";
    bind_textdomain_codeset(catalogo, "UTF-8"); // si no, "Alem?n": el motor no pone la región para las letras
    return dgettext(catalogo, enIngles.c_str());
}

// Los renglones son "  latam   Spanish (Latin American)" y, entre las variantes, "  deadtilde   latam: Spanish (Latin American, dead tilde)".
json teclados(const std::string &palabras, const std::filesystem::path &lista) {
    std::vector<std::string> buscadas;
    { std::istringstream p(normalizar(palabras)); for (std::string x; p >> x;) buscadas.push_back(x); }
    json r = json::array();
    if (buscadas.empty()) return r;
    std::ifstream f(lista);
    std::string parte;
    for (std::string l; r.size() < aLaVista && std::getline(f, l);) {
        if (l.starts_with("! ")) { parte = l.substr(2); continue; }
        const bool variante = parte == "variant";
        if (!variante && parte != "layout") continue;
        std::istringstream d(l);
        std::string id, de, nombre;
        d >> id;
        if (variante) { d >> de; if (!de.ends_with(':')) continue; de.pop_back(); }
        std::getline(d >> std::ws, nombre);
        if (id == "custom" || nombre.empty()) continue;
        const std::string suyo = nombreTeclado(nombre), todo = normalizar(std::format("{} {} {} {}", suyo, nombre, id, de));
        if (std::ranges::all_of(buscadas, [&](const std::string &b) { return todo.contains(b); })) r.push_back({{"idioma", variante ? de : id}, {"variante", variante ? id : ""}, {"nombre", suyo}});
    }
    return r;
}
}
