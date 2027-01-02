// SPDX-License-Identifier: GPL-3.0-only
#include "reparto/arbol.hpp"
#include <algorithm>
#include <array>
#include <cmath>
#include <utility>

namespace horyzon::reparto {
namespace {
constexpr double parteMinima = 0.05; // cada mitad conserva al menos esto
constexpr double giro = 1.3; // cuánto más largo tiene que ser el otro lado para partir al revés algo ya partido
constexpr double mismoBorde = 0.5; // dos bordes más cerca que esto están a la misma distancia

bool acostado(const Lugar &l) { return l.ancho > l.alto; }
double largo(const Lugar &l, bool alLado, double hueco) { return std::max(2., (alLado ? l.ancho : l.alto) - hueco); }

std::array<Lugar, 2> mitades(const Lugar &l, bool alLado, double parte, double hueco) {
    const double todo = largo(l, alLado, hueco), primera = std::clamp(todo * parte, 1., todo - 1.);
    Lugar a = l, b = l;
    if (alLado) {
        a.ancho = primera;
        b.ancho = todo - primera;
        b.x = std::max(l.x, l.x + l.ancho - b.ancho);
    } else {
        a.alto = primera;
        b.alto = todo - primera;
        b.y = std::max(l.y, l.y + l.alto - b.alto);
    }
    return {a, b};
}

struct Girado { double empieza, termina, arriba, abajo; };
Girado girar(const Lugar &l, Lado lado) { // de modo que el lado que se busca sea siempre el derecho
    const double derecha = l.x + l.ancho, abajo = l.y + l.alto;
    switch (lado) {
    case Lado::Izquierda: return {-derecha, -l.x, l.y, abajo};
    case Lado::Abajo: return {l.y, abajo, l.x, derecha};
    case Lado::Arriba: return {-abajo, -l.y, l.x, derecha};
    case Lado::Derecha: break;
    }
    return {l.x, derecha, l.y, abajo};
}
}

int Arbol::sumar(const Nudo &n) {
    nudos_.push_back(n);
    return int(nudos_.size()) - 1;
}

template <class F> void Arbol::cada(int cual, F &&f) {
    if (nudos_[cual].esVentana()) { f(nudos_[cual].ventana); return; }
    for (const int m : nudos_[cual].mitades) cada(m, f);
}

int Arbol::ventanasEn(int cual) const {
    const Nudo &n = nudos_[cual];
    return n.esVentana() ? 1 : ventanasEn(n.mitades[0]) + ventanasEn(n.mitades[1]);
}

int Arbol::cuantas() const { return raiz_ < 0 ? 0 : ventanasEn(raiz_); }

// Partes del mismo largo, una después de la otra.
int Arbol::linea(std::span<const int> partes, bool alLado, double largo, double hueco) {
    const auto n = double(partes.size());
    const double cada = std::max(1., (largo - hueco * (n - 1)) / n);
    std::vector<double> cortes;
    for (size_t i = 1; i < partes.size(); ++i) {
        cortes.push_back(std::clamp(cada / std::max(2., largo - hueco), 0., 1.));
        largo -= cada + hueco;
    }
    int resto = partes.back();
    for (size_t i = cortes.size(); i-- > 0;) resto = sumar({.mitades = {partes[i], resto}, .alLado = alLado, .parte = cortes[i]});
    return resto;
}

// Tantas filas como ventanas en cada una, o casi; las primeras tienen menos ventanas y más grandes.
void Arbol::armarCuadros(int cuantas, const Lugar &pantalla, double hueco) {
    nudos_.clear();
    raiz_ = nueva;
    if (!cuantas) return;
    const int filas = int(std::ceil(std::sqrt(double(cuantas))));
    const bool alLado = acostado(pantalla);
    const double largo = alLado ? pantalla.ancho : pantalla.alto, otro = alLado ? pantalla.alto : pantalla.ancho;
    std::vector<int> armadas;
    for (int f = 0, v = 0; f < filas; ++f) {
        std::vector<int> fila;
        const int lleva = cuantas / filas + (f >= filas - cuantas % filas ? 1 : 0);
        fila.reserve(size_t(lleva));
        for (int i = 0; i < lleva; ++i) fila.push_back(sumar({.ventana = v++}));
        armadas.push_back(linea(fila, !alLado, otro, hueco));
    }
    raiz_ = linea(armadas, alLado, largo, hueco);
}

// Copia lo que sigue abierto. Si de un lugar partido se va una mitad, la otra se queda con todo.
int Arbol::quedan(const std::vector<Nudo> &antes, int cual) {
    Nudo n = antes[cual];
    if (n.esVentana()) return n.ventana < 0 ? nueva : sumar(n);
    const int a = quedan(antes, n.mitades[0]), b = quedan(antes, n.mitades[1]);
    if (a < 0 || b < 0) return a < 0 ? b : a;
    n.mitades[0] = a;
    n.mitades[1] = b;
    return sumar(n);
}

void Arbol::partir(int ventana, int nuevaVentana, bool antes) {
    const auto donde = std::ranges::find_if(nudos_, [&](const Nudo &n) { return n.esVentana() && n.ventana == ventana; }) - nudos_.begin();
    int a = sumar({.ventana = ventana}), b = sumar({.ventana = nuevaVentana});
    if (antes) std::swap(a, b);
    nudos_[size_t(donde)] = {.mitades = {a, b}};
}

// Elige para qué lado se parte cada lugar. Uno ya partido gira solo si cambió claramente de forma: agrandar un poco no mueve todo.
void Arbol::orientar(int cual, const Lugar &lugar, double hueco) {
    if (nudos_[cual].esVentana()) return;
    Nudo &n = nudos_[cual];
    if (!n.alLado) n.alLado = acostado(lugar);
    else n.alLado = *n.alLado ? lugar.alto <= lugar.ancho * giro : lugar.ancho > lugar.alto * giro;
    const auto partes = mitades(lugar, *n.alLado, n.parte, hueco);
    for (const int i : {0, 1}) orientar(n.mitades[i], partes[i], hueco);
}

// Le da a cada ventana su número nuevo y saca las que se cerraron.
void Arbol::numerar(std::span<const int> ahora) {
    if (raiz_ < 0) return;
    int orden = 0;
    cada(raiz_, [&](int &v) { v = ahora[orden++]; });
    const auto antes = std::exchange(nudos_, {});
    raiz_ = quedan(antes, raiz_);
}

void Arbol::abrir(std::span<const int> eran, int habia) {
    for (int i = 0; i < int(eran.size()); ++i) {
        if (eran[i] >= 0 && eran[i] < habia) continue;
        if (raiz_ < 0) { raiz_ = sumar({.ventana = i}); continue; }
        if (i > 0) { partir(i - 1, i, false); continue; }
        int primera = nueva;
        cada(raiz_, [&](int &v) { if (primera < 0) primera = v; });
        partir(primera, i, true);
    }
}

void Arbol::poner(std::span<const int> eran, bool cuadros, const Lugar &pantalla, double hueco) {
    const bool otroModo = cuadros_ != cuadros;
    if (otroModo) { nudos_.clear(); raiz_ = nueva; }
    cuadros_ = cuadros;
    const int habia = cuantas(), hay = int(eran.size());
    std::vector<int> ahora(size_t(habia), nueva); // de cada una de antes, qué número tiene ahora
    for (int i = 0; i < hay; ++i) if (eran[i] >= 0 && eran[i] < habia) ahora[eran[i]] = i;
    const bool mismas = habia == hay && !std::ranges::contains(ahora, nueva);
    const bool iguales = mismas && !otroModo && ancho_ == pantalla.ancho && alto_ == pantalla.alto;
    ancho_ = pantalla.ancho;
    alto_ = pantalla.alto;
    if (cuadros && !iguales) { armarCuadros(hay, pantalla, hueco); return; }

    numerar(ahora);
    abrir(eran, habia);
    // Las que solo cambiaron de orden se intercambian los lugares.
    if (raiz_ >= 0) {
        int orden = 0;
        cada(raiz_, [&](int &v) { v = orden++; });
        if (!cuadros && !iguales) orientar(raiz_, pantalla, hueco);
    }
}

void Arbol::repartir(int cual, const Lugar &lugar, double hueco, std::vector<Lugar> &salen) const {
    const Nudo &n = nudos_[cual];
    if (n.esVentana()) { salen.push_back(lugar); return; }
    const auto partes = mitades(lugar, n.alLado.value_or(acostado(lugar)), n.parte, hueco);
    for (const int i : {0, 1}) repartir(n.mitades[i], partes[i], hueco, salen);
}

std::vector<Lugar> Arbol::lugares(const Lugar &pantalla, double hueco) const {
    std::vector<Lugar> salen;
    if (raiz_ >= 0) repartir(raiz_, pantalla, hueco, salen);
    return salen;
}

std::vector<Lugar> Arbol::conUnaMas(const Lugar &pantalla, double hueco) const {
    if (!cuadros_) return {};
    Arbol otro;
    otro.armarCuadros(cuantas() + 1, pantalla, hueco);
    return otro.lugares(pantalla, hueco);
}

Lugar Arbol::despuesDe(int cual, const Lugar &pantalla, double hueco) const {
    const auto donde = size_t(std::max(0, cual));
    if (const auto l = conUnaMas(pantalla, hueco); !l.empty()) return donde + 1 < l.size() ? l[donde + 1] : pantalla;
    const auto l = lugares(pantalla, hueco);
    return donde < l.size() ? mitades(l[donde], acostado(l[donde]), 0.5, hueco)[1] : pantalla;
}

bool Arbol::arrastrarEn(int cual, int orden, Lado lado, double cuanto, const Lugar &lugar, double hueco) {
    if (nudos_[cual].esVentana()) return false;
    Nudo &n = nudos_[cual];
    const bool alLado = n.alLado.value_or(acostado(lugar));
    const int primeras = ventanasEn(n.mitades[0]), mitad = orden >= primeras ? 1 : 0;
    // Primero los bordes de más adentro.
    if (arrastrarEn(n.mitades[mitad], orden - mitad * primeras, lado, cuanto, mitades(lugar, alLado, n.parte, hueco)[mitad], hueco)) return true;
    const Lado queMueve = alLado ? (mitad ? Lado::Izquierda : Lado::Derecha) : (mitad ? Lado::Arriba : Lado::Abajo);
    if (lado != queMueve) return false;
    n.parte = std::clamp(n.parte + cuanto / largo(lugar, alLado, hueco), parteMinima, 1 - parteMinima);
    return true;
}

bool Arbol::arrastrar(int cual, Lado lado, double cuanto, const Lugar &pantalla, double hueco) {
    return raiz_ >= 0 && arrastrarEn(raiz_, cual, lado, cuanto, pantalla, hueco);
}

void Arbol::emparejar() {
    if (cuadros_) { ancho_ = alto_ = 0; return; } // la próxima vez se arman de nuevo
    for (Nudo &n : nudos_) n.parte = 0.5;
}

std::optional<int> vecino(std::span<const std::optional<Lugar>> lugares, int desde, Lado lado) {
    if (desde < 0 || size_t(desde) >= lugares.size()) return {};
    const auto &mio = lugares[desde];
    if (!mio) return {};
    struct Candidato { int cual; double distancia, borde; };
    std::optional<Candidato> mejor;
    const auto gana = [&](const Candidato &c) {
        if (!mejor || c.distancia < mejor->distancia - mismoBorde) return true;
        return c.distancia < mejor->distancia + mismoBorde && c.borde > mejor->borde;
    };
    const Girado yo = girar(*mio, lado);
    for (int i = 0; i < int(lugares.size()); ++i) {
        const auto &suyo = lugares[i];
        if (i == desde || !suyo) continue;
        const Girado otro = girar(*suyo, lado);
        const Candidato c{i, otro.empieza - yo.termina, std::min(otro.abajo, yo.abajo) - std::max(otro.arriba, yo.arriba)};
        if (c.distancia >= -mismoBorde && c.borde > 0 && gana(c)) mejor = c;
    }
    return mejor ? std::optional(mejor->cual) : std::nullopt;
}
}
