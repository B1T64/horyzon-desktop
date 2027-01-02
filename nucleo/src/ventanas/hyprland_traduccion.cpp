// SPDX-License-Identifier: GPL-3.0-only
// De lo que cuenta Hyprland al idioma de niri, y de las órdenes de niri a las suyas.
#include "ventanas/compositor.hpp"
#include "ventanas/grupos.hpp"
#include <algorithm>
#include <cstdio>
#include <unordered_map>

namespace horyzon::hyprland {
std::string dir(Id v) { char b[32]; std::snprintf(b, sizeof b, "address:0x%llx", static_cast<unsigned long long>(v)); return b; }

namespace {
std::string comillas(const std::string &s) { std::string r = "'"; for (char c : s) if (c == '\'') r += "'\\''"; else r += c; return r + "'"; }
std::string lugarDe(const json &ref) { if (ref.contains("Index")) return std::to_string(ref["Index"].get<int>()); const Id e = ref.at("Id"); return e == idCajon ? "special:cajon" : std::to_string(static_cast<std::int64_t>(e)); }

struct Monitor { std::string nombre; double x = 0, y = 0; json abierto; bool foco = false; };
using Monitores = std::map<int, Monitor>;
Monitores leerMonitores(const json &monitores) {
    Monitores ms;
    for (const auto &m : monitores)
        ms[m.at("id")] = {m.at("name"), m.value("x", 0.), m.value("y", 0.) + m.at("reserved").at(1).get<double>(), m.at("activeWorkspace").at("id"), m.value("focused", false)};
    return ms;
}

json espacio(const json &e, const Monitores &ms) {
    const auto m = std::ranges::find_if(ms, [&](const auto &x) { return x.second.nombre == e.at("monitor").template get<std::string>(); });
    const bool activo = m != ms.end() && m->second.abierto == e.at("id");
    const auto id = e.at("id").get<std::int64_t>();
    const std::string nombre = e.at("name");
    return {{"id", static_cast<Id>(id)}, {"idx", e.at("id")}, {"name", nombre == std::to_string(id) ? json() : json(nombre)},
        {"output", e.at("monitor")}, {"is_active", activo}, {"is_focused", activo && m->second.foco}};
}
json espacios(const json &escritorios, const Monitores &ms) {
    std::vector<json> orden(escritorios.begin(), escritorios.end());
    std::ranges::sort(orden, {}, [](const json &e) { return e.at("id").get<std::int64_t>(); });
    std::string salida;
    for (const auto &[k, m] : ms) if (m.foco || salida.empty()) salida = m.nombre;
    json es = json::array();
    es.push_back({{"id", idCajon}, {"idx", 0}, {"name", Estado::cajon}, {"output", salida}, {"is_active", false}, {"is_focused", false}});
    for (const auto &e : orden) if (!e.at("name").get<std::string>().starts_with("special")) es.push_back(espacio(e, ms));
    return es;
}

// La columna y la fila que se ven: sirven para saber en qué orden están.
json lugar(const json &v, const json &ventanas) {
    std::set<double> xs;
    int fila = 1;
    for (const auto &o : ventanas) {
        if (o.value("floating", false) || o.at("workspace").at("id") != v.at("workspace").at("id")) continue;
        if (o.at("at").at(0) < v.at("at").at(0)) xs.insert(o["at"][0].get<double>());
        else if (o.at("at").at(0) == v.at("at").at(0) && std::tuple(o["at"].at(1).get<double>(), o.at("address").get<std::string>()) < std::tuple(v.at("at").at(1).get<double>(), v.at("address").get<std::string>())) ++fila;
    }
    return json({int(xs.size()) + 1, fila});
}
json ventana(const json &v, const json &ventanas, const Monitores &ms, const std::string &foco) {
    const auto i = ms.find(v.value("monitor", 0));
    const double x0 = i == ms.end() ? 0 : i->second.x, y0 = i == ms.end() ? 0 : i->second.y;
    const std::string d = v.at("address");
    const bool guardada = v.at("workspace").at("name").get<std::string>().starts_with("special"), flota = v.value("floating", false);
    return {{"id", std::stoull(d, nullptr, hexadecimal)}, {"title", v.value("title", "")}, {"app_id", v.value("class", "")}, {"pid", v.value("pid", 0)},
        {"workspace_id", guardada ? idCajon : static_cast<Id>(v.at("workspace").at("id").get<std::int64_t>())}, {"is_focused", d == foco}, {"is_floating", flota}, {"is_urgent", v.value("urgent", false)},
        {"layout", {{"pos_in_scrolling_layout", flota ? json() : lugar(v, ventanas)}, {"tile_pos_in_workspace_view", {v.at("at").at(0).get<double>() - x0, v.at("at").at(1).get<double>() - y0}}, {"window_size", v.at("size")}}}};
}
}

std::vector<json> eventos(const json &ventanas, const json &escritorios, const json &monitores, const json &activa) {
    const Monitores ms = leerMonitores(monitores);
    const std::string foco = activa.is_object() ? activa.value("address", "") : "";
    const json es = espacios(escritorios, ms);
    json vs = json::array();
    for (const auto &v : ventanas) if (v.value("mapped", true)) vs.push_back(ventana(v, ventanas, ms, foco));
    return {{{"WorkspacesChanged", {{"workspaces", es}}}}, {{"WindowsChanged", {{"windows", vs}}}}};
}

namespace {
using Ordenes = std::vector<std::string>;
using Traducir = std::function<Ordenes(Traductor &, const json &)>;
std::string cual(const json &d, const char *k = "id") { return dir(d.at(k).get<Id>()); }
std::string px(double v) { return std::to_string(static_cast<long>(v)); }
Traducir fija(const char *que) { return [que](Traductor &, const json &) { return Ordenes{std::string("dispatch ") + que}; }; }
Traducir sobre(const char *que) { return [que](Traductor &, const json &d) { return Ordenes{std::string("dispatch ") + que + " " + cual(d)}; }; } // sobre una ventana
Traducir enfocada(const char *que) { return [que](Traductor &, const json &d) { return Ordenes{"dispatch focuswindow " + cual(d), std::string("dispatch ") + que}; }; } // las que Hyprland solo le hace a la que tiene el foco

Ordenes acercar(Traductor &t, const json &d) { // la agranda y al repetir vuelve a su lugar
    static const Traducir esa = enfocada("fullscreen 1");
    return d.at("id").is_null() ? Ordenes{"dispatch fullscreen 1"} : esa(t, d);
}
Ordenes llevar(Traductor &, const json &d) {
    return {std::string("dispatch movetoworkspace") + (d.at("focus") ? " " : "silent ") + lugarDe(d.at("reference")) + "," + cual(d, "window_id")};
}
// Las proporciones son de las columnas de niri: esas no se traducen.
Ordenes ancho(Traductor &t, const json &d) {
    if (d.at("change").contains("SetFixed")) t.ancho[d.at("id")] = d.at("change").at("SetFixed");
    return {}; // se manda junto con el alto
}
Ordenes alto(Traductor &t, const json &d) {
    if (!d.at("change").contains("SetFixed")) return {};
    return {"dispatch resizewindowpixel exact " + std::to_string(t.ancho[d.at("id")]) + " " + std::to_string(d.at("change").at("SetFixed").get<int>()) + "," + cual(d)};
}
Ordenes mover(Traductor &t, const json &d) {
    return {"dispatch movewindowpixel exact " + px(t.x + d.at("x").at("SetFixed").get<double>()) + " " + px(t.y + d.at("y").at("SetFixed").get<double>()) + "," + cual(d)};
}
Ordenes lanzar(Traductor &, const json &d) {
    std::string c = "dispatch exec";
    for (const std::string p : d.at("command")) c += " " + comillas(p);
    return {c};
}
}

Ordenes Traductor::ordenes(const json &o) {
    static const std::unordered_map<std::string, Traducir> todas{
        {"FocusWindow", sobre("focuswindow")}, {"CloseWindow", sobre("closewindow")}, {"MoveWindowToFloating", sobre("setfloating")}, {"ToggleWindowFloating", sobre("togglefloating")},
        {"MaximizeWindowToEdges", enfocada("fullscreen 1")}, {"FullscreenWindow", enfocada("fullscreen 0")}, {"ToggleWindowZoom", acercar},
        {"MoveWindowToWorkspace", llevar}, {"SetWindowWidth", hyprland::ancho}, {"SetWindowHeight", alto}, {"MoveFloatingWindow", mover},
        {"FocusWorkspace", [](Traductor &, const json &d) { return Ordenes{"dispatch workspace " + lugarDe(d.at("reference"))}; }},
        {"FocusColumnLeft", fija("movefocus l")}, {"FocusColumnRight", fija("movefocus r")},
        {"PowerOffMonitors", fija("dpms off")}, {"Quit", fija("exit")}, {"Spawn", lanzar}};
    if (!o.is_object() || !o.contains("Action")) return {};
    const auto a = o["Action"].begin();
    const auto i = todas.find(a.key());
    return i == todas.end() ? Ordenes{} : i->second(*this, a.value());
}

std::vector<double> partes(const std::string &forma, int ventanas) {
    const auto cs = Grupos::columnas(forma.empty() ? "grilla" : forma, ventanas);
    if (forma == "principal" && cs.size() == 2) return {Grupos::grande, 1 - Grupos::grande};
    return std::vector(cs.size(), 1. / double(std::max<size_t>(1, cs.size())));
}

namespace {
void hacer(Ordenes &r, std::string que) { r.push_back("dispatch " + std::move(que)); }
void hacer(Ordenes &r, const char *que, Id v) { hacer(r, que + (' ' + dir(v))); }
constexpr double minimo = .1, maximo = 1.9; // los límites de "splitratio" en Hyprland; 1 es la mitad
// Mete una ventana de ese lado de otra; parte es cuánto se queda la que estaba.
void sumar(Ordenes &r, Id antes, Id nueva, const char *lado, double parte) {
    hacer(r, "focuswindow", antes);
    hacer(r, std::string("layoutmsg preselect ") + lado);
    hacer(r, "settiled", nueva);
    hacer(r, "focuswindow", antes);
    char b[48];
    std::snprintf(b, sizeof b, "splitratio exact %.4f", std::clamp(2 * parte, minimo, maximo));
    hacer(r, b);
}
void enPestanas(Ordenes &r, const std::vector<Id> &vs) {
    hacer(r, "focuswindow", vs[0]);
    hacer(r, "togglegroup");
    for (size_t i = 1; i < vs.size(); ++i) { sumar(r, vs[0], vs[i], "r", .5); hacer(r, "focuswindow", vs[i]); hacer(r, "moveintogroup l"); }
}
void enColumnas(Ordenes &r, const std::vector<Id> &vs, const std::vector<int> &cs, const std::vector<double> &ps) {
    // Primero la de arriba de cada columna, y después lo que va abajo de cada una.
    double queda = 1;
    size_t cabeza = 0;
    for (size_t c = 0; c + 1 < cs.size(); cabeza += size_t(cs[c]), queda -= ps[c], ++c) sumar(r, vs[cabeza], vs[cabeza + size_t(cs[c])], "r", ps[c] / queda);
    cabeza = 0;
    for (const int k : cs) {
        for (int f = 1; f < k; ++f) sumar(r, vs[cabeza + size_t(f) - 1], vs[cabeza + size_t(f)], "d", 1. / (k - f + 1));
        cabeza += size_t(k);
    }
}
}

// Hyprland guarda las ventanas en un árbol que parte siempre en dos. Se sueltan todas menos la primera y vuelven a entrar de a
// una, diciendo de qué lado de cuál y con qué parte: así sale cualquier cuadrícula exacta.
Ordenes Reparto::ordenes() const {
    Ordenes r;
    const int n = int(ventanas.size());
    if (junta) { hacer(r, "focuswindow", junta); hacer(r, "togglegroup"); }
    for (size_t i = 1; i < ventanas.size(); ++i) hacer(r, "setfloating", ventanas[i]);
    if (n > 1 && forma == "pestanas") enPestanas(r, ventanas);
    else if (forma == "espiral") for (size_t i = 1; i < ventanas.size(); ++i) sumar(r, ventanas[i - 1], ventanas[i], i % 2 ? "r" : "d", .5);
    else if (n > 1) {
        const auto cs = Grupos::columnas(forma.empty() ? "grilla" : forma, n);
        enColumnas(r, ventanas, cs, partes.size() == cs.size() ? partes : hyprland::partes(forma, n));
    }
    if (!r.empty() && foco) hacer(r, "focuswindow", foco);
    return r;
}
}
