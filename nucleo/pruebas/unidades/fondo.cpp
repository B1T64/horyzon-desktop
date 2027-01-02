// SPDX-License-Identifier: GPL-3.0-only
#include "comun.hpp"
#include "astros.hpp"
#include "erosion.hpp"
#include "lugar.hpp"
#include <random>

TEST_CASE("Astros: el sol, la luna y las estrellas están donde dicen los almanaques") {
    using namespace astros;
    const auto separados = [](V a, V b) { return std::acos(std::clamp(punto(a, b), -1., 1.)) / grado; };
    // Meeus, ejemplo 47.a: la luna el 12-4-1992 a las 0. Eclipses de 2026: de luna el 3-3 (11:34) y de sol el 12-8 (17:46).
    CHECK(separados(Astros(703036800, 0).luna, de(134.688, 13.768)) < .3);
    CHECK(Astros(1772537640, 0).llena > .9998);
    CHECK(separados(Astros(1786556760, 0).luna, Astros(1786556760, 0).sol) < 1.3);
    // Solsticio de diciembre de 2026: en Buenos Aires el mediodía solar es cerca de las 12:52 y el sol pasa a 78,8 grados.
    const Astros v(1797868320, -58.4); const Mirada m(v.sideral, -34.6, 0);
    CHECK(altura(m(v.sol)) == Approx(78.8).margin(.3));
    // La estrella polar queda al norte y a la altura de la latitud; mirando hacia ella, en el medio de la foto.
    const Mirada n(v.sideral, 40, 0); const V polar = n(de(37.95, 89.26));
    CHECK(altura(polar) == Approx(40).margin(.8)); CHECK(std::abs(rumbo(polar)) < 1.1);
    CHECK(rc::check("girar la cámara no cambia la altura, y el rumbo queda en el medio", [] {
        const double r = *rc::gen::inRange(-170, 170), lat = *rc::gen::inRange(-80, 80), s = *rc::gen::inRange(0, 360);
        const V e = de(*rc::gen::inRange(0, 360), *rc::gen::inRange(-80, 80)); const V a = Mirada(s, lat, 0)(e), b = Mirada(s, lat, r)(e);
        RC_PRE(altura(a) < 89 && altura(a) > -89); // justo arriba no hay rumbo
        RC_ASSERT(std::abs(altura(a) - altura(b)) < 1e-6); RC_ASSERT(std::abs(cose(rumbo(a) - r) - cose(rumbo(b))) < 1e-6);
    }));
}

TEST_CASE("Erosión: toda el agua llega al mar, nada explota y las cumbres quedan") {
    CHECK(rc::check("con cualquier relieve", [](uint32_t semilla) {
        constexpr int n = 64; constexpr double celda = .5; std::mt19937 g(semilla); erosion::Alturas piso(size_t(n * n));
        const float mar = float(g() % 100) / 100.F; for (float &x : piso) x = float(g() % 10000) / 5000.F - mar;
        erosion::Alturas h = piso; erosion::Cuenca c(piso, n, celda); c.llenar(h);
        std::vector<int> turno(piso.size(), -1); for (size_t i = 0; i < c.orden.size(); ++i) turno[size_t(c.orden[i])] = int(i);
        for (size_t i = 0; i < piso.size(); ++i) {
            const int j = c.destino(i), x = int(i) % n, y = int(i) / n; const bool salida = piso[i] <= 0 || !x || !y || x == n - 1 || y == n - 1;
            RC_ASSERT(salida || turno[i] >= 0); RC_ASSERT(salida == (j < 0));
            if (j >= 0) { RC_ASSERT(turno[size_t(j)] < turno[i]); RC_ASSERT(h[size_t(j)] <= h[i]); } // baja, y nunca da vueltas
        }
        const erosion::Alturas r = erosion::gastar(piso, n, n * celda);
        for (size_t i = 0; i < r.size(); ++i) { RC_ASSERT(std::isfinite(r[i])); RC_ASSERT(r[i] <= 2.01F); if (piso[i] <= 0) RC_ASSERT(r[i] == piso[i]); }
    }));
    constexpr int n = 256; erosion::Alturas cono(size_t(n * n)); for (int y = 0; y < n; ++y) for (int x = 0; x < n; ++x) cono[size_t(y * n + x)] = float(2 - std::hypot(x - 128, y - 128) * .018);
    const erosion::Alturas r = erosion::gastar(cono, n, 64);
    CHECK(*std::ranges::max_element(r) > 1.2F); // la montaña sigue ahí
    double distinto = 0; for (size_t i = 0; i < r.size(); ++i) distinto = std::max(distinto, double(std::abs(r[i] - cono[i]))); CHECK(distinto > .1); // y el agua hizo algo
    CHECK(r == erosion::gastar(cono, n, 64)); // la misma semilla da siempre el mismo lugar
}

TEST_CASE("Lugar: lo pedido manda, y la misma semilla da lo mismo") {
    using namespace lugar;
    const Lugar a(77, {}), b(77, {}), otro(78, {}); CHECK(a.x == b.x); CHECK(a.cubre == b.cubre); CHECK(a.x != otro.x);
    const Lugar mar(77, Datos{{{"lugar", Mar}, {"nubes", Despejado}}}); CHECK(mar.forma == Mar); CHECK(mar.cubre == 0); CHECK(mar.x == a.x);
    const Hora h(1797868320, -34.6, -58.4, a, {}, {}); CHECK(std::abs(std::remainder(astros::rumbo(Mirada(h.a.sideral, -34.6, 0)(h.a.sol)) - h.rumbo, 360)) < 31); // de día, el sol entra en la foto
}

TEST_CASE("Lugar: salen todos los lugares y todos los climas, cada uno donde va") {
    using namespace lugar;
    double suma = 0; for (const Datos_forma &q : formas) { suma += q.peso; double c = 0; for (const double x : q.climas) c += x; CHECK(std::abs(c - 1) < 1e-9); } CHECK(std::abs(suma - 1) < 1e-9);
    std::array<int, Formas> van{}; std::array<int, Climas> climasVan{};
    for (uint64_t s = 1; s <= 3000; ++s) { const Lugar l(s, {}); ++van[size_t(l.forma)]; ++climasVan[size_t(l.clima)]; REQUIRE(l.f.climas[size_t(l.clima)] > 0); REQUIRE(l.sobre > 0); } // nada de palmeras en el hielo
    for (size_t i = 0; i < van.size(); ++i) CHECK(std::abs(van[i] / (3000 * formas[i].peso) - 1) < .35);
    for (const int n : climasVan) CHECK(n > 60);
    const Lugar raro(5, Datos{{{"lugar", 99}, {"clima", -3}}}); CHECK(raro.forma == Acantilado); CHECK(raro.clima == Templado); // un número que no existe no rompe nada
}

TEST_CASE("Lo que cae: las gotas suman la lluvia pedida, y no llueve donde no va") {
    using namespace caida; // las fórmulas son de autores distintos: si cada gota cae a la velocidad medida, tiene que juntarse el agua que dice el pluviómetro
    const auto junta = [](const Caida &c, auto cae) { double s = 0; for (double d = .15; d < Caida::Grande; d += .01) s += c.desde() * std::exp(-c.baja() * d) * std::numbers::pi / 6 * d * d * d * cae(d) * .01 * 3600e-6; return s; };
    for (const double f : {1., 3., 7., 20.}) { const Caida c{false, f}; CHECK(junta(c, [](double d) { return 9.65 - 10.3 * std::exp(-.6 * d); }) == Approx(f).epsilon(.25)); }
    for (const double f : {.1, .2, 1.}) { const Caida c{true, f}; CHECK(junta(c, [&](double d) { return .79 * std::pow(c.ancho(d), .27); }) == Approx(f).epsilon(.45)); }
    CHECK(Caida{}.tapa() == 0); CHECK(Caida{}.cuantas() == 0); CHECK((Caida{true, .2}.tapa()) > (Caida{false, 2}.tapa())); // con mucha menos agua, la nieve tapa más
    using namespace lugar; int llueve = 0, nubladas = 0;
    for (uint32_t i = 0; i < 2000; ++i) { const Lugar l(i, {}); nubladas += l.nubes == Manto; llueve += l.cae.fuerza > 0; if (l.cae.fuerza > 0) { CHECK(l.nubes == Manto); CHECK(l.forma != Dunas); CHECK(l.clima != Arido); CHECK(l.cae.nieve == (l.clima == Nevado)); } }
    CHECK(llueve > nubladas / 4); CHECK(llueve < nubladas);
}
