// SPDX-License-Identifier: GPL-3.0-only
#include "base/archivos.hpp"
#include "comun.hpp"
#include "ajustes.hpp"
#include "base/enchufe.hpp"
#include "base/resorte.hpp"
#include "ventanas/estado.hpp"
using namespace horyzon;

TEST_CASE("resorte: la curva de la interfaz sigue al resorte de niri") {
    for (double prop : {.75, .8, .85, 1.}) for (double rig : {600., 700.}) {
        const auto r = Resorte::de(prop, rig);
        CHECK(r.en(0) == Approx(0).margin(1e-9));
        CHECK(r.en(r.duracion()) == Approx(1).margin(.01));
        const auto c = r.curva();
        REQUIRE(c.size() % 6 == 0);
        CHECK(c.size() / 6 <= 10); // límite de Qt
        CHECK(c[c.size() - 2] == 1.); CHECK(c.back() == 1.);
        double x0 = 0, y0 = 0, peor = 0;
        for (size_t i = 0; i < c.size(); i += 6) {
            for (double t = .1; t < 1; t += .1) {
                const double u = 1 - t, y = u * u * u * y0 + 3 * u * u * t * c[i + 1] + 3 * u * t * t * c[i + 3] + t * t * t * c[i + 5];
                peor = std::max(peor, std::abs(y - r.en((x0 + t * (c[i + 4] - x0)) * r.duracion())));
            }
            x0 = c[i + 4]; y0 = c[i + 5];
        }
        CHECK(peor < .01); // menos de 1 % del recorrido
    }
}

TEST_CASE("ajustes: los de fábrica no se tocan y uno roto no se pierde") {
    Carpeta c;
    const json fabrica{{"tema", {{"acento", "#111111"}, {"radio", 16}}}, {"fijadas", {"a"}}};
    {
        Ajustes a(fabrica, c.r / "x/ajustes.json");
        CHECK(a.cambiar({{"tema", {{"acento", "#222222"}}}}));
        CHECK(a.todos()["tema"]["acento"] == "#222222"); CHECK(a.todos()["tema"]["radio"] == 16);
    }
    CHECK(json::parse(c.leer("x/ajustes.json")) == json{{"tema", {{"acento", "#222222"}}}}); // solo lo cambiado
    Ajustes b(fabrica, c.r / "x/ajustes.json");
    CHECK(b.todos()["tema"]["acento"] == "#222222");
    b.cambiar({{"tema", nullptr}});
    CHECK(b.todos() == fabrica);
    c.escribir("roto.json", "{ esto no es json");
    Ajustes d(fabrica, c.r / "roto.json");
    CHECK(d.todos() == fabrica); CHECK(c.leer("roto.json.roto") == "{ esto no es json");
    // Un color raro no puede meter líneas en la configuración de niri.
    c.escribir("efectos/brasas.kdl", "");
    d.cambiar({{"efecto", "brasas"}, {"tema", {{"acento", "#fff\" } spawn-at-startup \"x"}}}});
    CHECK(d.escribirNiri(c.r / "niri.kdl", c.r / "efectos"));
    CHECK(c.leer("niri.kdl").find("spawn") == std::string::npos); CHECK(c.leer("niri.kdl").find("brasas.kdl") != std::string::npos);
    d.cambiar({{"efecto", "../otro"}}); d.escribirNiri(c.r / "niri.kdl", c.r / "efectos");
    CHECK(c.leer("niri.kdl").find("include") == std::string::npos);
}

TEST_CASE("ajustes: lo que no se puede leer no se pierde, y se avisa") {
    namespace fs = std::filesystem;
    Carpeta c;
    const json fabrica{{"letra", "Una"}};
    const auto r = c.r / "ajustes.json";
    const auto abrir = [&] { return Ajustes(fabrica, r); };
    CHECK(abrir().mal().empty());
    c.escribir("ajustes.json", R"({"letra":"Mía"})");
    CHECK(abrir().mal().empty());
    SECTION("una coma de más: sigue con los últimos que anduvieron") {
        c.escribir("ajustes.json", R"({"letra":"Otra",})");
        auto a = abrir();
        CHECK(a.todos()["letra"] == "Mía"); CHECK(a.mal().contains("ajustes.json.roto")); CHECK(c.leer("ajustes.json.roto").contains("Otra"));
    }
    SECTION("sin permiso para leerlo: no se pisa") {
        if (geteuid() == 0) SKIP("root lee todo");
        fs::permissions(r, fs::perms::none);
        auto a = abrir();
        CHECK(a.todos()["letra"] == "Mía"); CHECK_FALSE(a.mal().empty()); CHECK_FALSE(a.cambiar({{"letra", "Otra"}}));
        fs::permissions(r, fs::perms::owner_all);
        CHECK(c.leer("ajustes.json") == R"({"letra":"Mía"})");
    }
    SECTION("una carpeta en su lugar no tira el motor") {
        fs::remove(r); fs::create_directory(r);
        CHECK_FALSE(abrir().mal().empty()); CHECK_FALSE(leerArchivo(r)); CHECK(fs::is_directory(r));
    }
    SECTION("un enlace sigue siendo un enlace") {
        fs::create_directory(c.r / "otra"); fs::rename(r, c.r / "otra/mios.json"); fs::create_symlink("otra/mios.json", r);
        CHECK(abrir().cambiar({{"letra", "Otra"}}));
        CHECK(fs::is_symlink(r)); CHECK(c.leer("otra/mios.json").contains("Otra"));
    }
}

TEST_CASE("ajustes: un valor mal escrito se saltea y el resto vale") {
    const auto f = std::filesystem::temp_directory_path() / ("horyzon-tipos-" + std::to_string(getpid()) + ".json");
    guardarArchivo(f, R"({"lista":5,"tema":{"radio":"grande","letra":"Otra"},"juegos":["a",3],"numero":2.5,"mio":[1]})");
    Ajustes a(json::parse(R"({"lista":["x"],"tema":{"radio":16,"letra":"Una"},"juegos":["b"],"numero":1})"), f);
    CHECK(a.todos() == json::parse(R"({"lista":["x"],"tema":{"radio":16,"letra":"Otra"},"juegos":["a"],"numero":2.5,"mio":[1]})"));
    CHECK(a.cambiar({{"lista", {"y"}}})); // corregirlo desde la interfaz alcanza
    CHECK(a.todos()["lista"] == json({"y"}));
    std::filesystem::remove(f);
}

TEST_CASE("lineas: un JSON con miles de niveles se saltea y lo demás llega") {
    int t[2];
    REQUIRE(pipe(t) == 0);
    const std::string hondo = std::string(20000, '[') + std::string(20000, ']'), corchetes = "{\"texto\":\"\\\"" + std::string(200, '[') + "\"}";
    REQUIRE(escribir(t[1], "antes\n" + hondo + "\n" + corchetes + "\n"));
    close(t[1]);
    Lineas l;
    std::vector<std::string> v;
    while (l.leer(t[0], [&](std::string_view x) { v.emplace_back(x); })) {}
    close(t[0]);
    CHECK(v == std::vector<std::string>{"antes", corchetes}); // dentro de un texto no cuentan
    CHECK_FALSE(muyHondo(std::string(64, '{'))); CHECK(muyHondo(std::string(65, '{')));
}
