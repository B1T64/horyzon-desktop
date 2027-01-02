// SPDX-License-Identifier: GPL-3.0-only
// Mouse y teclado: lo que se escribe para niri y cómo se encuentra un teclado por su nombre.
#include "comun.hpp"
#include "equipo/entrada.hpp"
#include <clocale>
using namespace horyzon;
using nlohmann::json;

TEST_CASE("entrada: sin nada elegido no se escribe nada, y manda pc.kdl") {
    for (const auto &m : {json(), json::object(), json(3)}) CHECK(entradaNiri(m, m).empty());
    CHECK(entradaNiri(nullptr, {{"variante", "dvorak"}}).empty());
}

TEST_CASE("entrada: lo elegido queda escrito para niri") {
    CHECK(entradaNiri({{"velocidad", .25}, {"aceleracion", false}, {"ruedaAlReves", true}, {"zurdo", true}}, {{"idioma", "latam"}, {"variante", ""}})
          == "input { mouse { accel-speed 0.25; accel-profile \"flat\"; natural-scroll; left-handed; }; keyboard { xkb { layout \"latam\"; }; }; }\n");
    CHECK(entradaNiri({{"aceleracion", true}, {"zurdo", false}}, nullptr) == "input { mouse { accel-profile \"adaptive\"; }; }\n");
    CHECK(entradaNiri(nullptr, {{"idioma", "es"}, {"variante", "dvorak"}}) == "input { keyboard { xkb { layout \"es\"; variant \"dvorak\"; }; }; }\n");
}

TEST_CASE("entrada: del panel táctil, lo que no se eligió queda como viene de fábrica") {
    CHECK(entradaNiri(nullptr, nullptr, json::object()).empty());
    CHECK(entradaNiri(nullptr, nullptr, {{"velocidad", -.5}}) == "input { touchpad { accel-speed -0.50; tap; natural-scroll; dwt; }; }\n");
    CHECK(entradaNiri(nullptr, nullptr, {{"tocar", false}, {"ruedaAlReves", false}, {"quietoAlEscribir", false}}) == "input { touchpad { }; }\n");
    CHECK(entradaNiri(nullptr, nullptr, {{"tocar", "tap; }"}}) == "input { touchpad { tap; natural-scroll; dwt; }; }\n");
}

TEST_CASE("entrada: se sabe si la PC tiene panel táctil") {
    const Carpeta c;
    c.escribir("c13:32", "E:ID_INPUT=1\nE:ID_INPUT_MOUSE=1\n"); c.escribir("b8:0", "E:ID_INPUT_TOUCHPAD=1\n");
    CHECK_FALSE(hayTactil(c.r)); CHECK_FALSE(hayTactil(c.r / "no está"));
    c.escribir("c13:70", "E:ID_INPUT=1\nE:ID_INPUT_TOUCHPAD=1\n"); CHECK(hayTactil(c.r));
}

TEST_CASE("entrada: lo que no corresponde no llega a la configuración de niri") {
    for (const auto &v : {json(1.5), json(-7), json("0\" }"), json(nullptr)}) CHECK(entradaNiri({{"velocidad", v}}, nullptr) == "input { mouse { }; }\n");
    for (const auto *t : {"", "us\"; } spawn \"x", "a b", "una-clave-larguisima-que-no-es-de-nadie"}) { CAPTURE(t); CHECK(entradaNiri(nullptr, {{"idioma", t}}).empty()); }
    CHECK(entradaNiri(nullptr, {{"idioma", "us"}, {"variante", "x\" }"}}).empty());
    rc::check("cualquier texto", [](const std::string &a, const std::string &b) {
        const auto s = entradaNiri(nullptr, {{"idioma", a}, {"variante", b}});
        RC_ASSERT(std::ranges::count(s, '"') == 0 || std::ranges::count(s, '"') == 2 || std::ranges::count(s, '"') == 4);
    });
}

TEST_CASE("entrada: un teclado se encuentra por partes de su nombre, y el pelado va primero") {
    const Carpeta c;
    c.escribir("lista", "! model\n  pc105  Spanish model\n\n! layout\n  latam           Spanish (Latin American)\n  es              Spanish\n  custom          A user-defined custom Layout\n\n! variant\n  deadtilde       latam: Spanish (Latin American, dead tilde)\n  roto sin dueño\n\n! option\n  grp  Spanish option\n");
    const auto ids = [&](const char *t) { std::string s; for (const auto &x : teclados(t, c.r / "lista")) s += x["idioma"].get<std::string>() + "/" + x["variante"].get<std::string>() + " "; return s; };
    CHECK(ids("LATÍN") == "latam/ latam/deadtilde "); CHECK(ids("spanish") == "latam/ es/ latam/deadtilde "); CHECK(ids("american tilde") == "latam/deadtilde ");
    CHECK(ids("").empty()); CHECK(ids("klingon").empty()); CHECK(ids("custom").empty());
    CHECK(teclados("spanish", c.r / "no está").empty()); CHECK(nombreTeclado("").empty());
}

TEST_CASE("entrada: el nombre traducido llega con sus tildes") { // sin el español o su traducción en el equipo queda en inglés, y eso también vale
    const std::string antes = std::setlocale(LC_MESSAGES, nullptr);
    std::setlocale(LC_MESSAGES, "es_AR.UTF-8");
    const auto nombre = nombreTeclado("German");
    std::setlocale(LC_MESSAGES, antes.c_str());
    CAPTURE(nombre); CHECK((nombre == "Alemán" || nombre == "German"));
}
