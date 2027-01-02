// SPDX-License-Identifier: GPL-3.0-only
// Qué se va a dibujar, sin tocar la placa: el lugar y el clima salen de la semilla; la luz y hacia dónde se mira, de la hora.
#pragma once
#include "caida.hpp"
#include "climas.hpp"
#include <algorithm>
#include <cmath>
#include <cstdint>
#include <fstream>
#include <initializer_list>
#include <map>
#include <random>
#include <sstream>
#include <string>
#include <utility>
#include <vector>

namespace lugar {
using namespace astros;

inline double entre(double x, std::initializer_list<std::pair<double, double>> l) { // une puntos con rectas
    auto a = l.begin(); if (x <= a->first) return a->second;
    for (auto b = a + 1; b != l.end(); a = b++) if (x < b->first) return std::lerp(a->second, b->second, (x - a->first) / (b->first - a->first));
    return a->second;
}

struct Datos { // lo que se pidió por la línea de comandos
    std::map<std::string, double> v;
    double operator()(const char *n, double x) const { const auto i = v.find(n); return i == v.end() ? x : i->second; }
};
struct Azar { // las distribuciones de la biblioteca cambian según el compilador
    std::mt19937_64 g;
    double operator()(double a, double b) { return a + (b - a) * double(g() >> 11) * 0x1p-53; }
};

// El primero que pasa de x, sumando lo que pesa cada uno.
template <class L, class P> int sorteado(const L &l, double x, P peso) { int i = 0, r = 0; for (const auto &q : l) { if (peso(q) > 0) { r = i; x -= peso(q); if (x < 0) break; } ++i; } return r; }

class Lugar {
    Azar al_;
    // El orden de estos sorteos es la semilla: cambiarlo cambia todos los lugares.
    double forma_ = al_(0, 1), nubes_ = al_(0, 1), cubre_ = al_(0, 1);
  public:
    // corre: a cuántos grados de la luz se mira, para que no quede en el medio; bruma: 1 es aire limpio; nieve, sobre: km; x, y: en qué parte del mundo inventado, en km.
    double costado = al_(0, 1) < .5 ? -1 : 1, corre = al_(14, 30), bruma = al_(1, 2.4), nieve = al_(.75, 1.7), niebla = al_(0, 1), rumbo = al_(0, 360), cirros = al_(0, 1), x = al_(-400, 400), y = al_(-400, 400), sobre = al_(.12, .5);
  private:
    double clima_ = al_(0, 1); // los sorteos nuevos, siempre al final
  public:
    double verde = al_(-.2, .2); // un año llueve más que otro
  private:
    double cae_ = al_(0, 1), fuerza_ = al_(0, 1);
  public:
    caida::Caida cae; // la lluvia o la nieve que está cayendo
    int forma, nubes, clima;
    double cubre;
    const Datos_forma &f; const Datos_clima &c;

    Lugar(uint64_t semilla, const Datos &dato) : al_{std::mt19937_64(semilla * 7919 + 13)},
        forma(std::clamp(int(dato("lugar", sorteado(formas, forma_, [](const Datos_forma &q) { return q.peso; }))), 0, Formas - 1)),
        nubes(std::clamp(int(dato("nubes", double(std::ranges::find_if(cielos, [this](const Datos_nubes &q) { return nubes_ < q.hasta; }) - cielos.begin()))), 0, int(Manto))),
        clima(std::clamp(int(dato("clima", sorteado(formas[size_t(forma)].climas, clima_, [](double q) { return q; }))), 0, Climas - 1)),
        cubre(cielos[size_t(nubes)].cubre + cielos[size_t(nubes)].varia * cubre_), f(formas[size_t(forma)]), c(climas[size_t(clima)]) {
        sobre = .03 + (sobre - .12) * .8; // en las sierras, a veces bien cerca del pasto
        bruma = dato("bruma", bruma);
        nieve = dato("nieve", nieve + f.nieve + c.nieve);
        niebla = dato("niebla", forma == Sierras ? .04 + .12 * niebla : forma == Banado ? .10 + .5 * niebla * niebla : (forma == Lago || forma == Fiordo || forma == Pradera) && niebla > .5 ? .06 * niebla : 0);
        nublado(dato);
        cirros = dato("cirros", nubes == Manto ? 0 : nubes == Despejado ? .5 + .5 * cirros : cirros > .4 ? cirros * .8 : 0);
    }

  private:
    static constexpr double Seguido = .5; // en cuántos de los días cubiertos llueve o nieva
    static constexpr std::array<double, 2> Llueve{1, 7}, Nieva{.04, .2}; // entre cuánto y cuánto, en milímetros de agua por hora: con más, no se ve nada
    void nublado(const Datos &dato) {
        const bool puede = nubes == Manto && forma != Dunas && clima != Arido; if (dato("cae", puede && cae_ < Seguido) <= 0) return;
        cae.nieve = clima == Nevado; const auto &[poca, mucha] = cae.nieve ? Nieva : Llueve; cae.fuerza = dato("fuerza", std::lerp(poca, mucha, fuerza_)); cubre = dato("cubre", .8);
    }
};

struct Linea { std::string id; int rango = 0; std::vector<V> p; };
inline std::vector<Linea> constelaciones(const std::string &archivo) {
    std::vector<Linea> r; std::ifstream f(archivo);
    for (std::string l; std::getline(f, l);) { std::istringstream s(l); Linea x; s >> x.id >> x.rango; for (double a, d; s >> a >> d;) x.p.push_back(de(a, d)); r.push_back(std::move(x)); }
    return r;
}
inline const std::map<std::string, double> &gustos() { // las más lindas
    static const std::map<std::string, double> g{{"Ori", 3}, {"Sco", 3}, {"UMa", 2.4}, {"Cru", 2.6}, {"Cen", 2}, {"Cyg", 2}, {"Leo", 1.8}, {"Tau", 1.9}, {"CMa", 1.7}, {"Cas", 1.8}, {"Peg", 1.5}, {"Gem", 1.6}, {"Sgr", 2.2}};
    return g;
}
inline V colorEstrella(double bv) { // de azul a naranja, según su temperatura en grados Kelvin, que sale del color B-V (Ballesteros, 2012)
    const double t = 4600 * (1 / (.92 * bv + 1.7) + 1 / (.92 * bv + .62)), k = std::clamp((t - 2900) / 7500, 0., 1.);
    return V{1.25, .82, .52} * std::max(0., 1 - 2 * k) + V{1, .97, .92} * (1 - std::abs(2 * k - 1)) + V{.68, .82, 1.25} * std::max(0., 2 * k - 1);
}

// En coordenadas del cielo del año 2000 (UAI).
inline const V centroGalaxia = de(266.405, -28.936), poloGalaxia = de(192.859, 27.128);

class Hora {
    // Alturas en grados sobre el horizonte. De 18 abajo ya es de noche cerrada; de 6, se apaga el color.
    static constexpr double SolMira = -10, SolManda = -7;                              // hasta dónde se mira hacia el sol, y hasta dónde es la luz principal
    static constexpr double LunaMin = 4, LunaMax = 33, LunaFina = .03;                 // la luna entra en la foto, y no es un hilo
    static constexpr double CentroMin = 6, CentroMax = 40, GustoCentro = 2;            // lo mismo para el centro de la Vía Láctea, y cuánto gusta al lado de una constelación
    static constexpr double EstrellasMin = 1, EstrellasMax = 34, AlCostado = 8;        // la constelación entera arriba del horizonte, y corrida del medio
    static constexpr double LunaLlena = 5e-6, LunaCurva = 1.6;                         // su luz, respecto de la del sol; a medio llenar da bastante menos de la mitad
    // Hacia dónde mira: al sol; de noche, a la luna, a la Vía Láctea o a la constelación más linda que haya.
    double elegir(const Mirada &norte, const Lugar &l, const std::vector<Linea> &lineas) const {
        if (altoSol > SolMira) return astros::rumbo(norte(a.sol)) - l.costado * l.corre;
        if (altoLuna > LunaMin && altoLuna < LunaMax && a.llena > LunaFina) return astros::rumbo(norte(a.luna)) - l.costado * l.corre;
        double mejor = 0, mira = l.rumbo; const double ac = altura(norte(centroGalaxia));
        if (ac > CentroMin && ac < CentroMax) { mejor = GustoCentro; mira = astros::rumbo(norte(centroGalaxia)); }
        for (const auto &[id, gusto] : gustos()) {
            V m; double bajo = 90; for (const Linea &k : lineas) if (k.id == id) for (const V &p : k.p) { m = m + p; bajo = std::min(bajo, altura(norte(p))); }
            if (punto(m, m) == 0) continue;
            const double h = altura(norte(unidad(m))); if (bajo > EstrellasMin && h < EstrellasMax && gusto > mejor) { mejor = gusto; mira = astros::rumbo(norte(unidad(m))) + l.costado * AlCostado; }
        }
        return mira;
    }
  public:
    double cuando; Astros a; double altoSol, altoLuna, rumbo;
    Mirada camara;
    V sol, luna, mediodia; // mediodia: dónde está el sol a esa hora, en promedio en el año
    double lunaE, noche, lunaTapa; // luz de la luna; cuánto es de noche, 0 a 1; cuánto aclara el cielo la luna

    Hora(double t, double lat, double lon, const Lugar &l, const std::vector<Linea> &lineas, const Datos &dato) : cuando(t), a(t, lon),
        altoSol(altura(Mirada(a.sideral, lat, 0)(a.sol))), altoLuna(altura(Mirada(a.sideral, lat, 0)(a.luna))), rumbo(dato("rumbo", elegir(Mirada(a.sideral, lat, 0), l, lineas))), camara(a.sideral, lat, rumbo),
        sol(camara(a.sol)), luna(camara(a.luna)), mediodia(camara(de(a.sideral, 0))), lunaE(altoLuna > -1 ? LunaLlena * std::pow(a.llena, LunaCurva) : 0), noche(entre(altoSol, {{-15, 1}, {-5, 0}})), lunaTapa(altoLuna > 0 ? a.llena : 0) {}
    bool mandaSol() const { return altoSol > SolManda; }
};
}
