// SPDX-License-Identifier: GPL-3.0-only
// El reparto en Hyprland contra un árbol de mentira que parte en dos, como el suyo (dwindle).
#include "comun.hpp"
#include "ventanas/compositor.hpp"
#include "ventanas/grupos.hpp"
#include <cmath>
#include <map>
#include <memory>
#include <sstream>
using namespace horyzon;

namespace {
struct Caja { double x, y, w, h; };
struct Nodo { Nodo *padre = nullptr; std::unique_ptr<Nodo> a, b; bool alLado = true; double parte = .5; Id ventana = 0; };
class Arbol {
public:
    explicit Arbol(const std::vector<Id> &vs) { for (const Id v : vs) { entrar(v, "r"); foco_ = v; } }
    void hacer(const std::string &orden) {
        std::istringstream s(orden);
        std::string d, que, x, y;
        s >> d >> que >> x >> y;
        const auto cual = [&] { return Id(std::stoull(x.substr(x.find("0x")), nullptr, 16)); };
        if (que == "focuswindow") foco_ = cual();
        else if (que == "layoutmsg") lado_ = y;
        else if (que == "setfloating") salir(cual());
        else if (que == "settiled") entrar(cual(), std::exchange(lado_, "r"));
        else if (que == "splitratio") { auto *n = hoja(raiz_.get(), foco_); REQUIRE(n); REQUIRE(n->padre); n->padre->parte = std::stod(y) / 2; }
        else FAIL("orden que no conozco: " << orden);
    }
    std::map<Id, Caja> cajas() const { std::map<Id, Caja> r; medir(raiz_.get(), {0, 0, 1, 1}, r); return r; }
    Id foco() const { return foco_; }

private:
    static Nodo *hoja(Nodo *n, Id v) { if (!n) return nullptr; if (!n->a) return n->ventana == v ? n : nullptr; auto *i = hoja(n->a.get(), v); return i ? i : hoja(n->b.get(), v); }
    std::unique_ptr<Nodo> &dueno(Nodo *n) { return !n->padre ? raiz_ : n->padre->a.get() == n ? n->padre->a : n->padre->b; }
    void entrar(Id v, const std::string &lado) {
        auto nueva = std::make_unique<Nodo>();
        nueva->ventana = v;
        if (!raiz_) { raiz_ = std::move(nueva); return; }
        Nodo *al = hoja(raiz_.get(), foco_);
        REQUIRE(al);
        auto &lugar = dueno(al);
        auto corte = std::make_unique<Nodo>();
        corte->padre = al->padre; corte->alLado = lado == "r";
        al->padre = nueva->padre = corte.get();
        corte->a = std::move(lugar); corte->b = std::move(nueva);
        lugar = std::move(corte);
    }
    void salir(Id v) {
        Nodo *n = hoja(raiz_.get(), v);
        REQUIRE(n);
        if (!n->padre) { raiz_.reset(); return; }
        Nodo *p = n->padre;
        auto otro = std::move(p->a.get() == n ? p->b : p->a);
        otro->padre = p->padre;
        dueno(p) = std::move(otro);
    }
    static void medir(const Nodo *n, Caja c, std::map<Id, Caja> &r) {
        if (!n) return;
        if (!n->a) { r[n->ventana] = c; return; }
        const double w = c.w * n->parte, h = c.h * n->parte;
        medir(n->a.get(), n->alLado ? Caja{c.x, c.y, w, c.h} : Caja{c.x, c.y, c.w, h}, r);
        medir(n->b.get(), n->alLado ? Caja{c.x + w, c.y, c.w - w, c.h} : Caja{c.x, c.y + h, c.w, c.h - h}, r);
    }
    std::unique_ptr<Nodo> raiz_;
    std::string lado_ = "r";
    Id foco_ = 0;
};
bool igual(double a, double b) { return std::abs(a - b) < .002; } // las órdenes van con cuatro decimales

void probar(const std::vector<Id> &antes, const std::vector<Id> &orden, const std::string &forma, const std::vector<double> &pedidas, Id foco) {
    Arbol a(antes);
    for (const auto &o : hyprland::Reparto{orden, forma, pedidas, foco}.ordenes()) a.hacer(o);
    const auto cajas = a.cajas();
    const auto filas = Grupos::columnas(forma.empty() ? "grilla" : forma, int(orden.size()));
    const auto ps = pedidas.empty() ? hyprland::partes(forma, int(orden.size())) : pedidas;
    RC_ASSERT(cajas.size() == orden.size());
    RC_ASSERT(a.foco() == foco);
    size_t i = 0;
    double x = 0;
    for (size_t c = 0; c < filas.size(); x += ps[c++])
        for (int f = 0; f < filas[c]; ++f, ++i) {
            const Caja &q = cajas.at(orden[i]);
            RC_ASSERT(igual(q.x, x) && igual(q.w, ps[c]) && igual(q.h, 1. / filas[c]) && igual(q.y, double(f) / filas[c]));
        }
}
}

TEST_CASE("Hyprland: sin elegir nada, cuadros parejos y no la espiral") {
    CHECK(hyprland::partes("", 4) == std::vector{.5, .5});
    CHECK(rc::check("cualquier cantidad de ventanas, en cualquier orden, queda en columnas exactas", [] {
        const int n = *rc::gen::inRange(1, 13);
        std::vector<Id> antes;
        for (int i = 1; i <= n; ++i) antes.push_back(Id(i) * 16);
        const auto orden = *rc::gen::map(rc::gen::container<std::vector<int>>(size_t(n), rc::gen::inRange(0, 1000)), [&](const std::vector<int> &p) {
            auto o = antes;
            for (size_t i = 0; i < o.size(); ++i) std::swap(o[i], o[size_t(p[i]) % o.size()]);
            return o;
        });
        const std::string forma = *rc::gen::element<std::string>("", "grilla", "lado", "principal");
        const size_t columnas = Grupos::columnas(forma.empty() ? "grilla" : forma, n).size();
        std::vector<double> partes;
        if (*rc::gen::arbitrary<bool>()) {
            double suma = 0;
            for (size_t i = 0; i < columnas; ++i) suma += partes.emplace_back(*rc::gen::inRange(10, 30));
            for (auto &p : partes) p /= suma;
        }
        probar(antes, orden, forma, partes, orden[size_t(*rc::gen::inRange(0, n))]);
    }));
}

TEST_CASE("Hyprland: lo que no sabe hacer no manda ninguna orden") {
    hyprland::Traductor t;
    for (const char *que : {"ScreenshotWindow", "MoveWorkspaceToIndex", "ToggleWindowZoomInventado"}) CHECK(t.ordenes(ordenes::accion(que, {{"id", 7}})).empty());
    CHECK(t.ordenes(ordenes::accion("ToggleWindowZoom", {{"id", 7}})) == std::vector<std::string>{"dispatch focuswindow address:0x7", "dispatch fullscreen 1"});
}
