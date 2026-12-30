// SPDX-License-Identifier: GPL-3.0-only
// IDEA del "special workspace" de Hyprland (src/workspace/SpecialWorkspace.cpp, BSD-3-Clause, (C) vaxerski).
// REESCRITO: niri no tiene escritorios ocultos (issue 845), así que se arma con un escritorio con nombre y ventanas flotantes.
// Agrega lo que en Hyprland hay que hacer a mano: abre el programa si no está, y le da tamaño y lugar.
#include "cajon.hpp"
#include <cmath>

namespace tero {
using namespace std::chrono_literals;

const Ventana *Cajon::ventanaDe(const Gaveta &g) const {
    if (g.ventana) if (const auto i = estado_.ventanas.find(*g.ventana); i != estado_.ventanas.end()) return &i->second;
    if (g.propia) return nullptr;
    for (const auto &[k, v] : estado_.ventanas)
        for (const auto &a : g.apps) if (v.app == a) return &v;
    return nullptr;
}
bool Cajon::visible(const Ventana &v) const { const auto *e = estado_.enfocado(); return e && v.escritorio == e->id && v.flotante && saliendo_ != v.id; }

void Cajon::mostrar(Id id, double ancho, double alto) {
    const auto *e = estado_.enfocado();
    if (!e || e->nombre == Estado::cajon) return;
    if (saliendo_ == id) saliendo_.reset();
    // Una sola a la vez.
    for (const auto &g : gavetas) if (const auto *v = ventanaDe(g); v && v->id != id && visible(*v)) esconder(v->id);
    const double w = std::round(estado_.anchoPantalla * ancho), h = std::round((estado_.altoPantalla - arriba) * alto);
    const double x = std::round((estado_.anchoPantalla - w) / 2);
    enviar_(ordenes::accion("MoveWindowToFloating", {{"id", id}}));
    for (const auto &o : ordenes::tamano(id, w, h)) enviar_(o);
    enviar_(ordenes::posicion(id, x, -h)); // arranca arriba, fuera de la vista
    enviar_(ordenes::mover(id, e->id, true));
    enviar_(ordenes::posicion(id, x, 14)); // niri la baja con su propio resorte
    enviar_(ordenes::enfocar(id));
}

void Cajon::esconder(Id id) {
    const auto i = estado_.ventanas.find(id);
    if (i == estado_.ventanas.end()) return;
    if (saliendo_ && *saliendo_ != id) tic(sale_); // termina la anterior ya
    enviar_(ordenes::posicion(id, i->second.x, -i->second.alto));
    saliendo_ = id;
    sale_ = Reloj::now() + 170ms;
}

void Cajon::alternar(const std::string &nombre) {
    for (const auto &g : gavetas) {
        if (g.nombre != nombre) continue;
        if (const auto *v = ventanaDe(g)) return visible(*v) ? esconder(v->id) : mostrar(v->id, g.ancho, g.alto);
        if (esperando_ == nombre && Reloj::now() < esperandoHasta_) return; // ya se está abriendo
        esperando_ = nombre;
        esperandoHasta_ = Reloj::now() + 20s;
        enviar_(ordenes::lanzar(g.comando));
        return;
    }
}

void Cajon::guardarEnfocada() {
    if (suelta_) {
        if (const auto i = estado_.ventanas.find(*suelta_); i != estado_.ventanas.end() && estado_.escondida(i->second)) return mostrar(*suelta_, .62, .7);
        suelta_.reset();
    }
    if (const auto *v = estado_.ventanaEnfocada(); v && !estado_.escondida(*v)) {
        suelta_ = v->id;
        if (v->flotante) return esconder(v->id);
        if (const auto *c = estado_.porNombre(Estado::cajon)) enviar_(ordenes::mover(v->id, c->id, false));
    }
}

void Cajon::alAbrir(const Ventana &v) {
    if (esperando_.empty()) return;
    if (Reloj::now() > esperandoHasta_) { esperando_.clear(); return; }
    for (auto &g : gavetas)
        if (g.nombre == esperando_)
            for (const auto &a : g.apps) if (v.app == a) { esperando_.clear(); g.ventana = v.id; return mostrar(v.id, g.ancho, g.alto); }
}

void Cajon::alActivarCajon() {
    const auto *c = estado_.porNombre(Estado::cajon);
    for (const auto &[k, e] : estado_.escritorios)
        if (c && e.salida == c->salida && e.indice == c->indice + 1) return enviar_(ordenes::accion("FocusWorkspace", {{"reference", {{"Id", k}}}, {"skip_animation", true}}));
}

std::optional<Cajon::Reloj::time_point> Cajon::pendiente() const { return saliendo_ ? std::optional(sale_) : std::nullopt; }
void Cajon::tic(Reloj::time_point ahora) {
    if (!saliendo_ || ahora < sale_) return;
    const Id id = *saliendo_;
    saliendo_.reset();
    if (const auto *c = estado_.porNombre(Estado::cajon)) enviar_(ordenes::mover(id, c->id, false));
}

json Cajon::resumen() const {
    json r = json::array();
    for (const auto &g : gavetas) {
        const auto *v = ventanaDe(g);
        r.push_back({{"nombre", g.nombre}, {"titulo", g.titulo}, {"icono", g.icono}, {"abierta", v != nullptr}, {"visible", v && visible(*v)}, {"urgente", v && v->urgente}});
    }
    return r;
}
}
