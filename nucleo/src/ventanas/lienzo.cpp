// SPDX-License-Identifier: GPL-3.0-only
// IDEA de driftwm (GPL-3.0-or-later): ventanas que se mueven juntas en un plano. Las órdenes, como en el niri de ashd (GPL-3.0).
#include "ventanas/lienzo.hpp"
#include <algorithm>
#include <cmath>
#include <fstream>
#include <utility>

namespace horyzon {
namespace {
constexpr double borde = 24, renglon = 36; // alrededor de las ventanas de una isla, y arriba para su nombre
constexpr double aire = 80;                // alrededor de lo que se quiere ver entero: ahí están la barra y el dock
constexpr double bordePlano = 1e6;         // el tope de niri (within_reach, en layout/canvas.rs)
constexpr double casi = 1;                 // niri redondea los lugares a puntos de la pantalla
constexpr double mismoZoom = .001;
bool mismo(Punto a, Punto b) { return std::abs(a.x - b.x) <= casi && std::abs(a.y - b.y) <= casi; }
}

Cuadro Cuadro::con(const Cuadro &c) const {
    const double x1 = std::min(x, c.x), y1 = std::min(y, c.y);
    return {x1, y1, std::max(x + ancho, c.x + c.ancho) - x1, std::max(y + alto, c.y + c.alto) - y1};
}

Lienzo::Lienzo(const Estado &e, Pedir pedir, std::filesystem::path guardado, std::string sesion)
    : estado_(e), pedir_(std::move(pedir)), guardado_(std::move(guardado)), sesion_(std::move(sesion)) {
    std::ifstream f(guardado_);
    const json j = json::parse(f, nullptr, false);
    try {
        if (!j.is_object() || j.value("sesion", "") != sesion_) return;
        for (const auto &i : j.at("islas")) islas_.push_back({++ultima_, i.at("escritorio"), i.at("nombre"), i.at("ventanas")});
    } catch (const json::exception &) { islas_.clear(); } // quedó a medio escribir
}

void Lienzo::guardar() const {
    json l = json::array();
    for (const auto &i : islas_) l.push_back({{"escritorio", i.escritorio}, {"nombre", i.nombre}, {"ventanas", i.ventanas}});
    std::ofstream(guardado_) << json{{"sesion", sesion_}, {"islas", l}};
}

const Camara *Lienzo::camara(Id escritorio) const {
    const auto e = estado_.escritorios.find(escritorio);
    return e != estado_.escritorios.end() && e->second.lienzo ? &*e->second.lienzo : nullptr;
}
Lienzo::Isla *Lienzo::buscar(Id isla) {
    const auto i = std::ranges::find(islas_, isla, &Isla::id);
    return i == islas_.end() ? nullptr : &*i;
}
Lienzo::Isla *Lienzo::deQuien(Id v) {
    const auto i = std::ranges::find_if(islas_, [&](const Isla &x) { return x.ventanas.contains(v); });
    return i == islas_.end() ? nullptr : &*i;
}
std::optional<Cuadro> Lienzo::cuadro(Id id) const {
    const auto v = estado_.ventanas.find(id);
    const auto l = lugares_.find(id);
    if (v == estado_.ventanas.end() || l == lugares_.end()) return std::nullopt;
    return Cuadro{l->second.p.x, l->second.p.y, v->second.ancho, v->second.alto};
}
std::optional<Cuadro> Lienzo::recuadro(const Isla &i, Id sin) const {
    std::optional<Cuadro> r;
    for (const Id v : i.ventanas) if (const auto c = v == sin ? std::nullopt : cuadro(v)) r = r ? r->con(*c) : *c;
    if (r) r = Cuadro{r->x - borde, r->y - renglon, r->ancho + 2 * borde, r->alto + renglon + borde};
    return r;
}

void Lienzo::prender(Id escritorio, bool si) {
    if (estado_.lienzos) pedir_(ordenes::accion("SetWorkspaceCanvas", {{"id", escritorio}, {"on", si}}));
}

bool Lienzo::revisar() {
    bool cambio = false;
    for (auto &i : islas_) cambio |= std::erase_if(i.ventanas, [&](Id v) {
        const auto x = estado_.ventanas.find(v);
        // Mientras la arrastran, niri dice que no está en ningún escritorio: todavía no se fue.
        return x == estado_.ventanas.end() || (x->second.escritorio && x->second.escritorio != i.escritorio);
    }) > 0;
    std::erase_if(lugares_, [&](const auto &x) { return !estado_.ventanas.contains(x.first); });
    for (const auto &[k, v] : estado_.ventanas) {
        if (!v.lugar) continue;
        const auto [l, nueva] = lugares_.try_emplace(k, Lugar{*v.lugar, *v.lugar, {}});
        if (nueva || v.lugar == std::exchange(l->second.contado, *v.lugar)) continue; // las cuenta de a una: de esta no hay nada nuevo
        auto &pedidos = l->second.pedidos;
        if (const auto p = std::ranges::find_if(pedidos, [&](Punto x) { return mismo(x, *v.lugar); }); p != pedidos.end()) { // la movimos nosotros
            pedidos.erase(pedidos.begin(), p + 1);
            continue;
        }
        pedidos.clear();
        const bool lejos = !mismo(l->second.p, *v.lugar);
        l->second.p = *v.lugar;
        if (lejos) cambio |= soltada(k);
    }
    cambio |= std::erase_if(islas_, [](const Isla &i) { return i.ventanas.empty(); }) > 0;
    if (cambio) guardar();
    return cambio;
}

// Cuenta dónde quedó el medio de la ventana. La última de una isla no se va sola: no quedaría isla.
bool Lienzo::soltada(Id v) {
    const auto c = cuadro(v);
    if (!c) return false;
    const Id escritorio = estado_.ventanas.at(v).escritorio;
    const auto adentro = [&](const Isla &i) { const auto r = recuadro(i, v); return i.escritorio == escritorio && r && r->tiene(c->medio()); };
    Isla *de = deQuien(v);
    if (de && adentro(*de)) return false;
    const auto a = std::ranges::find_if(islas_, adentro);
    if (a == islas_.end() && (!de || de->ventanas.size() == 1)) return false;
    if (de) de->ventanas.erase(v);
    if (a != islas_.end()) a->ventanas.insert(v);
    return true;
}

std::string Lienzo::nombreLibre() const {
    for (int n = 1;; ++n)
        if (const std::string s = "Isla " + std::to_string(n); std::ranges::none_of(islas_, [&](const Isla &i) { return i.nombre == s; })) return s;
}

bool Lienzo::juntar(Id escritorio, const std::set<Id> &cuales) {
    const auto *c = camara(escritorio);
    if (!c) return false;
    const Cuadro vista{c->x, c->y, estado_.anchoPantalla / c->zoom, estado_.altoPantalla / c->zoom};
    std::set<Id> van;
    for (const auto &[k, v] : estado_.ventanas) {
        const auto q = cuadro(k);
        if (v.escritorio != escritorio || !v.lugar || !q) continue;
        if (cuales.empty() ? !deQuien(k) && vista.tiene(q->medio()) : cuales.contains(k)) van.insert(k);
    }
    if (van.empty()) return false;
    for (auto &i : islas_) std::erase_if(i.ventanas, [&](Id v) { return van.contains(v); });
    std::erase_if(islas_, [](const Isla &i) { return i.ventanas.empty(); });
    islas_.push_back({++ultima_, escritorio, nombreLibre(), std::move(van)});
    guardar();
    return true;
}
void Lienzo::deshacer(Id isla) { if (std::erase_if(islas_, [&](const Isla &i) { return i.id == isla; })) guardar(); }
void Lienzo::nombrar(Id isla, const std::string &nombre) { if (auto *i = buscar(isla); i && !nombre.empty()) { i->nombre = nombre; guardar(); } }

// niri contesta una orden por cuadro: con una por ventana, la isla se estiraba y quedaba atrás del mouse.
void Lienzo::cumplir() {
    if (const auto l = std::exchange(llevar_, std::nullopt)) llevar(l->first, l->second);
    if (const auto m = std::exchange(mirar_, std::nullopt)) {
        const auto *c = camara(m->escritorio);
        if (!c) return;
        const double z = c->zoom;
        pedir_(ordenes::vista(m->escritorio, {m->medio.x - estado_.anchoPantalla / z / 2, m->medio.y - estado_.altoPantalla / z / 2, z}, m->suave));
    }
}
void Lienzo::llevar(Id isla, Punto a) {
    const auto *i = buscar(isla);
    const auto r = i ? recuadro(*i) : std::nullopt;
    if (!r) return;
    std::map<Id, Punto> van;
    Punto menor{bordePlano, bordePlano}, mayor{-bordePlano, -bordePlano};
    for (const Id v : i->ventanas) {
        const auto l = lugares_.find(v);
        if (l == lugares_.end() || !estado_.ventanas.at(v).lugar) continue; // en pantalla completa no está en el plano
        const Punto p = van[v] = l->second.p;
        menor = {std::min(menor.x, p.x), std::min(menor.y, p.y)};
        mayor = {std::max(mayor.x, p.x), std::max(mayor.y, p.y)};
    }
    // En el borde se frena la isla entera: si no, niri frena a cada ventana por su lado y quedan encimadas.
    const auto corre = [](double d, double desde, double hasta) { return std::max(-bordePlano - desde, std::min(bordePlano - hasta, d)); };
    const Punto d{corre(a.x - r->x, menor.x, mayor.x), corre(a.y - r->y, menor.y, mayor.y)};
    for (auto &[v, p] : van) p = {p.x + d.x, p.y + d.y};
    if (const json x = pedir_(ordenes::lugares(i->escritorio, van)); !x.is_object() || !x.contains("Ok")) return;
    for (const auto &[v, p] : van) {
        auto &l = lugares_.at(v);
        l.p = p;
        l.pedidos.push_back(p);
    }
}

Camara Lienzo::encuadre(const Cuadro &c) const {
    const double w = estado_.anchoPantalla, h = estado_.altoPantalla, z = std::min({1., (w - 2 * aire) / c.ancho, (h - 2 * aire) / c.alto});
    return {c.medio().x - w / z / 2, c.medio().y - h / z / 2, z};
}
void Lienzo::verIsla(Id isla) {
    const auto *i = buscar(isla);
    mirar_.reset();
    if (const auto r = i ? recuadro(*i) : std::nullopt) pedir_(ordenes::vista(i->escritorio, encuadre(*r), true));
}
void Lienzo::verTodo(Id escritorio) {
    mirar_.reset();
    const auto *c = camara(escritorio);
    std::optional<Cuadro> r;
    for (const auto &[k, v] : estado_.ventanas) if (const auto q = c && v.lugar && v.escritorio == escritorio ? cuadro(k) : std::nullopt) r = r ? r->con(*q) : *q;
    if (!r) return;
    const Camara a = encuadre(*r);
    const bool yaEsta = mismo({a.x, a.y}, {c->x, c->y}) && std::abs(a.zoom / c->zoom - 1) < mismoZoom;
    if (yaEsta && !(volver_ && volver_->first == escritorio)) return;
    pedir_(ordenes::vista(escritorio, yaEsta ? volver_->second : a, true));
    if (yaEsta) volver_.reset(); else volver_ = {escritorio, *c};
}

json Lienzo::resumen(Id escritorio) const {
    json vs = json::array(), is = json::array();
    const auto en = [](const Cuadro &c) { return json{{"x", c.x}, {"y", c.y}, {"ancho", c.ancho}, {"alto", c.alto}}; };
    for (const auto &[k, v] : estado_.ventanas)
        if (const auto c = cuadro(k); c && v.lugar && v.escritorio == escritorio) { vs.push_back(en(*c)); vs.back()["id"] = k; }
    for (const auto &i : islas_)
        if (const auto r = recuadro(i); r && i.escritorio == escritorio) { is.push_back(en(*r)); is.back().update({{"id", i.id}, {"nombre", i.nombre}, {"cuantas", i.ventanas.size()}}); }
    return {{"ventanas", vs}, {"islas", is}};
}
}
