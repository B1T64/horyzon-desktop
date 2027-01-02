// SPDX-License-Identifier: GPL-3.0-only
// Las ventanas que no se cierran: cuándo se avisa, y que forzar nunca alcance a otro programa.
#include "comun.hpp"
#include "ventanas/cierre.hpp"
#include <csignal>
#include <sys/prctl.h>
#include <sys/wait.h>
using namespace horyzon;
using namespace std::chrono_literals;
namespace fs = std::filesystem;

namespace {
struct Programa { // uno de verdad, que no hace nada
    pid_t p = 0;
    explicit Programa(const char *nombre = "programa") {
        int listo[2];
        REQUIRE(pipe(listo) == 0);
        p = fork();
        if (!p) { prctl(PR_SET_NAME, nombre); prctl(PR_SET_PDEATHSIG, SIGKILL); close(listo[0]); close(listo[1]); pause(); _exit(0); }
        close(listo[1]);
        char c;
        (void)!read(listo[0], &c, 1); // vuelve cuando el hijo cerró su punta: ya se puso el nombre
        close(listo[0]);
    }
    Programa(const Programa &) = delete;
    ~Programa() { if (p) { kill(p, SIGKILL); waitpid(p, nullptr, 0); } }
    bool termino() { // espera un poco: forzar no es instantáneo
        for (int i = 0; p && i < 100; ++i) { if (waitpid(p, nullptr, WNOHANG) == p) p = 0; else usleep(1000); }
        return !p;
    }
};
struct Mesa {
    struct Dicho { int proceso; std::string titulo, app; };
    Estado e;
    std::vector<Dicho> avisos;
    Cierre c{e, [this](int p, const std::string &t, const std::string &a) { avisos.push_back({p, t, a}); }};
    Cierre::Reloj::time_point ahora{};
    void ventana(Id id, int proceso, const std::string &titulo = "T") { Ventana v; v.id = id; v.proceso = proceso; v.titulo = titulo; v.app = "app"; e.ventanas[id] = v; }
    void contesta(Id id, bool si) { e.ventanas.at(id).contesta = si; c.revisar(); }
    void x11(const std::string &que, int p, const std::string &titulo) { c.deX11(que + " " + std::to_string(p) + " " + titulo, ahora); }
};
}

TEST_CASE("cierre: avisa una vez de la que no contesta, y nada se fuerza solo") {
    Programa p; Mesa m;
    m.ventana(1, p.p, "Informe"); m.ventana(2, p.p);
    m.c.revisar(); CHECK(m.avisos.empty());
    m.contesta(1, false); m.c.revisar();
    REQUIRE(m.avisos.size() == 1); CHECK(m.avisos[0].proceso == p.p); CHECK(m.avisos[0].titulo == "Informe"); CHECK(m.avisos[0].app == "app");
    CHECK_FALSE(p.termino());
    SECTION("si se elige, se fuerza") { hacenFaltaFichas(); CHECK(m.c.forzar(p.p)); CHECK(p.termino()); CHECK_FALSE(m.c.forzar(p.p)); }
    SECTION("si volvió a contestar, ya no") { m.contesta(1, true); CHECK_FALSE(m.c.forzar(p.p)); CHECK_FALSE(p.termino()); }
    SECTION("si pide cerrarla otra vez, avisa otra vez") { m.contesta(1, true); m.contesta(1, false); CHECK(m.avisos.size() == 2); }
}
TEST_CASE("cierre: no se puede forzar uno del que no se avisó") {
    Programa p; Mesa m; m.ventana(1, p.p);
    CHECK_FALSE(m.c.forzar(p.p)); CHECK_FALSE(m.c.forzar(0)); CHECK_FALSE(m.c.forzar(-1)); CHECK_FALSE(p.termino());
}
TEST_CASE("cierre: nunca el escritorio, ni lo de otro usuario, ni a sí mismo") {
    for (const char *n : {"xwayland-satell", "Xwayland", "niri", "Hyprland", "horyzon", "quickshell", "dbus-daemon"}) { Programa p(n); CHECK_FALSE(Forzable(p.p)); CHECK_FALSE(Forzable(p.p).forzar()); CHECK_FALSE(p.termino()); }
    for (const int p : {-1, 0, 1, int(getpid()), int(getppid())}) CHECK_FALSE(Forzable(p));
    Programa p; CHECK(Forzable(p.p));
}
TEST_CASE("cierre: si el programa terminó, su número ya no sirve para cerrar a nadie") {
    Programa p; Mesa m; m.ventana(1, p.p); m.contesta(1, false);
    const int numero = p.p;
    kill(numero, SIGKILL); REQUIRE(p.termino());
    CHECK_FALSE(m.c.forzar(numero)); CHECK_FALSE(m.c.forzarVentana(1)); CHECK_FALSE(Forzable(numero));
    // La ventana sigue (la tiene un hijo) y el número pasa a otro: tampoco. Elegir el número pide permisos, así que se prueba donde los hay.
    { std::ofstream f("/proc/sys/kernel/ns_last_pid"); if (!(f << numero - 1 << std::flush)) return; }
    Programa otro;
    if (otro.p != numero) return;
    m.contesta(1, true); m.contesta(1, false);
    m.ventana(2, numero); m.c.revisar(); // ni con una ventana del nuevo y el aviso viejo todavía a la vista
    CHECK(m.avisos.size() == 1); CHECK_FALSE(m.c.forzar(numero)); CHECK_FALSE(otro.termino());
}
TEST_CASE("cierre: los que se cierran solos después del aviso no dejan nada abierto") {
    const auto abiertos = [] { return std::distance(fs::directory_iterator("/proc/self/fd"), fs::directory_iterator()); };
    Programa traductor("xwayland-satell"); Mesa m; const auto antes = abiertos();
    for (int i = 0; i < 20; ++i) {
        Programa p, x; m.ventana(1, p.p); m.ventana(2, traductor.p, "X"); m.contesta(1, false); m.x11("closing", x.p, "X"); m.x11("unresponsive", x.p, "X");
        kill(p.p, SIGKILL); kill(x.p, SIGKILL); CHECK(p.termino()); CHECK(x.termino());
        m.e.ventanas.clear(); m.c.revisar(); m.x11("answered", 1, "");
    }
    CHECK(m.avisos.size() == 40); CHECK(abiertos() == antes);
}
TEST_CASE("cierre: en X11 se fuerza solo el programa de esa ventana") {
    Programa a, b, traductor("xwayland-satell"); Mesa m;
    m.ventana(1, traductor.p, "Uno"); m.ventana(2, traductor.p, "Dos con espacios");
    CHECK(esTraductor(traductor.p)); CHECK_FALSE(esTraductor(a.p));
    SECTION("sin pedirlo, que se cierre una no fuerza nada") { m.x11("closing", a.p, "Uno"); CHECK_FALSE(a.termino()); }
    SECTION("la pedida, y una sola vez") {
        hacenFaltaFichas();
        m.c.esperarX11(m.e.ventanas.at(2), m.ahora);
        m.x11("closing", a.p, "Uno"); CHECK_FALSE(a.termino());
        m.x11("closing", b.p, "Dos con espacios"); CHECK(b.termino());
        m.x11("closing", a.p, "Dos con espacios"); CHECK_FALSE(a.termino());
        CHECK_FALSE(m.c.pendiente());
    }
    SECTION("si el traductor no dice nada, se avisa y se deja de esperar") {
        m.c.esperarX11(m.e.ventanas.at(1), m.ahora); CHECK_FALSE(m.c.seVencio(m.ahora));
        m.ahora += 2s; m.x11("closing", a.p, "Uno"); CHECK_FALSE(a.termino());
        CHECK(m.c.seVencio(m.ahora)); CHECK_FALSE(m.c.seVencio(m.ahora));
    }
    SECTION("si el traductor no dice nada pero la ventana se cerró, no se avisa") { // las que no aceptan el pedido se cierran sin decir de quién son
        m.c.esperarX11(m.e.ventanas.at(1), m.ahora); m.e.ventanas.erase(1);
        m.ahora += 2s; CHECK_FALSE(m.c.seVencio(m.ahora)); CHECK_FALSE(m.c.pendiente());
    }
    SECTION("la que no contesta") {
        m.x11("closing", a.p, "Uno"); m.x11("unresponsive", a.p, "Uno");
        REQUIRE(m.avisos.size() == 1); CHECK(m.avisos[0].proceso == a.p); CHECK(m.avisos[0].app == "app");
        SECTION("se fuerza") { hacenFaltaFichas(); CHECK(m.c.forzar(a.p)); CHECK(a.termino()); CHECK_FALSE(b.termino()); CHECK_FALSE(traductor.termino()); }
        SECTION("volvió") { m.x11("answered", a.p, "Uno"); CHECK_FALSE(m.c.forzar(a.p)); CHECK_FALSE(a.termino()); }
    }
    SECTION("lo que no se entiende no hace nada") { for (const char *t : {"", "closing", "closing x y", "otra 5 Uno", "closing 99999999999999999999 Uno"}) m.c.deX11(t, m.ahora); CHECK(m.avisos.empty()); }
}
