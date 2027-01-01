// SPDX-License-Identifier: GPL-3.0-only
// Protocolo: niri-ipc (GPL-3.0). IDEA de esconder el dock si algo lo tapa: dash-to-dock, intellihide.js (GPL-2.0-or-later).
// MEJORADO: se calcula una vez por tanda de eventos, sin la espera de 100 ms del original.
#include "ventanas/estado.hpp"
#include <algorithm>
#include <cmath>

namespace horyzon {
namespace {
std::string texto(const json &j, const char *k) { const auto i = j.find(k); return i != j.end() && i->is_string() ? i->get<std::string>() : ""; }
std::optional<Id> numero(const json &j, const char *k) { const auto i = j.find(k); return i != j.end() && i->is_number_integer() ? std::optional(i->get<Id>()) : std::nullopt; }

void lugar(Ventana &v, const json &l) {
    const auto &p = l.at("pos_in_scrolling_layout"), &q = l.at("tile_pos_in_workspace_view"), &t = l.at("window_size");
    v.columna = p.is_array() ? p.at(0).get<int>() : 0;
    v.fila = p.is_array() ? p.at(1).get<int>() : 0;
    v.x = q.is_array() ? q.at(0).get<double>() : 0;
    v.y = q.is_array() ? q.at(1).get<double>() : 0;
    v.ancho = t.at(0); v.alto = t.at(1);
}
Ventana ventana(const json &j) {
    Ventana v;
    v.id = j.at("id"); v.escritorio = numero(j, "workspace_id").value_or(0);
    v.proceso = j.contains("pid") && j["pid"].is_number_integer() ? j["pid"].get<int>() : 0; v.app = texto(j, "app_id"); v.titulo = texto(j, "title");
    v.foco = j.value("is_focused", false); v.flotante = j.value("is_floating", false); v.urgente = j.value("is_urgent", false);
    lugar(v, j.at("layout"));
    return v;
}
}

bool Estado::leer(const json &ev) {
    if (!ev.is_object() || ev.empty()) return false;
    const std::string &t = ev.begin().key();
    const json &d = ev.begin().value();
    const auto foco = [&](std::optional<Id> id) { for (auto &[k, v] : ventanas) v.foco = id && k == *id; };
    if (t == "WindowsChanged") {
        ventanas.clear();
        for (const auto &j : d.at("windows")) { auto v = ventana(j); ventanas[v.id] = std::move(v); }
    } else if (t == "WindowOpenedOrChanged") {
        auto v = ventana(d.at("window"));
        if (v.foco) foco(v.id);
        ventanas[v.id] = std::move(v);
    } else if (t == "WindowClosed") ventanas.erase(d.at("id").get<Id>());
    else if (t == "WindowFocusChanged") foco(numero(d, "id"));
    else if (t == "WindowUrgencyChanged") { if (auto i = ventanas.find(d.at("id")); i != ventanas.end()) i->second.urgente = d.at("urgent"); }
    else if (t == "WindowLayoutsChanged") {
        for (const auto &c : d.at("changes")) if (auto i = ventanas.find(c.at(0)); i != ventanas.end()) lugar(i->second, c.at(1));
    } else if (t == "WorkspacesChanged") {
        escritorios.clear();
        for (const auto &j : d.at("workspaces")) {
            Escritorio e{j.at("id"), j.at("idx"), texto(j, "name"), texto(j, "output"), j.at("is_active"), j.at("is_focused"), j.value("is_urgent", false), numero(j, "active_window_id")};
            escritorios[e.id] = std::move(e);
        }
    } else if (t == "WorkspaceActivated") {
        const auto i = escritorios.find(d.at("id"));
        if (i == escritorios.end()) return false;
        const bool f = d.at("focused");
        for (auto &[k, e] : escritorios) {
            if (e.salida == i->second.salida) e.activo = k == i->first;
            if (f) e.foco = k == i->first;
        }
    } else if (t == "WorkspaceActiveWindowChanged") { if (auto i = escritorios.find(d.at("workspace_id")); i != escritorios.end()) i->second.ventana = numero(d, "active_window_id"); return false; }
    else if (t == "WorkspaceUrgencyChanged") { if (auto i = escritorios.find(d.at("id")); i != escritorios.end()) i->second.urgente = d.at("urgent"); }
    else if (t == "OverviewOpenedOrClosed") vista = d.at("is_open");
    else if (t == "CastsChanged") { capturas.clear(); for (const auto &c : d.at("casts")) capturas[c.at("stream_id")] = c.value("is_active", false); }
    else if (t == "CastStartedOrChanged") capturas[d.at("cast").at("stream_id")] = d.at("cast").value("is_active", false);
    else if (t == "CastStopped") capturas.erase(d.at("stream_id").get<Id>());
    else return false;
    return true;
}

const Escritorio *Estado::enfocado() const { for (const auto &[k, e] : escritorios) if (e.foco) return &e; return nullptr; }
const Escritorio *Estado::porNombre(std::string_view n) const { for (const auto &[k, e] : escritorios) if (e.nombre == n) return &e; return nullptr; }
const Ventana *Estado::ventanaEnfocada() const { for (const auto &[k, v] : ventanas) if (v.foco) return &v; return nullptr; }
bool Estado::escondida(const Ventana &v) const { const auto i = escritorios.find(v.escritorio); return i != escritorios.end() && i->second.nombre == cajon; }
bool Estado::cubre(const Ventana &v) const { return v.ancho >= anchoPantalla - .5 && v.alto >= altoPantalla - .5; }
bool Estado::pantallaCompleta() const { const auto *v = ventanaEnfocada(); return v && cubre(*v); }
bool Estado::tapaDock(const Escritorio &e) const {
    if (vista) return false;
    const double x1 = (anchoPantalla - anchoDock) / 2, x2 = x1 + anchoDock, y1 = altoPantalla - altoDock;
    for (const auto &[k, v] : ventanas)
        if (v.escritorio == e.id && (!v.flotante || (v.x < x2 && v.x + v.ancho > x1 && v.y + v.alto > y1))) return true;
    return false;
}

json Estado::resumen() const {
    json vs = json::array(), es = json::array();
    std::map<Id, int> cuantas;
    for (const auto &[k, v] : ventanas) {
        ++cuantas[v.escritorio];
        vs.push_back({{"id", v.id}, {"app", v.app}, {"titulo", v.titulo}, {"escritorio", v.escritorio}, {"foco", v.foco}, {"urgente", v.urgente},
            {"flotante", v.flotante}, {"escondida", escondida(v)}, {"orden", std::int64_t{v.columna} * 100 + v.fila}});
    }
    std::vector<const Escritorio *> orden;
    for (const auto &[k, e] : escritorios) if (e.nombre != cajon) orden.push_back(&e);
    std::ranges::sort(orden, [](auto *a, auto *b) { return a->salida != b->salida ? a->salida < b->salida : a->indice < b->indice; });
    for (const auto *e : orden)
        es.push_back({{"id", e->id}, {"nombre", e->nombre}, {"salida", e->salida}, {"activo", e->activo}, {"foco", e->foco}, {"urgente", e->urgente}, {"ventanas", cuantas[e->id]}, {"tapaDock", e->activo && tapaDock(*e)}});
    const auto *f = ventanaEnfocada();
    return {{"tipo", "estado"}, {"ventanas", vs}, {"escritorios", es}, {"vista", vista}, {"tapaDock", tapaDock()}, {"completa", pantallaCompleta()}, {"miran", std::ranges::any_of(capturas, [](const auto &c) { return c.second; })},
        {"foco", f && !escondida(*f) ? json(f->id) : json()}};
}

namespace ordenes {
json accion(std::string_view n, json d) { return {{"Action", {{std::string(n), std::move(d)}}}}; }
json enfocar(Id v) { return accion("FocusWindow", {{"id", v}}); }
json cerrar(Id v) { return accion("CloseWindow", {{"id", v}}); }
json mover(Id v, Id e, bool s) { return accion("MoveWindowToWorkspace", {{"window_id", v}, {"reference", {{"Id", e}}}, {"focus", s}}); }
json posicion(Id v, double x, double y) { return accion("MoveFloatingWindow", {{"id", v}, {"x", {{"SetFixed", x}}}, {"y", {{"SetFixed", y}}}}); }
json tamano(Id v, double a, double h) { return json::array({accion("SetWindowWidth", {{"id", v}, {"change", {{"SetFixed", int(a)}}}}), accion("SetWindowHeight", {{"id", v}, {"change", {{"SetFixed", int(h)}}}})}); }
json lanzar(const std::vector<std::string> &c) { return accion("Spawn", {{"command", c}}); }
}
}
