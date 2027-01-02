// SPDX-License-Identifier: GPL-3.0-only
// IDEA de Tiling Shell (GNOME), los mosaicos de KWin y las plantillas de Windows 11; ordenar por tipo, de Auto Move Windows.
#include "ventanas/grupos.hpp"
#include <algorithm>
#include <cmath>
#include <ranges>
#include <utility>

namespace horyzon {
std::vector<int> Grupos::columnas(const std::string &forma, int n) {
    if (n <= 0) return {};
    if (forma == "pestanas" || forma == "espiral") return {n};
    if (forma == "principal") return n == 1 ? std::vector{1} : std::vector{1, n - 1};
    if (forma != "grilla") return std::vector<int>(n, 1);
    const int c = int(std::ceil(std::sqrt(n)));
    std::vector<int> r(c, n / c);
    for (int i = 0; i < n % c; ++i) ++r[c - 1 - i]; // las columnas con menos, y más grandes, a la izquierda
    return r;
}

namespace {
// En porcentaje de la pantalla.
constexpr double todo = 100, laPrincipal = todo * Grupos::grande, lasDemas = todo - laPrincipal;
constexpr double angosta = 20; // con seis "al lado" o más, siguen de largo: más finas no se pueden usar
constexpr double primerLugar = 100; // puntos desde la izquierda: la primera columna siempre empieza antes

// La del escritorio, no la que tiene el teclado: con un panel abierto no lo tiene ninguna.
Id activa(const Estado &e) { const auto *f = e.enfocado(); return f ? f->ventana.value_or(0) : 0; }

// Cómo le dice niri a cada forma.
const char *enNiri(const std::string &forma) {
    return forma == "pestanas" ? "Tabbed" : forma == "espiral" ? "Dwindle" : forma == "grilla" ? "Grid" : "Normal";
}
bool enUna(const std::vector<const Ventana *> &vs) { return std::ranges::all_of(vs, [&](auto *v) { return v->columna == vs[0]->columna; }); } // todas en la misma columna
// Qué parte de la pantalla le toca a la columna c, en porcentaje. De a muchas "al lado", siguen de largo.
double ancho(const std::string &forma, size_t c, size_t cuantas) {
    if (forma == "principal" && cuantas > 1) return c ? lasDemas : laPrincipal;
    return std::max(forma == "lado" ? angosta : 0., todo / double(cuantas));
}
}

void Grupos::orden(json o) { cola_.push_back(std::move(o)); }
void Grupos::mandar() { if (!cola_.empty()) pedir_(std::exchange(cola_, json::array())); }
json Grupos::preguntar(const json &o) { mandar(); return pedir_(o); }
void Grupos::con(const char *que, Id id) { orden(ordenes::accion(que, {{"id", id}})); }
void Grupos::mostrar(const char *como) { orden(ordenes::accion("SetColumnDisplay", {{"display", como}})); }

Estado Grupos::ahora() {
    mandar(); // antes de copiarlo
    Estado e = estado_;
    for (const auto &[pregunta, aviso, clave] : {std::tuple("Workspaces", "WorkspacesChanged", "workspaces"), std::tuple("Windows", "WindowsChanged", "windows")})
        if (const json r = preguntar(pregunta); r.is_object() && r.contains("Ok") && r["Ok"].is_object() && r["Ok"].contains(pregunta)) e.leer({{aviso, {{clave, r["Ok"][pregunta]}}}});
    return e;
}

std::vector<const Ventana *> Grupos::enMosaico(const Estado &e, Id escritorio) {
    std::vector<const Ventana *> vs;
    for (const auto &[k, v] : e.ventanas) if (v.escritorio == escritorio && !v.flotante) vs.push_back(&v);
    std::ranges::sort(vs, {}, [](const Ventana *v) { return std::tuple(v->columna, v->fila, v->id); });
    return vs;
}

void Grupos::verFormas(bool solas) {
    const auto sabe = [&](const char *cual) {
        const json r = preguntar(ordenes::accion("SetDefaultColumnDisplay", {{"display", cual}}));
        return r.is_object() && r.contains("Ok");
    };
    espiral_ = sabe("Normal"); // el niri del sistema no conoce ni la orden
    cuadros_ = espiral_ && sabe("Grid"); // y uno de Horyzon de antes, los cuadros no
    abre_ = cuadros_ && (solas || !sabe("Normal")) ? "Grid" : "Normal";
}

bool Grupos::junta(const std::string &forma) const { return (forma == "grilla" && cuadros_) || (forma == "espiral" && espiral_); }

// Cada escritorio tiene su forma: niri tiene que saberla antes de que se abra algo, y no corregirlo después.
void Grupos::abrirEn(const std::string &forma) {
    const std::string como = junta(forma) ? enNiri(forma) : "Normal";
    if (!espiral_ || como == abre_) return;
    preguntar(ordenes::accion("SetDefaultColumnDisplay", {{"display", como}}));
    abre_ = como;
}

std::string Grupos::cual(const std::string &forma) const {
    return forma.empty() || (forma == "espiral" && !espiral_) ? "grilla" : forma;
}

bool Grupos::acomodar(const std::string &forma, Id principal) {
    const auto *e = estado_.enfocado();
    if (!e) return false;
    vistas_[e->id].forma = forma;
    abrirEn(cual(forma));
    const Estado fresco = ahora();
    const auto vs = enMosaico(fresco, e->id);
    if (vs.empty()) return false;
    repartirColumnas(vs, cual(forma), principal ? principal : activa(fresco), true); // la de este momento: la del último aviso puede ser otra
    mandar();
    return true;
}

void Grupos::yaEstaban() {
    for (const auto &[k, v] : estado_.ventanas) if (!v.flotante) vistas_[v.escritorio].ventanas.insert(k);
}

void Grupos::revisar() {
    std::erase_if(vistas_, [&](const auto &x) { return !estado_.escritorios.contains(x.first); });
    const auto *e = estado_.enfocado();
    if (!e || e->nombre == Estado::cajon || e->lienzo) return; // sin bordes, cada una queda donde la pusieron
    const auto cuales = [](const auto &vs) { std::set<Id> s; for (const auto *v : vs) s.insert(v->id); return s; };
    auto &vista = vistas_[e->id];
    abrirEn(cual(vista.forma));
    if (vista.ventanas == cuales(enMosaico(estado_, e->id))) return;
    // Los avisos de una misma ventana llegan de a uno: el de que se abrió, antes que los de dónde quedó y el foco.
    const Estado fresco = ahora();
    const auto vs = enMosaico(fresco, e->id);
    // Acomodar saca de pantalla completa: con un juego o un video así, se espera a que termine.
    if (std::ranges::any_of(vs, [&](auto *v) { return estado_.cubre(*v); })) return;
    vista.ventanas = cuales(vs);
    if (vs.empty()) { vista.forma.clear(); abrirEn(cual(vista.forma)); }
    else if (const auto forma = cual(vista.forma); junta(forma)) juntar(vs, forma);
    else repartirColumnas(vs, forma, activa(fresco), false);
    mandar();
}

// Las que se abren entran solas: acá se suman las que quedaron afuera, sin desarmar lo que hay.
void Grupos::juntar(const std::vector<const Ventana *> &vs, const std::string &forma) {
    if (enUna(vs)) return;
    for (const auto *v : vs) con("UnsetWindowMaximizedToEdges", v->id); // esas vuelven solas a su lugar
    const Estado e = ahora();
    const auto quedan = enMosaico(e, vs[0]->escritorio);
    for (const auto *v : quedan) {
        if (v->columna == quedan[0]->columna) continue;
        if (v->fila > 1) con("ConsumeOrExpelWindowLeft", v->id); // sale de su pila
        con("ConsumeOrExpelWindowLeft", v->id);
    }
    // Ya están todas en la misma columna, también la que está en uso: no hay que mover el foco, que se lo sacaría a una recién abierta.
    mostrar(enNiri(forma));
}

void Grupos::repartirColumnas(std::vector<const Ventana *> vs, const std::string &forma, Id principal, bool aMano) {
    for (const auto *v : vs) con("UnsetWindowMaximizedToEdges", v->id);
    Estado vuelta; // una agrandada recién ahora volvió a los cuadros o a la espiral
    if (espiral_ && !enUna(vs)) { vuelta = ahora(); vs = enMosaico(vuelta, vs[0]->escritorio); if (vs.empty()) return; }
    if (std::ranges::none_of(vs, [&](auto *v) { return v->id == principal; })) principal = vs[0]->id;
    const auto cs = junta(forma) ? std::vector{int(vs.size())} : columnas(forma, int(vs.size()));
    separar(vs, principal, cs.size() > 1);
    if (forma == "principal" && aMano) {
        con("FocusWindow", principal);
        orden(ordenes::accion("MoveColumnToFirst"));
        std::ranges::stable_partition(vs, [&](auto *v) { return v->id == principal; });
    }
    armar(vs, cs, forma, aMano);
    for (const auto *v : vs) con("ResetWindowHeight", v->id);
    if (!aMano && !hayQueVolver(vs[0]->id, principal)) return;
    con("FocusWindow", vs[0]->id); // la vista arranca en la primera: así entran todas
    con("FocusWindow", principal);
    ubicarNuevas(vs, principal);
}

// Cada una en su columna.
void Grupos::separar(const std::vector<const Ventana *> &vs, Id principal, bool varias) {
    if (espiral_ && varias && enUna(vs)) { // salir de los cuadros o de la espiral
        con("FocusWindow", vs[0]->id);
        mostrar("Normal");
        con("FocusWindow", principal);
    }
    // De abajo hacia arriba, así quedan en el mismo orden.
    for (const auto *v : vs | std::views::reverse) if (v->fila > 1) con("ConsumeOrExpelWindowRight", v->id);
}

// Con cada una en su columna, las junta: cs dice cuántas lleva cada una.
void Grupos::armar(const std::vector<const Ventana *> &vs, const std::vector<int> &cs, const std::string &forma, bool aMano) {
    const char *como = junta(forma) || forma == "pestanas" ? enNiri(forma) : "Normal";
    size_t i = 0;
    for (size_t c = 0; c < cs.size(); ++c) {
        const Id primera = vs[i]->id;
        for (int f = 1; f < cs[c]; ++f) con("ConsumeOrExpelWindowLeft", vs[i + f]->id);
        i += cs[c];
        orden(ordenes::accion("SetWindowWidth", {{"id", primera}, {"change", {{"SetProportion", ancho(forma, c, cs.size())}}}}));
        if (!aMano) continue; // sin esto, el foco pasaría por todas cada vez que se abre algo
        con("FocusWindow", primera);
        mostrar(como);
    }
}

bool Grupos::hayQueVolver(Id primera, Id principal) {
    const Estado e = ahora();
    // Mientras se acomodaba pudo abrirse otra, o elegiste otra: esa se queda con el foco.
    if (activa(e) != principal) return false;
    const auto i = e.ventanas.find(primera);
    return i != e.ventanas.end() && (i->second.x <= 0 || i->second.x >= primerLugar); // si no, ya está en el borde; afuera de la vista, x es 0
}

// Si mientras tanto se abrió otra, quedó al lado de la que tenía el foco en ese instante: va después de la que estabas usando, y el foco es suyo.
void Grupos::ubicarNuevas(const std::vector<const Ventana *> &vs, Id principal) {
    const Estado e = ahora();
    const auto p = e.ventanas.find(principal);
    for (const auto *v : enMosaico(e, vs[0]->escritorio)) {
        if (std::ranges::contains(vs, v->id, &Ventana::id)) continue;
        con("FocusWindow", v->id);
        if (p != e.ventanas.end() && v->columna < p->second.columna) orden(ordenes::accion("MoveColumnToIndex", {{"index", p->second.columna}}));
    }
}

std::optional<Id> Grupos::vacio() {
    const auto *f = estado_.enfocado();
    const json r = preguntar("Workspaces"); // se pregunta: los eventos de lo recién ordenado todavía no llegaron
    if (!f || !r.is_object() || !r.contains("Ok") || !r["Ok"].is_object() || !r["Ok"].contains("Workspaces")) return std::nullopt;
    std::optional<Id> id;
    int ultimo = 0;
    for (const auto &e : r["Ok"]["Workspaces"])
        if (e.at("output") == f->salida && e.at("idx").get<int>() > ultimo) { ultimo = e.at("idx"); id = e.at("id").get<Id>(); }
    return id;
}

void Grupos::llevar(Id v, std::optional<Id> e) {
    if (!estado_.ventanas.contains(v)) return;
    if (!e) e = vacio();
    if (e && estado_.ventanas.at(v).escritorio != *e) orden(ordenes::mover(v, *e, false));
    mandar();
}

Grupos::Lista Grupos::comoEstan(const Estado &e, const std::set<Id> &quietas) {
    const auto *f = e.enfocado();
    std::map<int, std::vector<const Ventana *>> por;
    for (const auto &[k, v] : e.ventanas) {
        const auto en = e.escritorios.find(v.escritorio);
        if (f && en != e.escritorios.end() && en->second.salida == f->salida && en->second.nombre != Estado::cajon && !quietas.contains(k)) por[en->second.indice].push_back(&v);
    }
    Lista l;
    for (auto &[i, vs] : por) {
        std::ranges::sort(vs, {}, [](const Ventana *v) { return std::tuple(v->columna, v->fila, v->id); });
        auto &g = l.emplace_back();
        for (const auto *v : vs) g.push_back(v->id);
    }
    return l;
}

int Grupos::repartir(const Estado &e, const Lista &l) {
    // A cada grupo le toca el escritorio donde ya tiene más ventanas; si no queda ninguno, uno nuevo.
    std::set<Id> tomados;
    std::vector<std::optional<Id>> casa(l.size());
    for (size_t i = 0; i < l.size(); ++i) {
        std::map<Id, int> votos;
        for (const Id v : l[i]) if (const Id en = e.ventanas.at(v).escritorio; !tomados.contains(en)) ++votos[en];
        if (const auto m = std::ranges::max_element(votos, {}, [](const auto &x) { return x.second; }); m != votos.end()) tomados.insert(*(casa[i] = m->first));
    }
    const auto *foco = e.ventanaEnfocada();
    int movidas = 0;
    // NOLINTBEGIN(bugprone-unchecked-optional-access): el return de abajo asegura que todas tienen casa
    for (size_t i = 0; i < l.size(); ++i) {
        if (!casa[i]) casa[i] = vacio();
        if (!casa[i]) return movidas;
        for (const Id v : l[i]) if (e.ventanas.at(v).escritorio != *casa[i]) { orden(ordenes::mover(v, *casa[i], false)); ++movidas; }
    }
    for (size_t i = 0; i < l.size(); ++i) orden(ordenes::accion("MoveWorkspaceToIndex", {{"index", i + 1}, {"reference", {{"Id", *casa[i]}}}}));
    // NOLINTEND(bugprone-unchecked-optional-access)
    if (foco) orden(ordenes::enfocar(foco->id));
    mandar();
    return movidas;
}

int Grupos::porTipo(const std::vector<std::string> &orden, const std::function<std::string(const Ventana &)> &tipo, const std::set<Id> &quietas) {
    const Estado e = ahora();
    const Lista antes = comoEstan(e, quietas);
    Lista l(orden.size());
    for (const auto &g : antes) for (const Id v : g) {
        const auto i = std::ranges::find(orden, tipo(e.ventanas.at(v)));
        l[i == orden.end() ? orden.size() - 1 : size_t(i - orden.begin())].push_back(v);
    }
    std::erase_if(l, [](const auto &g) { return g.empty(); });
    const int n = repartir(e, l);
    if (n) antes_ = antes;
    return n;
}

bool Grupos::deshacer() {
    const Estado e = ahora(); // con muchas ventanas, los avisos de lo recién ordenado todavía no llegaron: parecía que no había nada que volver
    Lista l = std::exchange(antes_, {});
    for (auto &g : l) std::erase_if(g, [&](Id v) { return !e.ventanas.contains(v) || e.escondida(e.ventanas.at(v)); });
    std::erase_if(l, [](const auto &g) { return g.empty(); });
    return !l.empty() && (repartir(e, l), true);
}
}
