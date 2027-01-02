// SPDX-License-Identifier: GPL-3.0-only
// Pegadas: IDEA de niri-float-sticky y niri-pip. Reabrir: IDEA de nirinit y niri-session-manager, y de "restaurar sesión" de KDE.
#include "ventanas/acompanar.hpp"
#include "base/texto.hpp"
#include <algorithm>
#include <fstream>

namespace horyzon {
using namespace std::chrono_literals;
namespace {
constexpr size_t programasMaximos = 20; // los que se reabren al entrar: un archivo roto no tiene que lanzar cientos
constexpr auto esperaAbrir = 60s;       // una ventana que llega después ya no es la que se pidió
constexpr auto quieto = 10s;            // al apagar, las ventanas se cierran de a una, y eso no tiene que quedar guardado
}

bool Pegadas::alternar(Id v) {
    vistas_.insert(v);
    if (ids_.erase(v)) return false;
    ids_.insert(v);
    enviar_(ordenes::accion("MoveWindowToFloating", {{"id", v}}));
    return true;
}
void Pegadas::revisar() {
    std::erase_if(ids_, [&](Id i) { return !estado_.ventanas.contains(i); });
    std::erase_if(vistas_, [&](Id i) { return !estado_.ventanas.contains(i); });
    for (const auto &[k, v] : estado_.ventanas)
        if (!vistas_.contains(k) && std::ranges::contains(titulos, normalizar(v.titulo))) alternar(k);
    const auto *e = estado_.enfocado();
    if (!e || e->nombre == Estado::cajon) return;
    for (const Id i : ids_) {
        const auto &v = estado_.ventanas.at(i);
        const auto suyo = estado_.escritorios.find(v.escritorio);
        if (v.escritorio != e->id && !estado_.escondida(v) && suyo != estado_.escritorios.end() && suyo->second.salida == e->salida) enviar_(ordenes::mover(i, e->id, false));
    }
}

// Archivos solo abre flotando cuando es un cuadro: sus ventanas comunes van acomodadas.
void Cuadros::alAbrir(const Ventana &v) {
    if (v.flotante && ultima_ && (v.app == "org.gnome.Nautilus" || v.app.starts_with("xdg-desktop-portal"))) duenos_[v.id] = ultima_;
}
void Cuadros::revisar() {
    std::erase_if(duenos_, [&](const auto &c) { return !estado_.ventanas.contains(c.first) || !estado_.ventanas.contains(c.second); });
    const auto *f = estado_.ventanaEnfocada();
    const bool llego = f && foco_ != f->id;
    foco_ = f ? std::optional(f->id) : std::nullopt;
    if (f && !duenos_.contains(f->id)) ultima_ = f->id;
    for (const auto &[id, dueno] : duenos_) {
        const auto &c = estado_.ventanas.at(id), &d = estado_.ventanas.at(dueno);
        const bool tocado = llego && f->id == dueno;
        if (c.escritorio != d.escritorio && !estado_.escondida(d) && (tocado || !estado_.escondida(c))) enviar_(ordenes::mover(id, d.escritorio, false));
        if (tocado) enviar_(ordenes::enfocar(id));
    }
}

Reabrir::Lista Reabrir::mirar(const Estado &e, const Aplicaciones &apps, const Pegadas &p) {
    std::vector<std::tuple<int, int, Id, std::string>> l;
    for (const auto &[k, v] : e.ventanas) {
        const auto *a = apps.porVentana(v.app);
        const auto i = e.escritorios.find(v.escritorio);
        if (!a || a->juego || p.tiene(k) || e.escondida(v) || i == e.escritorios.end()) continue;
        l.emplace_back(i->second.indice, v.columna, k, a->id);
    }
    std::ranges::sort(l);
    Lista r;
    for (const auto &[i, c, k, a] : l) r.emplace_back(a, i);
    return r;
}
Reabrir::Lista Reabrir::empezar(Reloj::time_point ahora) {
    std::ifstream f(ruta_);
    const json j = json::parse(f, nullptr, false);
    if (j.is_array()) for (const auto &x : j) if (x.is_array() && x.size() == 2 && x[0].is_string() && x[1].is_number_integer() && esperando_.size() < programasMaximos) esperando_.emplace_back(x[0], x[1]);
    hasta_ = ahora + esperaAbrir;
    return esperando_;
}
bool Reabrir::pedir(const std::string &programa, Id espacio, Reloj::time_point ahora) {
    if (ahora > hastaPedidos_) pedidos_.clear();
    hastaPedidos_ = ahora + esperaAbrir;
    if (std::ranges::contains(pedidos_, std::pair(programa, espacio))) return false; // otro clic mientras abre
    pedidos_.emplace_back(programa, espacio);
    return true;
}
json Reabrir::alAbrir(const std::string &programa) {
    const auto sacar = [&](auto &de, auto hasta, const char *como) -> json {
        const auto i = std::ranges::find(de, programa, [](const auto &x) { return x.first; });
        if (i == de.end() || Reloj::now() > hasta) return {};
        const json r{{como, i->second}};
        de.erase(i);
        return r;
    };
    const json r = sacar(pedidos_, hastaPedidos_, "Id");
    return r.is_null() ? sacar(esperando_, hasta_, "Index") : r;
}
// Se guarda solo lo que estuvo quieto un rato.
void Reabrir::anotar(Lista l, Reloj::time_point ahora) {
    if (l == nueva_) return;
    nueva_ = std::move(l);
    falta_ = nueva_ != guardada_;
    guardar_ = ahora + quieto;
}
std::optional<Reabrir::Reloj::time_point> Reabrir::pendiente() const { return falta_ ? std::optional(std::max(guardar_, esperando_.empty() ? guardar_ : hasta_)) : std::nullopt; }
void Reabrir::tic(Reloj::time_point ahora) {
    if (const auto p = pendiente(); !p || ahora < *p) return;
    falta_ = false;
    guardada_ = nueva_;
    json j = json::array();
    for (const auto &[a, i] : guardada_) j.push_back({a, i});
    std::error_code e;
    std::filesystem::create_directories(ruta_.parent_path(), e);
    auto otra = ruta_; otra += ".nuevo";
    if (std::ofstream f(otra); f << j.dump() << "\n" && (f.close(), !f.fail())) std::filesystem::rename(otra, ruta_, e);
}
}
