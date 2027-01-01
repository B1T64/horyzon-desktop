// SPDX-License-Identifier: GPL-3.0-only
// De lo que cuenta Hyprland al idioma de niri, y de las órdenes de niri a las suyas.
#include "ventanas/compositor.hpp"
#include "ventanas/grupos.hpp"
#include <algorithm>
#include <cstdio>

namespace horyzon::hyprland {
std::string dir(Id v) { char b[32]; std::snprintf(b, sizeof b, "address:0x%llx", static_cast<unsigned long long>(v)); return b; }

namespace {
std::string comillas(const std::string &s) { std::string r = "'"; for (char c : s) if (c == '\'') r += "'\\''"; else r += c; return r + "'"; }
std::string lugarDe(const json &ref) { if (ref.contains("Index")) return std::to_string(ref["Index"].get<int>()); const Id e = ref.at("Id"); return e == idCajon ? "special:cajon" : std::to_string(static_cast<std::int64_t>(e)); }
}

std::vector<json> eventos(const json &ventanas, const json &escritorios, const json &monitores, const json &activa) {
    struct Monitor { std::string nombre; double x, y; json abierto; bool foco; };
    std::map<int, Monitor> ms;
    for (const auto &m : monitores)
        ms[m.at("id")] = {m.at("name"), m.value("x", 0.), m.value("y", 0.) + m.at("reserved").at(1).get<double>(), m.at("activeWorkspace").at("id"), m.value("focused", false)};
    const std::string foco = activa.is_object() ? activa.value("address", "") : "";
    json es = json::array(), vs = json::array();
    std::vector<json> orden(escritorios.begin(), escritorios.end());
    std::ranges::sort(orden, {}, [](const json &e) { return e.at("id").get<std::int64_t>(); });
    std::string salida;
    for (const auto &[k, m] : ms) if (m.foco || salida.empty()) salida = m.nombre;
    es.push_back({{"id", idCajon}, {"idx", 0}, {"name", Estado::cajon}, {"output", salida}, {"is_active", false}, {"is_focused", false}});
    for (const auto &e : orden) {
        const std::string n = e.at("name");
        if (n.starts_with("special")) continue;
        const auto *m = [&]() -> const Monitor * { for (const auto &[k, x] : ms) if (x.nombre == e.at("monitor").get<std::string>()) return &x; return nullptr; }();
        const bool activo = m && m->abierto == e.at("id");
        es.push_back({{"id", static_cast<Id>(e.at("id").get<std::int64_t>())}, {"idx", e.at("id")}, {"name", n == std::to_string(e.at("id").get<std::int64_t>()) ? json() : json(n)},
            {"output", e.at("monitor")}, {"is_active", activo}, {"is_focused", activo && m->foco}});
    }
    // La columna y la fila que se ven: sirven para saber en qué orden están.
    const auto lugar = [&](const json &v) {
        std::set<double> xs;
        int fila = 1;
        for (const auto &o : ventanas) {
            if (o.value("floating", false) || o.at("workspace").at("id") != v.at("workspace").at("id")) continue;
            if (o.at("at").at(0) < v.at("at").at(0)) xs.insert(o["at"][0].get<double>());
            else if (o.at("at").at(0) == v.at("at").at(0) && std::tuple(o["at"].at(1).get<double>(), o.at("address").get<std::string>()) < std::tuple(v.at("at").at(1).get<double>(), v.at("address").get<std::string>())) ++fila;
        }
        return json({int(xs.size()) + 1, fila});
    };
    for (const auto &v : ventanas) {
        if (!v.value("mapped", true)) continue;
        const auto i = ms.find(v.value("monitor", 0));
        const double x0 = i == ms.end() ? 0 : i->second.x, y0 = i == ms.end() ? 0 : i->second.y;
        const std::string d = v.at("address");
        const bool guardada = v.at("workspace").at("name").get<std::string>().starts_with("special"), flota = v.value("floating", false);
        vs.push_back({{"id", std::stoull(d, nullptr, 16)}, {"title", v.value("title", "")}, {"app_id", v.value("class", "")}, {"pid", v.value("pid", 0)},
            {"workspace_id", guardada ? idCajon : static_cast<Id>(v.at("workspace").at("id").get<std::int64_t>())}, {"is_focused", d == foco}, {"is_floating", flota}, {"is_urgent", v.value("urgent", false)},
            {"layout", {{"pos_in_scrolling_layout", flota ? json() : lugar(v)}, {"tile_pos_in_workspace_view", {v.at("at").at(0).get<double>() - x0, v.at("at").at(1).get<double>() - y0}}, {"window_size", v.at("size")}}}});
    }
    return {{{"WorkspacesChanged", {{"workspaces", es}}}}, {{"WindowsChanged", {{"windows", vs}}}}};
}

std::vector<std::string> Traductor::ordenes(const json &o) {
    if (!o.is_object() || !o.contains("Action")) return {};
    const std::string &a = o["Action"].begin().key();
    const json &d = o["Action"].begin().value();
    const auto px = [](double v) { return std::to_string(static_cast<long>(v)); };
    const auto v = [&](const char *k = "id") { return dir(d.at(k).get<Id>()); };
    if (a == "FocusWindow") return {"dispatch focuswindow " + v()};
    if (a == "CloseWindow") return {"dispatch closewindow " + v()};
    if (a == "MoveWindowToFloating") return {"dispatch setfloating " + v()};
    if (a == "ToggleWindowFloating") return {"dispatch togglefloating " + v()};
    if (a == "ToggleWindowZoom" && d.at("id").is_null()) return {"dispatch fullscreen 1"}; // acercarse: la agranda y al repetir vuelve a su lugar
    if (a == "MaximizeWindowToEdges" || a == "ToggleWindowZoom") return {"dispatch focuswindow " + v(), "dispatch fullscreen 1"};
    if (a == "FullscreenWindow") return {"dispatch focuswindow " + v(), "dispatch fullscreen 0"};
    if (a == "MoveWindowToWorkspace") return {std::string("dispatch movetoworkspace") + (d.at("focus") ? " " : "silent ") + lugarDe(d.at("reference")) + "," + v("window_id")};
    if ((a == "SetWindowWidth" || a == "SetWindowHeight") && !d.at("change").contains("SetFixed")) return {}; // las proporciones son de las columnas de niri
    if (a == "SetWindowWidth") { ancho[d.at("id")] = d.at("change").at("SetFixed"); return {}; }
    if (a == "SetWindowHeight") return {"dispatch resizewindowpixel exact " + std::to_string(ancho[d.at("id")]) + " " + std::to_string(d.at("change").at("SetFixed").get<int>()) + "," + v()};
    if (a == "MoveFloatingWindow") return {"dispatch movewindowpixel exact " + px(x + d.at("x").at("SetFixed").get<double>()) + " " + px(y + d.at("y").at("SetFixed").get<double>()) + "," + v()};
    if (a == "FocusWorkspace") return {"dispatch workspace " + lugarDe(d.at("reference"))};
    if (a == "FocusColumnLeft") return {"dispatch movefocus l"};
    if (a == "FocusColumnRight") return {"dispatch movefocus r"};
    if (a == "PowerOffMonitors") return {"dispatch dpms off"};
    if (a == "Quit") return {"dispatch exit"};
    if (a == "Spawn") { std::string c = "dispatch exec"; for (const std::string p : d.at("command")) c += " " + comillas(p); return {c}; }
    return {};
}

std::vector<double> partes(const std::string &forma, int ventanas) {
    const auto cs = Grupos::columnas(forma.empty() ? "grilla" : forma, ventanas);
    if (forma == "principal" && cs.size() == 2) return {.6, .4};
    return std::vector(cs.size(), 1. / double(std::max<size_t>(1, cs.size())));
}

// Hyprland guarda las ventanas en un árbol que parte siempre en dos. Se sueltan todas menos la primera y vuelven a entrar de a
// una, diciendo de qué lado de cuál y con qué parte: así sale cualquier cuadrícula exacta.
std::vector<std::string> Reparto::ordenes() const {
    std::vector<std::string> r;
    const auto hacer = [&](std::string que) { r.push_back("dispatch " + std::move(que)); };
    const auto sumar = [&](Id antes, Id nueva, const char *lado, double parte) {
        hacer("focuswindow " + dir(antes));
        hacer(std::string("layoutmsg preselect ") + lado);
        hacer("settiled " + dir(nueva));
        hacer("focuswindow " + dir(antes));
        char b[48];
        std::snprintf(b, sizeof b, "splitratio exact %.4f", std::clamp(2 * parte, .1, 1.9)); // para Hyprland, 1 es la mitad
        hacer(b);
    };
    if (junta) { hacer("focuswindow " + dir(junta)); hacer("togglegroup"); }
    if (ventanas.size() > 1) {
        for (size_t i = 1; i < ventanas.size(); ++i) hacer("setfloating " + dir(ventanas[i]));
        if (forma == "pestanas") {
            hacer("focuswindow " + dir(ventanas[0]));
            hacer("togglegroup");
            for (size_t i = 1; i < ventanas.size(); ++i) { sumar(ventanas[0], ventanas[i], "r", .5); hacer("focuswindow " + dir(ventanas[i])); hacer("moveintogroup l"); }
        } else if (forma == "espiral") {
            for (size_t i = 1; i < ventanas.size(); ++i) sumar(ventanas[i - 1], ventanas[i], i % 2 ? "r" : "d", .5);
        } else {
            const auto cs = Grupos::columnas(forma.empty() ? "grilla" : forma, int(ventanas.size()));
            const auto ps = partes.size() == cs.size() ? partes : hyprland::partes(forma, int(ventanas.size()));
            // Primero la de arriba de cada columna, y después lo que va abajo de cada una.
            double queda = 1;
            size_t cabeza = 0;
            for (size_t c = 0; c + 1 < cs.size(); cabeza += size_t(cs[c]), queda -= ps[c], ++c) sumar(ventanas[cabeza], ventanas[cabeza + size_t(cs[c])], "r", ps[c] / queda);
            cabeza = 0;
            for (const int k : cs) {
                for (int f = 1; f < k; ++f) sumar(ventanas[cabeza + size_t(f) - 1], ventanas[cabeza + size_t(f)], "d", 1. / (k - f + 1));
                cabeza += size_t(k);
            }
        }
    }
    if (!r.empty() && foco) hacer("focuswindow " + dir(foco));
    return r;
}
}
