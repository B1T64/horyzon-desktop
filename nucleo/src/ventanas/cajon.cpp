// SPDX-License-Identifier: GPL-3.0-only
// IDEA del "special workspace" de Hyprland (src/workspace/SpecialWorkspace.cpp, BSD-3-Clause, (C) vaxerski).
// REESCRITO: niri no tiene escritorios ocultos (issue 845), así que se arma con un escritorio con nombre y ventanas flotantes.
// Ese escritorio se ve en la vista general, así que nace al guardar algo, va siempre último y desaparece al vaciarse.
// Agrega lo que en Hyprland hay que hacer a mano: abre el programa si no está, y le da tamaño y lugar.
#include "ventanas/cajon.hpp"
#include <algorithm>
#include <cmath>

namespace horyzon {
using namespace std::chrono_literals;
namespace {
constexpr double margen = 14;      // entre la barra y la ventana que bajó
constexpr auto loQueTarda = 170ms; // en salir de la vista con el resorte de niri; recién entonces se guarda
constexpr auto esperaAbrir = 20s;  // si en esto el programa no abrió su ventana, se puede volver a pedir
}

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
    enviar_(ordenes::posicion(id, x, margen)); // niri la baja con su propio resorte
    enviar_(ordenes::enfocar(id));
}

void Cajon::esconder(Id id) {
    const auto i = estado_.ventanas.find(id);
    if (i == estado_.ventanas.end()) return;
    if (saliendo_ && *saliendo_ != id) tic(sale_); // termina la anterior ya
    enviar_(ordenes::posicion(id, i->second.x, -i->second.alto));
    saliendo_ = id;
    sale_ = Reloj::now() + loQueTarda;
}

void Cajon::alternar(const std::string &nombre) {
    for (const auto &g : gavetas) {
        if (g.nombre != nombre) continue;
        if (const auto *v = ventanaDe(g)) return visible(*v) ? esconder(v->id) : mostrar(v->id, g.ancho, g.alto);
        if (esperando_ == nombre && Reloj::now() < esperandoHasta_) return; // ya se está abriendo
        esperando_ = nombre;
        esperandoHasta_ = Reloj::now() + esperaAbrir;
        enviar_(ordenes::lanzar(g.comando));
        return;
    }
}

bool Cajon::deGaveta(Id id) const { return std::ranges::any_of(gavetas, [&](const Gaveta &g) { const auto *v = ventanaDe(g); return v && v->id == id; }); }

void Cajon::guardar(Id id) {
    llegan_.insert(id);
    if (const auto *c = estado_.porNombre(Estado::cajon)) return enviar_(ordenes::mover(id, c->id, false));
    // El último escritorio de niri está siempre vacío: se le pone el nombre y niri agrega otro atrás.
    const auto *f = estado_.enfocado();
    const Escritorio *u = nullptr;
    for (const auto &[k, e] : estado_.escritorios) if (f && e.salida == f->salida && (!u || e.indice > u->indice)) u = &e;
    if (!u) return;
    enviar_(ordenes::accion("SetWorkspaceName", {{"name", Estado::cajon}, {"workspace", {{"Id", u->id}}}}));
    enviar_(ordenes::accion("MoveWindowToWorkspace", {{"window_id", id}, {"reference", {{"Name", Estado::cajon}}}, {"focus", false}}));
}

void Cajon::traer(Id id) {
    const auto i = estado_.ventanas.find(id);
    const auto *e = estado_.enfocado();
    if (i == estado_.ventanas.end() || !e) return;
    if (i->second.flotante && i->second.y < 0) return mostrar(id, Gaveta::anchoComun, Gaveta::altoComun); // salió deslizándose: vuelve igual
    enviar_(ordenes::mover(id, e->id, true));
    enviar_(ordenes::enfocar(id));
}

void Cajon::guardarEnfocada() {
    if (suelta_) {
        const Id id = *suelta_;
        suelta_.reset();
        if (const auto i = estado_.ventanas.find(id); i != estado_.ventanas.end() && estado_.escondida(i->second)) return traer(id);
    }
    if (const auto *v = estado_.ventanaEnfocada(); v && !estado_.escondida(*v)) {
        suelta_ = v->id;
        v->flotante ? esconder(v->id) : guardar(v->id);
    }
}

void Cajon::minimizar(Id id) {
    const auto i = estado_.ventanas.find(id);
    if (const auto *v = i != estado_.ventanas.end() ? &i->second : id ? nullptr : estado_.ventanaEnfocada(); v && !estado_.escondida(*v)) guardar(v->id);
}

void Cajon::alAbrir(const Ventana &v) {
    if (esperando_.empty()) return;
    if (Reloj::now() > esperandoHasta_) { esperando_.clear(); return; }
    for (auto &g : gavetas)
        if (g.nombre == esperando_)
            for (const auto &a : g.apps) if (v.app == a) { esperando_.clear(); g.ventana = v.id; return mostrar(v.id, g.ancho, g.alto); }
}

Id Cajon::alLado(const Escritorio &c, int n) const { // el que está en ese lugar de la misma pantalla
    for (const auto &[k, e] : estado_.escritorios) if (e.salida == c.salida && e.indice == n) return k;
    return {};
}

std::set<Id> Cajon::coladas(const Escritorio &c) { // las que están en el cajón sin que nadie las guardara
    std::set<Id> adentro, coladas;
    for (const auto &[k, v] : estado_.ventanas) {
        if (v.escritorio != c.id) continue;
        // Las que llegan con un atajo de "mover abajo" no se esconden: siguen de largo. Soltarla ahí en la vista sí es guardarla.
        (llegan_.erase(k) || guardadas_.contains(k) || estado_.vista || !empezo_ ? adentro : coladas).insert(k);
    }
    empezo_ = true;
    guardadas_ = std::move(adentro);
    return coladas;
}

void Cajon::dejarDeSerlo(const Escritorio &c) { // pasa a ser un escritorio más y lo que había queda a la vista
    for (const Id k : guardadas_) if (const auto &v = estado_.ventanas.at(k); v.flotante && v.y < 0) enviar_(ordenes::posicion(k, std::max(0., v.x), margen));
    enviar_(ordenes::accion("UnsetWorkspaceName", {{"reference", {{"Id", c.id}}}}));
}

void Cajon::saltear(const Escritorio &c) { // no se para ahí: sigue para el lado que iba
    const int paso = desde_ > c.indice && c.indice > 1 ? -1 : 1;
    enviar_(ordenes::accion("FocusWorkspace", {{"reference", {{"Id", alLado(c, c.indice + paso)}}}}));
}

void Cajon::alFinal(const Escritorio &c) { // niri deja siempre uno vacío después del último
    int ultimo = 0;
    for (const auto &[k, e] : estado_.escritorios) if (e.salida == c.salida) ultimo = std::max(ultimo, e.indice);
    if (c.indice < ultimo - 1) enviar_(ordenes::accion("MoveWorkspaceToIndex", {{"index", ultimo - 1}, {"reference", {{"Id", c.id}}}}));
}

void Cajon::ordenar() {
    const auto *c = estado_.porNombre(Estado::cajon), *f = estado_.enfocado();
    std::erase_if(llegan_, [&](Id i) { return !estado_.ventanas.contains(i); });
    if (f && f != c) { desde_ = f->indice; aProposito_ = false; }
    if (!c || !c->indice) return; // en Hyprland (índice 0) el oculto es de verdad
    const auto siguen = coladas(*c);
    if (guardadas_.empty() && siguen.empty() && llegan_.empty()) return enviar_(ordenes::accion("UnsetWorkspaceName", {{"reference", {{"Id", c->id}}}}));
    if (estado_.vista) { aProposito_ = c->foco; return; }
    if (!siguen.empty()) {
        const Id a = f && f != c ? f->id : alLado(*c, c->indice + 1);
        for (const Id k : siguen) enviar_(ordenes::mover(k, a, true));
        return;
    }
    if (!c->foco) return alFinal(*c);
    if (aProposito_) return dejarDeSerlo(*c); // lo eligió en la vista
    saltear(*c);
}

std::optional<Cajon::Reloj::time_point> Cajon::pendiente() const { return saliendo_ ? std::optional(sale_) : std::nullopt; }
void Cajon::tic(Reloj::time_point ahora) {
    if (!saliendo_ || ahora < sale_) return;
    const Id id = *saliendo_;
    saliendo_.reset();
    if (estado_.ventanas.contains(id)) guardar(id);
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
