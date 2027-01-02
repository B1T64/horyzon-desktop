// SPDX-License-Identifier: GPL-3.0-only
// Las piezas hechas por otros: qué se acepta, y qué pasa cuando se portan mal. El encierro se prueba aparte, con un guion.
#include "comun.hpp"
#include "complementos/complementos.hpp"
#include <csignal>
#include <poll.h>

using namespace horyzon;
using namespace std::chrono_literals;
namespace {
struct Senales { // como el motor de verdad: escribirle a una que se fue no lo cierra
    decltype(std::signal(SIGPIPE, SIG_IGN)) pipe = std::signal(SIGPIPE, SIG_IGN), chld = std::signal(SIGCHLD, SIG_IGN);
    ~Senales() { std::signal(SIGPIPE, pipe); std::signal(SIGCHLD, chld); }
};
Pieza guion(const std::string &s) { return Pieza("Prueba", {"/bin/sh", "-c", s}); }
// Lee hasta que pase algo, a la hora t. false: se cansó de esperar.
bool hasta(Pieza &p, Pieza::Hora t, auto listo) {
    for (int i = 0; i < 500; ++i) {
        if (listo()) return true;
        pollfd x{p.fd(), POLLIN, 0};
        if (poll(&x, 1, 10) > 0) p.leer(t);
    }
    return false;
}
const std::string saludo = R"(read x; echo '{"hola":1}'; )";
const auto t0 = Pieza::Reloj::now();
}

TEST_CASE("una pieza que se porta bien") {
    Senales s;
    auto p = guion(saludo + R"(read x; echo "{\"mostrar\":{\"icono\":\"money-symbolic\",\"texto\":\"$(echo "$x" | tr -dc 0-9)\",\"color\":\"acento\",\"ayuda\":\"hola\"}}"; read x; echo '{"listo":true}'; read x)");
    p.tic(t0);
    REQUIRE(hasta(p, t0, [&] { return p.lista(); }));
    CHECK_FALSE(p.pendiente()); // no espera nada: no despierta al motor
    p.dato(0, "1500", t0);
    REQUIRE(hasta(p, t0, [&] { return p.tomarCambio(); }));
    CHECK(p.muestra()["texto"] == "01500"); // la dirección 0 y el texto
    CHECK(p.muestra()["ayuda"] == "Prueba: hola");
    p.clic("izquierdo", t0);
    CHECK(p.pendiente() == t0 + 2s);
    CHECK(hasta(p, t0, [&] { return !p.pendiente(); }));
}

TEST_CASE("la que se cuelga, se cae o miente se relanza, y a la tercera queda apagada") {
    Senales s;
    const auto [nombre, que] = GENERATE(table<std::string, std::string>({{"se cae", "exit 1"}, {"otra versión", R"(echo '{"hola":99}'; read x; read x)"}, {"basura", "echo basura; sleep 9"},
        {"renglón sin fin", "head -c 9000 /dev/zero | tr '\\0' a; sleep 9"}, {"no existe", "exec /no/existe"}}));
    CAPTURE(nombre);
    auto p = guion(que);
    auto t = t0;
    for (const auto demora : {1s, 5s}) {
        p.tic(t);
        REQUIRE(hasta(p, t, [&] { return p.fd() < 0; }));
        CHECK_FALSE(p.apagada());
        CHECK(p.pendiente() == t + demora);
        p.tic(t); // todavía no
        CHECK(p.fd() < 0);
        t += demora;
    }
    p.tic(t);
    REQUIRE(hasta(p, t, [&] { return p.apagada(); }));
    CHECK_FALSE(p.pendiente());
    p.probarDeNuevo();
    p.tic(t);
    CHECK_FALSE(p.apagada());
}

TEST_CASE("la que no contesta cuenta como falla, recién a los dos segundos") {
    Senales s;
    auto p = guion(saludo + "sleep 9");
    p.tic(t0);
    REQUIRE(hasta(p, t0, [&] { return p.lista(); }));
    p.tic(t0 + 1h); // colgada pero nadie le pidió nada: no molesta
    CHECK(p.lista());
    p.clic("izquierdo", t0 + 1h);
    p.tic(t0 + 1h + 1900ms);
    CHECK(p.lista());
    p.tic(t0 + 1h + 2s);
    CHECK_FALSE(p.lista());
}

TEST_CASE("a la que inunda se le deja de leer, sin cerrarla") {
    Senales s;
    auto p = guion(saludo + R"(while :; do echo '{"mostrar":{"texto":"x"}}'; done)");
    p.tic(t0);
    REQUIRE(hasta(p, t0, [&] { return p.lista() && p.fd() < 0; }));
    CHECK(p.pendiente() == t0 + 1s);
    p.tic(t0 + 1s); // otro segundo: sigue con lo que quedó, y otra vez de más
    REQUIRE(hasta(p, t0 + 1s, [&] { return p.fd() < 0; }));
    CHECK(p.lista());
    CHECK(p.pendiente() == t0 + 2s);
}

TEST_CASE("diez renglones seguidos que no sirven son una falla; nueve no") {
    Senales s;
    const auto malos = [](int n) { return saludo + "for i in $(seq " + std::to_string(n) + R"(); do echo '{"abrir":"algo"}'; done; echo '{"listo":true}'; sleep 9)"; };
    auto nueve = guion(malos(8)), diez = guion(malos(10)); // con el saludo son nueve renglones: no llega al tope por segundo
    nueve.tic(t0);
    hasta(nueve, t0, [] { return false; });
    CHECK(nueve.lista());
    diez.tic(t0);
    REQUIRE(hasta(diez, t0, [&] { return diez.fd() < 0; }));
    diez.tic(t0 + 1s); // el que pasó del tope se lee al segundo siguiente
    CHECK_FALSE(diez.lista());
}

TEST_CASE("lo que muestra se limpia o se rechaza") {
    Senales s;
    const auto probar = [](const std::string &m) {
        auto p = guion(saludo + "printf '%s\\n' '{\"mostrar\":" + m + "}'; sleep 9");
        p.tic(t0);
        hasta(p, t0, [&] { return p.tomarCambio(); });
        return p.muestra();
    };
    CHECK(probar(R"({"icono":"/etc/passwd"})").is_null());
    CHECK(probar(R"({"icono":"https://a.com/x.png"})").is_null());
    CHECK(probar(R"({"color":"#ff0000"})").is_null());
    CHECK(probar(R"({"texto":5})").is_null());
    CHECK(probar(R"({"html":"x"})").is_null());
    CHECK(probar(R"({"texto":"a\n\u202eb"})")["texto"] == "ab");
    CHECK(probar("{\"texto\":\"" + std::string(100, 'n') + "\"}")["texto"].get<std::string>().size() == 40);
    CHECK(probar("{\"texto\":\"" + [] { std::string r; for (int i = 0; i < 60; ++i) r += "ñ"; return r; }() + "\"}")["texto"].get<std::string>().size() == 80); // 40 letras, no 40 bytes
}

TEST_CASE("direcciones de internet que se aceptan") {
    for (const auto *d : {"https://dolarapi.com/v1/dolares", "https://api.open-meteo.com/v1/x?a=1&b=[2]"}) { CAPTURE(d); CHECK(direccionBuena(d)); }
    for (const auto *d : {"http://a.com/", "https://a.com", "https://a@b.com/", "https://a.com:8080/", "https://127.0.0.1/", "https://[::1]/", "https://localhost/", "https://pc.local/", "https://router.lan/", "https://a.com/ b",
                          "https://xn--80ak6aa92e.com/", "https://аpple.com/", "https://A.com/", "file:///etc/passwd", "https:///x", "https://.com/", "https://a..com/", "https://a.com/\n", ""}) { CAPTURE(d); CHECK_FALSE(direccionBuena(d)); }
}

TEST_CASE("pieza.json: lo que falta o sobra se rechaza y se dice") {
    const Carpeta c;
    const auto probar = [&](const std::string &j, const std::string &id = "dolar") { c.escribir(id + "/pieza.json", j); return leerManifiesto(c.r / id, id); };
    c.escribir("dolar/dolar", "#!/bin/sh\n");
    const std::string bien = R"({"api":1,"nombre":"Dólar","icono":"money-symbolic","programa":"dolar","internet":["https://dolarapi.com/v1/dolares"]})";
    CHECK(probar(bien).error().contains("programa")); // no se puede ejecutar
    std::filesystem::permissions(c.r / "dolar/dolar", std::filesystem::perms::owner_all);
    REQUIRE(probar(bien));
    CHECK(probar(bien)->cadaMinutos == 30);
    const auto con = [&](const char *k, const json &v) { json j = json::parse(bien); j[k] = v; return probar(j.dump()); };
    CHECK_FALSE(con("api", 2)); CHECK_FALSE(con("api", "1")); CHECK_FALSE(con("programa", "../dolar")); CHECK_FALSE(con("programa", "..")); CHECK_FALSE(con("programa", "/bin/sh"));
    CHECK_FALSE(con("icono", "/a.svg")); CHECK_FALSE(con("nombre", "")); CHECK_FALSE(con("pantalla", true)); CHECK_FALSE(con("internet", {"http://a.com/"})); CHECK_FALSE(con("internet", "x"));
    CHECK(con("cadaMinutos", 0)->cadaMinutos == 5);
    for (const auto *j : {"", "[]", "null", "{", R"({"api":1})"}) { CAPTURE(j); CHECK_FALSE(probar(j)); }
    CHECK_FALSE(probar(std::string(3000, '[')));
    CHECK_FALSE(probar(bien, "Mayúscula"));
    CHECK_FALSE(con("programa", ".dolar"));
    c.escribir("dolar/dolar.py", "#!/usr/bin/env python3\n");
    std::filesystem::permissions(c.r / "dolar/dolar.py", std::filesystem::perms::owner_all);
    for (const auto *l : {"#!/usr/bin/env no-existe", "#!/usr/bin/no-existe -x", "#! /opt/no-existe"}) { CAPTURE(l); c.escribir("dolar/dolar.py", l + std::string("\n")); CHECK(con("programa", "dolar.py").error() == "Para usarla hay que instalar no-existe"); }
    for (const auto *l : {"#!/usr/bin/env sh", "#!/bin/sh -e", "\x7f" "ELF"}) { CAPTURE(l); c.escribir("dolar/dolar.py", l + std::string("\n")); CHECK(con("programa", "dolar.py")); }
    c.escribir("dolar/dolar.py", "#!" + std::string(300, 'x') + "\n");
    CHECK(con("programa", "dolar.py").error().size() < 300); // no se lee entero antes de aceptarla
    std::filesystem::remove(c.r / "dolar/dolar");
    std::filesystem::create_symlink("/bin/sh", c.r / "dolar/dolar");
    CHECK_FALSE(probar(bien));
}

TEST_CASE("la copia es igual, nota cualquier cambio y no acepta enlaces") {
    const Carpeta c;
    namespace fs = std::filesystem;
    const auto a = c.r / "a", b = c.r / "b";
    c.escribir("a/pieza.json", "x"); c.escribir("a/datos/uno", "1"); c.escribir("a/prog", "p");
    fs::permissions(a / "prog", fs::perms::owner_all);
    REQUIRE(copiarPieza(a, b) == "");
    CHECK(mismaPieza(a, b));
    CHECK((fs::status(b).permissions() & fs::perms::owner_write) == fs::perms::none);
    CHECK((fs::status(b / "datos/uno").permissions() & fs::perms::owner_write) == fs::perms::none);
    SECTION("contenido") { c.escribir("a/datos/uno", "2"); CHECK_FALSE(mismaPieza(a, b)); }
    SECTION("uno más") { c.escribir("a/otro", ""); CHECK_FALSE(mismaPieza(a, b)); }
    SECTION("lo que deja Python al probarla a mano") {
        c.escribir("a/__pycache__/x.pyc", "1");
        CHECK(mismaPieza(a, b));
        REQUIRE(copiarPieza(a, b) == "");
        CHECK_FALSE(fs::exists(b / "__pycache__"));
    }
    SECTION("permiso de ejecución") { fs::permissions(a / "pieza.json", fs::perms::owner_all); CHECK_FALSE(mismaPieza(a, b)); }
    SECTION("un enlace") { fs::create_symlink("/etc/passwd", a / "enlace"); CHECK_FALSE(mismaPieza(a, b)); CHECK(copiarPieza(a, b).contains("archivo común")); }
    SECTION("demasiados") { for (int i = 0; i < 210; ++i) c.escribir("a/n" + std::to_string(i), ""); CHECK(copiarPieza(a, b).contains("demasiados")); }
    SECTION("muy pesada") { c.escribir("a/gordo", ""); fs::resize_file(a / "gordo", 21u << 20); CHECK(copiarPieza(a, b).contains("20 MB")); }
    borrarPieza(b); // si no, la carpeta de la prueba no se puede borrar
    CHECK_FALSE(fs::exists(b));
}

TEST_CASE("el encargado: no corre nada sin aceptar, y si cambia vuelve a preguntar") {
    Senales s;
    const Carpeta c;
    std::vector<json> dijo;
    const auto prog = "#!/bin/sh\n" + saludo + R"(echo '{"mostrar":{"texto":"ando"}}'; sleep 9)";
    c.escribir("piezas/uno/pieza.json", R"({"api":1,"nombre":"Uno","icono":"x","programa":"uno"})");
    c.escribir("piezas/uno/uno", prog);
    std::filesystem::permissions(c.r / "piezas/uno/uno", std::filesystem::perms::owner_all);
    bool hay = true, cuelga = false;
    Complementos m({{c.r / "piezas", c.r / "no-existe"}, c.r / "aceptadas"}, [&](const json &j) { dijo.push_back(j); },
                   [&](const std::filesystem::path &d, const std::string &p) { if (cuelga) return std::vector<std::string>{"sleep", "60"}; return std::vector<std::string>{!hay ? "/no/existe" : d.empty() ? p : (d / p).string()}; });
    const auto vueltas = [&](auto listo) {
        for (int i = 0; i < 500 && !listo(); ++i) {
            m.tic(Pieza::Reloj::now());
            auto l = m.avisos();
            std::vector<pollfd> x;
            for (const auto &[f, _] : l) x.push_back({f, POLLIN, 0});
            poll(x.data(), x.size(), 10);
            for (size_t k = 0; k < x.size(); ++k) if (x[k].revents) l[k].second();
        }
        return listo();
    };
    const auto anda = [&] { return !dijo.empty() && dijo.back()["tipo"] == "complemento" && dijo.back()["muestra"].is_object(); };
    REQUIRE(m.lista().size() == 1);
    CHECK(m.lista()[0]["aceptada"] == false);
    m.poner({"uno"});
    CHECK(dijo.back()["error"].get<std::string>().contains("aceptes"));
    m.hacer("uno", "aceptar", t0); // sin preparar no acepta nada
    CHECK(m.lista()[0]["aceptada"] == false);
    m.hacer("uno", "preparar", t0);
    CHECK(dijo.back()["nombre"] == "Uno");
    m.hacer("uno", "aceptar", t0);
    CHECK(m.lista()[0]["aceptada"] == true);
    SECTION("corre, se pausa y vuelve") {
        m.poner({"uno"});
        REQUIRE(vueltas(anda));
        CHECK(dijo.back()["muestra"]["texto"] == "ando");
        m.pausar(true);
        CHECK(m.avisos().empty());
        CHECK_FALSE(m.pendiente());
        m.pausar(false);
        CHECK(vueltas([&] { return !m.avisos().empty(); }));
        auto l = m.avisos(); // la sacan en la misma vuelta en que había algo para leer
        m.poner({});
        for (auto &[f, hacer] : l) hacer();
        CHECK(m.avisos().empty());
    }
    SECTION("cambió") {
        c.escribir("piezas/uno/uno", prog + "\n# otra cosa\n");
        m.poner({"uno"});
        CHECK(dijo.back()["error"].get<std::string>().contains("Cambió"));
        CHECK(m.avisos().empty());
    }
    SECTION("si probar el encierro se cuelga, no se queda esperando") {
        cuelga = true;
        m.poner({"uno"});
        REQUIRE(m.pendiente());
        m.tic(*m.pendiente() - 1ms);
        CHECK_FALSE(m.avisos().empty());
        m.tic(*m.pendiente());
        CHECK(dijo.back()["error"].get<std::string>().contains("encerrar"));
        CHECK(m.avisos().empty());
    }
    SECTION("sin encierro no corre ninguna") {
        hay = false;
        m.poner({"uno"});
        REQUIRE(vueltas([&] { return dijo.back().value("error", "").contains("encerrar"); }));
        CHECK(m.avisos().empty());
        hay = true; // por ejemplo, se instaló lo que faltaba
        m.hacer("uno", "probar", t0);
        m.poner({"uno"});
        CHECK(vueltas(anda));
    }
    for (const auto *n : {"../uno", "..", "", "/etc", "uno.nueva"}) { m.hacer(n, "preparar", t0); CHECK(dijo.back()["error"] != ""); }
    borrarPieza(c.r / "aceptadas/uno");
}
