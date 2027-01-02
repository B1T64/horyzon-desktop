// SPDX-License-Identifier: GPL-3.0-only
// El reparto de la pantalla entre las ventanas, el que usa niri (nucleo/src/reparto).
#include "comun.hpp"
#include "reparto/arbol.hpp"
#include <numeric>
using namespace horyzon::reparto;

namespace {
constexpr Lugar pantalla{0, 0, 1600, 900};
using Cuatro = std::array<double, 4>;
std::vector<Cuatro> numeros(const Arbol &a, double hueco = 0) {
    std::vector<Cuatro> v;
    for (const auto &l : a.lugares(pantalla, hueco)) v.push_back({l.x, l.y, l.ancho, l.alto});
    return v;
}
Arbol espiral(int cuantas) {
    Arbol a;
    std::vector<int> eran;
    for (int i = 0; i < cuantas; ++i) { eran.push_back(nueva); a.poner(eran, false, pantalla, 0); eran[i] = i; }
    return a;
}
}

TEST_CASE("reparto: en espiral, cada una nueva se queda con la mitad de la última") {
    CHECK(numeros(espiral(5)) == std::vector<Cuatro>{{0, 0, 800, 900}, {800, 0, 800, 450}, {800, 450, 400, 450}, {1200, 450, 400, 225}, {1200, 675, 400, 225}});
    Arbol a = espiral(3);
    a.poner(std::vector{nueva, 0, 1, 2}, false, pantalla, 0); // una antes que todas parte a la primera
    CHECK(numeros(a) == std::vector<Cuatro>{{0, 0, 800, 450}, {0, 450, 800, 450}, {800, 0, 800, 450}, {800, 450, 800, 450}});
}

TEST_CASE("reparto: al cerrar una, la otra mitad se queda con su lugar") {
    Arbol a = espiral(3);
    a.poner(std::vector{0, 2}, false, pantalla, 0);
    CHECK(numeros(a) == std::vector<Cuatro>{{0, 0, 800, 900}, {800, 0, 800, 900}});
    a.poner(std::vector{1}, false, pantalla, 0);
    CHECK(numeros(a) == std::vector<Cuatro>{{0, 0, 1600, 900}});
    a.poner({}, false, pantalla, 0);
    CHECK(numeros(a).empty());
    CHECK(a.cuantas() == 0);
}

TEST_CASE("reparto: los cuadros son parejos, y un borde movido queda hasta que entra o sale una") {
    Arbol a;
    const std::vector<Cuatro> tres{{0, 0, 800, 900}, {800, 0, 800, 450}, {800, 450, 800, 450}};
    a.poner(std::vector(3, nueva), true, pantalla, 0);
    CHECK(numeros(a) == tres);
    REQUIRE(a.arrastrar(0, Lado::Derecha, 160, pantalla, 0));
    a.poner(std::vector{2, 1, 0}, true, pantalla, 0); // cambiar el orden no mueve los lugares
    CHECK(numeros(a)[0] == Cuatro{0, 0, 960, 900});
    a.emparejar();
    a.poner(std::vector{0, 1, 2}, true, pantalla, 0);
    CHECK(numeros(a) == tres);
    CHECK(a.conUnaMas(pantalla, 0).size() == 4);
    CHECK(a.despuesDe(2, pantalla, 0).x == 800);
    a.poner(std::vector{0, 1, 2}, false, pantalla, 0); // pasar a la espiral empieza de cero
    CHECK(numeros(a) == numeros(espiral(3)));
    CHECK(a.conUnaMas(pantalla, 0).empty());
}

TEST_CASE("reparto: bordes y vecinos") {
    Arbol a = espiral(3);
    CHECK_FALSE(a.arrastrar(0, Lado::Izquierda, 100, pantalla, 0)); // ese es el borde de la pantalla
    REQUIRE(a.arrastrar(2, Lado::Izquierda, -160, pantalla, 0));
    REQUIRE(a.arrastrar(1, Lado::Abajo, 90, pantalla, 0));
    CHECK(numeros(a) == std::vector<Cuatro>{{0, 0, 640, 900}, {640, 0, 960, 540}, {640, 540, 960, 360}});
    std::vector<std::optional<Lugar>> l;
    for (const auto &x : a.lugares(pantalla, 0)) l.emplace_back(x);
    CHECK(vecino(l, 0, Lado::Derecha) == 1); // de las dos, la que comparte más borde
    CHECK(vecino(l, 2, Lado::Izquierda) == 0);
    CHECK(vecino(l, 2, Lado::Arriba) == 1);
    CHECK(vecino(l, 1, Lado::Abajo) == 2);
    CHECK_FALSE(vecino(l, 2, Lado::Abajo));
    l[1].reset();
    CHECK(vecino(l, 0, Lado::Derecha) == 2);
    CHECK_FALSE(vecino(l, 1, Lado::Abajo)); // la que no tiene lugar no tiene vecinas
    REQUIRE(a.arrastrar(0, Lado::Derecha, -5000, pantalla, 0));
    CHECK(numeros(a)[0][2] == 80); // nunca menos de un 5 %
}

TEST_CASE("reparto: una pantalla que cambia un poco de forma no da vuelta las ventanas; si se para, sí") {
    Arbol a = espiral(2);
    const std::vector dos{0, 1};
    a.poner(dos, false, {0, 0, 1000, 1200}, 0);
    CHECK(a.lugares({0, 0, 1000, 1200}, 0)[1].x == 500);
    a.poner(dos, false, {0, 0, 900, 1600}, 0);
    CHECK(a.lugares({0, 0, 900, 1600}, 0)[1].y == 800);
}

TEST_CASE("reparto: con cualquier historia, nadie se pisa ni se sale") {
    CHECK(rc::check("abrir, cerrar y mover al azar", [] {
        Arbol a;
        int hay = 0;
        bool cuadros = *rc::gen::arbitrary<bool>();
        const double hueco = *rc::gen::inRange(0, 20);
        for (const int que : *rc::gen::container<std::vector<int>>(rc::gen::inRange(0, 7))) {
            std::vector<int> eran(size_t(hay), 0);
            std::iota(eran.begin(), eran.end(), 0);
            const auto donde = [&] { return eran.begin() + *rc::gen::inRange(0, hay + 1); };
            if (que <= 2 && hay < 24) eran.insert(donde(), nueva);
            else if (que == 3 && hay) eran.erase(eran.begin() + *rc::gen::inRange(0, hay));
            else if (que == 4 && hay) a.arrastrar(*rc::gen::inRange(0, hay), Lado(*rc::gen::inRange(0, 4)), *rc::gen::inRange(-300, 300), pantalla, hueco);
            else if (que == 5) cuadros = !cuadros;
            else if (que == 6) a.emparejar();
            a.poner(eran, cuadros, pantalla, hueco);
            hay = int(eran.size());
            const auto l = a.lugares(pantalla, hueco);
            RC_ASSERT(int(l.size()) == hay);
            RC_ASSERT(a.cuantas() == hay);
            constexpr double poco = 1e-6, chica = 30; // tan adentro que ya no queda nada para repartir
            for (size_t i = 0; i < l.size(); ++i) {
                RC_ASSERT(l[i].ancho >= 1 && l[i].alto >= 1);
                if (l[i].ancho < chica || l[i].alto < chica) continue;
                RC_ASSERT(l[i].x >= -poco && l[i].y >= -poco && l[i].x + l[i].ancho <= pantalla.ancho + poco && l[i].y + l[i].alto <= pantalla.alto + poco);
                for (size_t j = 0; j < i; ++j)
                    RC_ASSERT(l[j].x + l[j].ancho <= l[i].x + poco || l[i].x + l[i].ancho <= l[j].x + poco || l[j].y + l[j].alto <= l[i].y + poco || l[i].y + l[i].alto <= l[j].y + poco);
            }
        }
    }));
}
