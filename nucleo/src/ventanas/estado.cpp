// SPDX-License-Identifier: GPL-3.0-only
// Protocolo: niri-ipc (GPL-3.0). IDEA de esconder el dock si algo lo tapa: dash-to-dock, intellihide.js (GPL-2.0-or-later).
// MEJORADO: se calcula una vez por tanda de eventos, sin la espera de 100 ms del original.
#include "ventanas/estado.hpp"
#include <algorithm>
#include <cmath>
#include <unordered_map>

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
    const auto c = l.find("pos_in_canvas"); // como los de abajo de "canvas", lo agrega nuestro niri
    v.lugar = c != l.end() && c->is_array() ? std::optional(Punto{c->at(0), c->at(1)}) : std::nullopt;
}
Ventana ventana(const json &j) {
    Ventana v;
    v.id = j.at("id"); v.escritorio = numero(j, "workspace_id").value_or(0);
    v.proceso = j.contains("pid") && j["pid"].is_number_integer() ? j["pid"].get<int>() : 0; v.app = texto(j, "app_id"); v.titulo = texto(j, "title");
    v.foco = j.value("is_focused", false); v.flotante = j.value("is_floating", false); v.urgente = j.value("is_urgent", false);
    v.contesta = !j.value("is_unresponsive", false); // lo agrega motor/niri
    lugar(v, j.at("layout"));
    return v;
}

Camara camara(const json &j) { return {j.at("x"), j.at("y"), j.at("zoom")}; }
void enfocar(Estado &e, std::optional<Id> id) { for (auto &[k, v] : e.ventanas) v.foco = id && k == *id; }
// Lo que tiene ese id, o null: un aviso puede nombrar algo que ya no está.
auto *buscar(auto &donde, const json &id) { const auto i = donde.find(id.get<Id>()); return i != donde.end() ? &i->second : nullptr; }

bool ventanas(Estado &e, const json &d) {
    e.ventanas.clear();
    for (const auto &j : d.at("windows")) { auto v = ventana(j); e.ventanas[v.id] = std::move(v); }
    return true;
}
bool abierta(Estado &e, const json &d) {
    auto v = ventana(d.at("window"));
    if (v.foco) enfocar(e, v.id);
    e.ventanas[v.id] = std::move(v);
    return true;
}
bool lugares(Estado &e, const json &d) {
    for (const auto &c : d.at("changes")) if (auto *v = buscar(e.ventanas, c.at(0))) lugar(*v, c.at(1));
    return true;
}
bool escritorios(Estado &e, const json &d) {
    e.escritorios.clear();
    for (const auto &j : d.at("workspaces")) {
        Escritorio x{j.at("id"), j.at("idx"), texto(j, "name"), texto(j, "output"), j.at("is_active"), j.at("is_focused"), j.value("is_urgent", false), numero(j, "active_window_id")};
        e.lienzos = j.contains("canvas");
        if (e.lienzos && j["canvas"].is_object()) x.lienzo = camara(j["canvas"]);
        e.escritorios[x.id] = std::move(x);
    }
    return true;
}
bool adelante(Estado &e, const json &d) { // pasó a verse en su pantalla, y quizás también a tener el foco
    const auto *cual = buscar(e.escritorios, d.at("id"));
    if (!cual) return false;
    const bool foco = d.at("focused");
    for (auto &[k, x] : e.escritorios) {
        if (x.salida == cual->salida) x.activo = &x == cual;
        if (foco) x.foco = &x == cual;
    }
    return true;
}
bool mirada(Estado &e, const json &d) { // pasa en cada cuadro mientras se mueve la vista: no es para rehacer todo
    auto *x = buscar(e.escritorios, d.at("workspace_id"));
    if (!x) return false;
    const bool antes = e.tapaDock(*x);
    x->lienzo = camara(d);
    return e.tapaDock(*x) != antes;
}
bool mirando(Estado &e, const json &c) { e.capturas[c.at("stream_id")] = c.value("is_active", false); return true; }

// Cada aviso de niri y qué cambia. Devuelven si cambió algo que se ve.
using Aviso = bool (*)(Estado &, const json &);
const std::unordered_map<std::string_view, Aviso> &avisos() {
    static const std::unordered_map<std::string_view, Aviso> todos{
        {"WindowsChanged", ventanas},
        {"WindowOpenedOrChanged", abierta},
        {"WindowClosed", [](Estado &e, const json &d) { e.ventanas.erase(d.at("id").get<Id>()); return true; }},
        {"WindowFocusChanged", [](Estado &e, const json &d) { enfocar(e, numero(d, "id")); return true; }},
        {"WindowUrgencyChanged", [](Estado &e, const json &d) { if (auto *v = buscar(e.ventanas, d.at("id"))) v->urgente = d.at("urgent"); return true; }},
        {"WindowLayoutsChanged", lugares},
        {"WorkspacesChanged", escritorios},
        {"WorkspaceActivated", adelante},
        {"WorkspaceActiveWindowChanged", [](Estado &e, const json &d) { if (auto *x = buscar(e.escritorios, d.at("workspace_id"))) x->ventana = numero(d, "active_window_id"); return false; }},
        {"WorkspaceUrgencyChanged", [](Estado &e, const json &d) { if (auto *x = buscar(e.escritorios, d.at("id"))) x->urgente = d.at("urgent"); return true; }},
        {"CanvasViewChanged", mirada},
        {"OverviewOpenedOrClosed", [](Estado &e, const json &d) { e.vista = d.at("is_open"); return true; }},
        {"CastsChanged", [](Estado &e, const json &d) { e.capturas.clear(); for (const auto &c : d.at("casts")) mirando(e, c); return true; }},
        {"CastStartedOrChanged", [](Estado &e, const json &d) { return mirando(e, d.at("cast")); }},
        {"CastStopped", [](Estado &e, const json &d) { e.capturas.erase(d.at("stream_id").get<Id>()); return true; }}};
    return todos;
}
}

bool Estado::leer(const json &ev) {
    if (!ev.is_object() || ev.empty()) return false;
    const auto i = avisos().find(ev.begin().key());
    return i != avisos().end() && i->second(*this, ev.begin().value());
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
    for (const auto &[k, v] : ventanas) {
        if (v.escritorio != e.id) continue;
        if (!v.flotante && !v.lugar) return true;
        const Camara c = v.lugar ? e.lienzo.value_or(Camara{}) : Camara{};
        const Punto p = v.lugar.value_or(Punto{v.x, v.y});
        const double x = (p.x - c.x) * c.zoom, y = (p.y - c.y) * c.zoom;
        if (x < x2 && x + v.ancho * c.zoom > x1 && y + v.alto * c.zoom > y1) return true;
    }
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
    return {{"tipo", "estado"}, {"ventanas", vs}, {"escritorios", es}, {"vista", vista}, {"completa", pantallaCompleta()}, {"miran", std::ranges::any_of(capturas, [](const auto &c) { return c.second; })},
        {"foco", f && !escondida(*f) ? json(f->id) : json()}};
}

namespace ordenes {
json accion(std::string_view n, json d) { return {{"Action", {{std::string(n), std::move(d)}}}}; }
json enfocar(Id v) { return accion("FocusWindow", {{"id", v}}); }
json cerrar(Id v) { return accion("CloseWindow", {{"id", v}}); }
json mover(Id v, Id e, bool s) { return accion("MoveWindowToWorkspace", {{"window_id", v}, {"reference", {{"Id", e}}}, {"focus", s}}); }
json posicion(Id v, double x, double y) { return accion("MoveFloatingWindow", {{"id", v}, {"x", {{"SetFixed", x}}}, {"y", {{"SetFixed", y}}}}); }
json lugares(Id e, const std::map<Id, Punto> &vs) {
    json l = json::array();
    for (const auto &[v, p] : vs) l.push_back({v, p.x, p.y});
    return accion("PlaceWindowsOnCanvas", {{"id", e}, {"windows", std::move(l)}});
}
json vista(Id e, Camara c, bool s) { return accion("SetCanvasView", {{"id", e}, {"x", c.x}, {"y", c.y}, {"zoom", c.zoom}, {"animate", s}}); }
json tamano(Id v, double a, double h) { return json::array({accion("SetWindowWidth", {{"id", v}, {"change", {{"SetFixed", int(a)}}}}), accion("SetWindowHeight", {{"id", v}, {"change", {{"SetFixed", int(h)}}}})}); }
json lanzar(const std::vector<std::string> &c) { return accion("Spawn", {{"command", c}}); }
}
}
