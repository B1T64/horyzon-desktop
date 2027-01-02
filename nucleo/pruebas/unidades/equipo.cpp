// SPDX-License-Identifier: GPL-3.0-only
#include "comun.hpp"
#include "equipo/copiado.hpp"
#include "equipo/hora.hpp"
#include "equipo/luz.hpp"
#include "equipo/memoria.hpp"
#include "equipo/sistema.hpp"
#include "equipo/sonido.hpp"
#include <csignal>
#include <ctime>
#include <poll.h>
#include <sys/wait.h>
using namespace horyzon;

TEST_CASE("copiado: sin repetidos, con tope, y sin contraseñas") {
    Historial h; h.maximo = 3;
    CHECK(h.agregar("a")); CHECK_FALSE(h.agregar("a")); CHECK_FALSE(h.agregar("  \n"));
    h.fijar(h.todas()[0].id);
    for (const char *t : {"b", "c", "d", "e"}) h.agregar(t);
    CHECK(h.todas().size() == 3); CHECK(h.todas().back().texto == "a"); // la fija queda
    h.agregar("a"); CHECK(h.todas().front().fija);
    h.vaciar(); CHECK(h.todas().size() == 1);
    CHECK(esSecreto({"text/plain", "x-kde-passwordManagerHint"})); CHECK_FALSE(esSecreto({"text/plain"}));
    CHECK(tipoDeTexto({"image/png"}).empty());
}

TEST_CASE("copiado: imágenes con su propio tope") {
    Historial h; h.maximoImagenes = 2; h.largoImagen = 10;
    h.agregar("texto");
    for (const char *t : {"img1", "img2", "img3"}) CHECK(h.agregar(t, "image/png"));
    CHECK(h.todas().size() == 3); CHECK(h.todas().back().texto == "texto"); CHECK(h.todas()[1].texto == "img2");
    CHECK_FALSE(h.agregar("mucho más larga que diez", "image/png"));
    CHECK(tipoDeImagen({"text/html", "image/jpeg", "image/png"}) == "image/png");
}

TEST_CASE("luz nocturna: nunca inventa luz y baja el azul") {
    CHECK(blanco(6500) == std::array<double, 3>{1, 1, 1});
    double azul = 1;
    for (int k = 6400; k >= 1500; k -= 100) {
        const auto c = blanco(k);
        for (double x : c) { CHECK(x >= 0); CHECK(x <= 1); }
        CHECK(c[2] <= azul); CHECK(c[0] >= c[1]); CHECK(c[1] >= c[2]);
        azul = c[2];
    }
    CHECK(blanco(6400)[2] > .97); // sin salto al empezar
}

static Rayas::Valores tono(double hz, double volumen, int pasos = 60) {
    Rayas r;
    std::vector<float> b(Rayas::paso);
    Rayas::Valores v{};
    for (int k = 0; k < pasos; ++k) {
        for (int i = 0; i < Rayas::paso; ++i) b[i] = float(volumen * std::sin(2 * M_PI * hz * (k * Rayas::paso + i) / Rayas::ritmo));
        v = r.sumar(b);
    }
    return v;
}
TEST_CASE("rayas: graves a la izquierda, agudos a la derecha, silencio en cero") {
    const auto mayor = [](const auto &v) { return std::ranges::max_element(v) - v.begin(); };
    CHECK(mayor(tono(60, .5)) == 0);
    CHECK(mayor(tono(9000, .5)) == Rayas::cuantas - 1);
    CHECK(mayor(tono(700, .5)) > 2);
    CHECK(mayor(tono(700, .5)) < 7);
    // Se ve parecido con el volumen alto o bajo.
    CHECK(tono(700, .05)[mayor(tono(700, .5))] == Approx(tono(700, .5)[mayor(tono(700, .5))]).margin(.15));
    CHECK(tono(700, 0) == Rayas::Valores{});
    // Al callarse baja a cero en menos de un segundo.
    Rayas r;
    std::vector<float> fuerte(Rayas::paso), nada(Rayas::paso);
    for (int i = 0; i < Rayas::paso; ++i) fuerte[i] = i % 40 < 20 ? .8f : -.8f;
    for (int k = 0; k < 20; ++k) r.sumar(fuerte);
    Rayas::Valores v{};
    for (int k = 0; k < 28; ++k) v = r.sumar(nada);
    CHECK(v == Rayas::Valores{});
    CHECK(rc::check("siempre entre 0 y 1, aunque llegue basura", [](std::vector<float> m) {
        Rayas x;
        for (int k = 0; k < 3; ++k) for (const float y : x.sumar(m)) RC_ASSERT(y >= 0.f && y <= 1.f);
    }));
}

TEST_CASE("memoria: avisa si queda menos de la décima parte, y no insiste") {
    using namespace std::chrono_literals;
    Carpeta c;
    const auto queda = [&](int kb) { c.escribir("m", "MemTotal:       10485760 kB\nMemFree:  1 kB\nMemAvailable:   " + std::to_string(kb) + " kB\nBuffers: 5 kB\n"); };
    Apuro a("/no/esta", c.r / "m");
    CHECK(a.fd() == -1);
    const auto t = Apuro::Reloj::now();
    queda(1048577); CHECK_FALSE(a.poca(t));
    queda(524288); REQUIRE(a.poca(t)); CHECK_FALSE(a.poca(t + 1min)); CHECK_FALSE(a.poca(t + 4min));
    CHECK(*a.poca(t + 5min) == Approx(.5));
    queda(0); CHECK(a.poca(t + 20min) == 0.);
    for (const char *roto : {"", "MemTotal:", "MemTotal: x kB\n", "MemAvailable: 1 kB\n"}) { c.escribir("m", roto); CHECK_FALSE(a.poca(t + 90min)); }
    CHECK_FALSE(Apuro("/no/esta", "/tampoco").poca(t));
    Apuro basura("/dev/null", c.r / "m"); // se abre y se escribe, pero no avisa nada
    CHECK(Apuro("/proc/self/stat").fd() == -1);
}
TEST_CASE("hora: avisa solo cuando salta") {
    SaltoDeHora s;
    REQUIRE(s.fd() >= 0);
    const auto espera = [&] { pollfd p{s.fd(), POLLIN, 0}; return poll(&p, 1, 50); };
    CHECK(espera() == 0); CHECK_FALSE(s.atender()); CHECK(espera() == 0);
    timespec ya{};
    clock_gettime(CLOCK_REALTIME, &ya);
    if (clock_settime(CLOCK_REALTIME, &ya) != 0) return; // poner la hora, aunque sea la misma, es de administrador
    for (int vez = 0; vez < 2; ++vez) { CHECK(espera() == 1); CHECK(s.atender()); CHECK(espera() == 0); clock_gettime(CLOCK_REALTIME, &ya); clock_settime(CLOCK_REALTIME, &ya); }
}
TEST_CASE("memoria: el que más ocupa no es nunca del escritorio") {
    std::vector<char> mucho(40 << 20, 1);
    const auto p = Sistema::masPesado();
    REQUIRE(p.is_object());
    CHECK(p["mb"].get<double>() >= 30 * double(mucho[5])); CHECK(p["procesos"].size() > 0);
    for (const char *n : {"niri", "horyzon", "quickshell", "bash"}) CHECK(p["nombre"] != n);
}

TEST_CASE("programas: junta procesos y solo cierra el que corresponde") {
    const pid_t h = fork();
    if (!h) { execlp("sleep", "sleep", "30", nullptr); _exit(1); }
    usleep(100'000);
    Sistema s;
    s.detalle(); usleep(50'000);
    const auto d = s.detalle();
    CHECK(d["programas"].size() <= 6);
    CHECK(d["programas"].size() > 0);
    for (const auto &x : d["programas"]) { CHECK(x["cpu"].get<double>() >= 0); CHECK(x["cpu"].get<double>() <= 1.5); }
    CHECK(Sistema::cerrar("otro-nombre", {h}, true) == 0);
    CHECK(Sistema::cerrar("sleep", {1, -1, 0, getpid()}, true) == 0);
    CHECK(Sistema::cerrar("sleep", {h}, false) == 1);
    int e = 0;
    waitpid(h, &e, 0);
    CHECK(WTERMSIG(e) == SIGTERM);
}
