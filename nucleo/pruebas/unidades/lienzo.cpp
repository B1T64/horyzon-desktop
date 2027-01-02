// SPDX-License-Identifier: GPL-3.0-only
// Los grupos sin bordes, contra un niri de mentira que cuenta tarde y redondea los lugares, como el de verdad.
#include "comun.hpp"
#include "ventanas/lienzo.hpp"
#include <algorithm>
#include <cmath>
using namespace horyzon;

namespace {
struct Niri {
    Carpeta c;
    Estado e;
    std::vector<json> avisos; // lo que todavía no contó
    std::vector<json> ordenes;
    Lienzo l = nuevo("niri.1");
    Lienzo nuevo(const std::string &sesion) { return {e, [this](const json &o) { return ordenar(o); }, c.r / "islas", sesion}; }
    Niri() { e.leer({{"WorkspacesChanged", {{"workspaces", {{{"id", 1}, {"idx", 1}, {"output", "X"}, {"is_active", true}, {"is_focused", true}, {"canvas", {{"x", 0}, {"y", 0}, {"zoom", 1}}}}}}}}}); }
    static json layout(double x, double y, double w, double h) { return {{"pos_in_scrolling_layout", nullptr}, {"tile_pos_in_workspace_view", nullptr}, {"window_size", {w, h}}, {"pos_in_canvas", {std::round(x), std::round(y)}}}; }
    void abrir(Id id, double x, double y, double w = 400, double h = 300) { e.leer({{"WindowOpenedOrChanged", {{"window", {{"id", id}, {"workspace_id", 1}, {"is_floating", false}, {"layout", layout(x, y, w, h)}}}}}}); l.revisar(); }
    void contar(Id id, double x, double y) { const auto &v = e.ventanas.at(id); e.leer({{"WindowLayoutsChanged", {{"changes", {{id, layout(x, y, v.ancho, v.alto)}}}}}}); }
    void soltar(Id id, double x, double y) { contar(id, x, y); l.revisar(); } // la persona la arrastró hasta ahí
    void llegar() { for (const auto &a : std::exchange(avisos, {})) { e.leer(a); l.revisar(); } }
    json ordenar(const json &o) {
        ordenes.push_back(o);
        const auto a = o["Action"].begin();
        if (a.key() != "PlaceWindowsOnCanvas") return {{"Ok", "Handled"}};
        for (const auto &w : a.value()["windows"]) {
            const auto &v = e.ventanas.at(w[0]);
            const auto tope = [](double x) { return std::clamp(x, -1e6, 1e6); }; // como el de niri: más lejos no deja
            avisos.push_back({{"WindowLayoutsChanged", {{"changes", {{v.id, layout(tope(w[1]), tope(w[2]), v.ancho, v.alto)}}}}}});
        }
        return {{"Ok", "Handled"}};
    }
    json isla(size_t i = 0) const { return l.resumen(1)["islas"].at(i); }
    size_t islas() const { return l.resumen(1)["islas"].size(); }
};
}

TEST_CASE("lienzo: una isla se hace con lo que se ve, se nombra y se deshace sin tocar las ventanas") {
    Niri n;
    n.abrir(1, 100, 100); n.abrir(2, 600, 100); n.abrir(3, 5000, 100);
    REQUIRE(n.l.juntar(1, {}));
    CHECK(n.isla()["cuantas"] == 2); CHECK(n.isla()["nombre"] == "Isla 1");
    CHECK(n.isla()["x"] < 100); CHECK(n.isla()["y"] < 100); CHECK(n.isla()["x"].get<double>() + n.isla()["ancho"].get<double>() > 1000);
    CHECK_FALSE(n.l.juntar(1, {})); // las que se ven ya tienen isla
    REQUIRE(n.l.juntar(1, {3})); CHECK(n.isla(1)["nombre"] == "Isla 2");
    n.l.nombrar(1, "Estudio"); CHECK(n.isla()["nombre"] == "Estudio");
    n.l.nombrar(1, ""); CHECK(n.isla()["nombre"] == "Estudio");
    n.l.deshacer(1); CHECK(n.islas() == 1);
    CHECK(n.ordenes.empty()); CHECK(n.l.resumen(1)["ventanas"].size() == 3);
    CHECK_FALSE(n.l.juntar(7, {})); CHECK_FALSE(n.l.juntar(1, {99}));
}

TEST_CASE("lienzo: soltar una ventana adentro la suma, y afuera la saca") {
    Niri n;
    n.abrir(1, 100, 100); n.abrir(2, 600, 100); n.abrir(3, 3000, 2000);
    n.l.juntar(1, {1, 2});
    n.soltar(3, 350, 150); CHECK(n.isla()["cuantas"] == 3);
    n.soltar(3, 360, 160); CHECK(n.isla()["cuantas"] == 3); // moverla adentro no la saca
    n.soltar(3, 3000, 2000); CHECK(n.isla()["cuantas"] == 2);
    n.soltar(2, 3000, -2000); CHECK(n.isla()["cuantas"] == 1);
    n.soltar(1, -4000, 0); CHECK(n.isla()["cuantas"] == 1); // la última se lleva la isla con ella
    n.abrir(4, -4000, 0); CHECK(n.isla()["cuantas"] == 1);  // abrirse encima no es soltarla
    n.l.juntar(1, {3}); n.soltar(1, 3000, 2000);            // salvo que caiga en otra
    CHECK(n.islas() == 1); CHECK(n.isla()["cuantas"] == 2);
}

TEST_CASE("lienzo: el dock se esconde solo si en la pantalla lo pisa una ventana") {
    Niri n;
    n.abrir(1, 800, 900);
    const auto tapa = [&] { return n.e.tapaDock(*n.e.enfocado()); };
    const auto mirar = [&](double x, double y, double zoom) { return n.e.leer({{"CanvasViewChanged", {{"workspace_id", 1}, {"x", x}, {"y", y}, {"zoom", zoom}}}}); };
    CHECK(tapa());
    CHECK(mirar(0, 900, 1)); CHECK_FALSE(tapa());       // cambió: hay que avisar a la interfaz
    CHECK_FALSE(mirar(10, 900, 1)); CHECK_FALSE(tapa()); // sigue igual: no se rehace nada
    CHECK(mirar(0, 0, 1)); CHECK(mirar(0, 0, .5)); CHECK_FALSE(tapa()); // de lejos queda a media pantalla
}

TEST_CASE("lienzo: mientras la arrastran sigue siendo de su isla; cerrada o en otro grupo, no") {
    Niri n;
    n.abrir(1, 100, 100); n.abrir(2, 600, 100);
    n.l.juntar(1, {1, 2});
    n.e.ventanas.at(2).escritorio = 0; n.e.ventanas.at(2).lugar.reset(); n.l.revisar(); CHECK(n.isla()["cuantas"] == 2);
    n.e.ventanas.at(2).escritorio = 9; CHECK(n.l.revisar()); CHECK(n.isla()["cuantas"] == 1);
    n.e.leer({{"WindowClosed", {{"id", 1}}}}); CHECK(n.l.revisar()); CHECK(n.islas() == 0);
}

TEST_CASE("lienzo: mover una isla lleva todas juntas, aunque niri cuente tarde") {
    CHECK(rc::check("no se desarma ni pierde ventanas", [] {
        Niri n;
        const int cuantas = *rc::gen::inRange(1, 6);
        for (int i = 1; i <= cuantas; ++i) n.abrir(i, *rc::gen::inRange(-3000, 3000), *rc::gen::inRange(-3000, 3000));
        n.abrir(50, 9000, 9000);
        std::set<Id> van; for (int i = 1; i <= cuantas; ++i) van.insert(i);
        RC_ASSERT(n.l.juntar(1, van));
        const auto antes = n.e.ventanas;
        const json r = n.isla();
        Punto a;
        for (int i = *rc::gen::inRange(1, 30); i; --i) {
            a = {*rc::gen::inRange(-40000, 40000) / 7., *rc::gen::inRange(-40000, 40000) / 7.};
            n.l.mover(1, {7, 7}); n.l.mover(1, a); // de varios juntos va el último
            n.ordenes.clear(); n.l.cumplir(); RC_ASSERT(n.ordenes.size() == 1);
            if (*rc::gen::arbitrary<bool>() && !n.avisos.empty()) { const json uno = n.avisos.front(); n.avisos.erase(n.avisos.begin()); n.e.leer(uno); n.l.revisar(); } // llega uno solo
            if (*rc::gen::inRange(0, 4) == 0) n.llegar();
        }
        n.llegar();
        RC_ASSERT(n.isla()["cuantas"].get<int>() == cuantas);
        for (int i = 1; i <= cuantas; ++i) {
            const Punto p = antes.at(i).lugar.value(), q = n.e.ventanas.at(i).lugar.value(); // NOLINT(bugprone-unchecked-optional-access)
            RC_ASSERT(std::abs(q.x - p.x - (a.x - r["x"].get<double>())) < 2); RC_ASSERT(std::abs(q.y - p.y - (a.y - r["y"].get<double>())) < 2);
        }
        RC_ASSERT(n.e.ventanas.at(50).lugar == antes.at(50).lugar);
    }));
}

TEST_CASE("lienzo: la vista va a donde se le pide, y una isla entra entera sin agrandarse") {
    Niri n;
    n.abrir(1, 0, 0); n.abrir(2, 9600, 5400);
    n.e.leer({{"CanvasViewChanged", {{"workspace_id", 1}, {"x", 100}, {"y", 100}, {"zoom", .5}}}});
    n.l.mirar(1, {1000, 500}, false); n.l.cumplir();
    CHECK(n.ordenes.back() == ordenes::vista(1, {1000 - 1920, 500 - 1080, .5}, false));
    const auto muestra = [&](Id isla) {
        n.l.verIsla(isla);
        const json v = n.ordenes.back()["Action"]["SetCanvasView"], i = n.isla(isla - 1);
        const double z = v["zoom"], x = v["x"], y = v["y"];
        CHECK(z <= 1);
        CHECK(i["x"] > x); CHECK(i["y"] > y); CHECK(i["x"].get<double>() + i["ancho"].get<double>() < x + 1920 / z); CHECK(i["y"].get<double>() + i["alto"].get<double>() < y + 1080 / z);
        return z;
    };
    n.l.juntar(1, {1}); CHECK(muestra(1) == 1);
    const auto pedida = [&] { const json v = n.ordenes.back()["Action"]["SetCanvasView"]; return Camara{v["x"], v["y"], v["zoom"]}; };
    const auto llega = [&](Camara c) { n.e.leer({{"CanvasViewChanged", {{"workspace_id", 1}, {"x", c.x}, {"y", c.y}, {"zoom", c.zoom}}}}); };
    n.l.verTodo(1); const Camara lejos = pedida(); CHECK(lejos.zoom < .25);
    llega(lejos); n.l.verTodo(1); CHECK(pedida().x == 100); CHECK(pedida().zoom == .5); // de nuevo: vuelve a donde estaba
    llega(lejos); const size_t van = n.ordenes.size(); n.l.verTodo(1); CHECK(n.ordenes.size() == van); // sin a dónde volver, no hace nada
    n.l.juntar(1, {1, 2}); n.l.verIsla(2); CHECK(n.ordenes.back()["Action"]["SetCanvasView"]["zoom"] < .25);
}

TEST_CASE("lienzo: las islas aguantan que se reinicie el motor, pero no pasan a otra sesión") {
    Niri n;
    n.abrir(1, 0, 0); n.abrir(2, 500, 0);
    n.l.juntar(1, {1, 2}); n.l.nombrar(1, "Estudio");
    auto otro = n.nuevo("niri.1"); otro.revisar();
    CHECK(otro.resumen(1)["islas"].at(0)["nombre"] == "Estudio"); CHECK(otro.resumen(1)["islas"].at(0)["cuantas"] == 2);
    auto ajeno = n.nuevo("niri.2"); ajeno.revisar(); CHECK(ajeno.resumen(1)["islas"].empty());
    for (const char *roto : {"", "{", "[]", R"({"sesion":7})", R"({"sesion":"niri.1"})", R"({"sesion":"niri.1","islas":[{"nombre":7}]})"}) { CAPTURE(roto); n.c.escribir("islas", roto); auto l = n.nuevo("niri.1"); CHECK(l.resumen(1)["islas"].empty()); }
}

TEST_CASE("lienzo: una isla mandada más allá del borde del plano queda apoyada ahí, entera") {
    for (const auto &[x, y] : {std::pair{2e6, 0.}, {-2e6, 5e9}, {0., -1e18}}) {
        CAPTURE(x); CAPTURE(y);
        Niri n;
        n.abrir(1, 100, 100); n.abrir(2, 900, 400); n.abrir(3, 1700, 100);
        REQUIRE(n.l.juntar(1, {1, 2, 3}));
        for (int i = 0; i < 2; ++i) { n.l.mover(1, {x, y}); n.l.cumplir(); n.llegar(); } // la segunda vez ya está en el borde
        REQUIRE(n.islas() == 1); CHECK(n.isla()["cuantas"] == 3);
        const auto p = [&](Id v) { return n.e.ventanas.at(v).lugar.value_or(Punto{}); };
        CHECK(p(2).x - p(1).x == 800); CHECK(p(2).y - p(1).y == 300); CHECK(p(3).x - p(1).x == 1600);
        n.l.mover(1, {0, 0}); n.l.cumplir(); n.llegar(); // y se puede traer de vuelta
        CHECK(n.isla()["cuantas"] == 3); CHECK(std::abs(n.isla()["x"].get<double>()) <= 1);
    }
}
