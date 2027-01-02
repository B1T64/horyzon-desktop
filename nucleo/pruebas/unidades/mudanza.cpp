// SPDX-License-Identifier: GPL-3.0-only
// Llevarse el escritorio en un archivo y abrirlo en otra PC. El archivo puede venir de cualquiera.
#include "ajustes.hpp"
#include "base/archivos.hpp"
#include "comun.hpp"
#include "mudanza.hpp"
#include <sys/stat.h>

using nlohmann::json;
using namespace horyzon;
namespace {
json fabrica() { return json::parse(std::ifstream(HORYZON_FABRICA)); }
const json opciones = json::parse(R"({"agua":["vasos","color"],"contador":["paso"],"hora":[],"control":[],"nota":[],"foto":[]})");
json propios() { return json::parse(R"({"barra":{"borde":"abajo","lejos":8,"izquierda":["hora"],"medio":[],"derecha":["otro:dolar","control"]},
    "sueltas":[{"id":"nota:1","x":0.25,"y":0.973,"escala":1.3,"texto":"la clave del wifi"},{"id":"foto:2","x":0,"y":1,"ruta":"/home/a/yo.jpg"}],
    "fijadas":["steam","org.gnome.Nautilus"],"tema":{"acento":"#112233","radio":8},"fondo":"/usr/share/backgrounds/a.png","dockIcono":52,"noche":{"modo":"si"},"efecto":"brasas",
    "piezas":{"agua":{"vasos":10,"van":3,"dia":"2027-01-02"},"contador:7":{"paso":5,"nombre":"Flexiones","va":12}},
    "tareas":[{"t":"Ir al médico","h":false}],"clima":{"nombre":"Acá","lat":-34.5,"lon":-58.4},"programas":{"Programación":["code"]},
    "bloquearMinutos":0,"buscadorWeb":"https://otro.example/?q=","pantallas":{"DP-1":{"escala":2}}})"); }
json efectivos(const json &p) { json t = fabrica(); t.merge_patch(p); return t; }
json traer(const json &aca, const json &de, bool tuyo) {
    const auto p = mudanza::entender(de.dump(), opciones);
    REQUIRE(p);
    return mudanza::poner(aca, fabrica(), *p, opciones, tuyo);
}
}

TEST_CASE("mudanza: ida y vuelta, el escritorio queda igual") {
    const json a = efectivos(propios()), v = efectivos(traer(json::object(), mudanza::armar(a, opciones, "", true), true));
    for (const char *k : {"barra", "fijadas", "tema", "fondo", "dockIcono", "noche", "efecto", "cajon", "piezas", "tareas", "clima", "programas", "rayas"}) { INFO(k); CHECK(v[k] == a[k]); }
    json s = a["sueltas"];
    s[1].erase("ruta"); // la foto es de la otra PC
    CHECK(v["sueltas"] == s);
    // Traer el propio encima de otra cosa también lo deja como estaba, y lo que es de fábrica no queda anotado.
    json otro = propios(); otro["tema"]["acento"] = "#ffffff"; otro["piezas"]["agua"]["color"] = "segundo"; otro["dockSiempre"] = true;
    const json w = traer(otro, mudanza::armar(a, opciones, "", false), false);
    CHECK(efectivos(w) == a);
    CHECK_FALSE(w.contains("dockSiempre"));
}

TEST_CASE("mudanza: lo escrito no va si no se pide, y al traer no se pisa") {
    const json p = mudanza::armar(efectivos(propios()), opciones, "mis notas", false);
    const std::string t = p.dump();
    for (const char *x : {"wifi", "médico", "Flexiones", "Acá", "-34.5", "mis notas", "Programaci", "/home", "2027-01-02"}) { INFO(x); CHECK_FALSE(t.contains(x)); }
    json aca = json::parse(R"({"sueltas":[{"id":"nota:1","x":0,"y":0,"texto":"lo mío"},{"id":"nota:9","x":0,"y":0,"texto":"otro mío"},{"id":"nota:8","x":0,"y":0,"texto":""}],"piezas":{"contador:7":{"va":99,"paso":1}},"tareas":[{"t":"Mía"}]})");
    const json v = traer(aca, mudanza::armar(efectivos(propios()), opciones, "x", true), false);
    REQUIRE(v["sueltas"].size() == 3); // el papelito que no estaba en el otro escritorio queda; el vacío no
    CHECK(v["sueltas"][0] == json::parse(R"({"id":"nota:1","x":0.25,"y":0.973,"escala":1.3,"texto":"lo mío"})"));
    CHECK(v["sueltas"][2]["texto"] == "otro mío");
    CHECK(v["piezas"]["contador:7"] == json::parse(R"({"va":99,"paso":5})"));
    CHECK(v["tareas"] == aca["tareas"]);
}

TEST_CASE("mudanza: de otro no entran comandos, carpetas ni permisos") {
    const json malo = json::parse(R"({"horyzon":"escritorio","formato":1,"aceptadas":["dolar"],"tuyo":{"bloquearMinutos":0,"cajon":[{"nombre":"x","apps":[],"comando":["rm"]}],"sueltas":{"foto:1":{"ruta":"/dev/zero","texto":"hola"}},"piezas":{"agua":{"vasos":1,"van":2}}},
        "diseno":{"bloquearMinutos":0,"buscadorWeb":"file:///etc/","pantallas":{"DP-1":{"escala":9}},"fondo":"/dev/zero","efecto":"../../x","tema":{"acento":"red; }","radio":1e9,"letra":"Una"},
        "barra":{"borde":"\" }","lejos":-5,"izquierda":["hora","constructor","hora",5,"a/../b","a\"b",{"id":"x"}],"medio":"hora"},"noche":{"kelvin":-1},
        "cajon":[{"nombre":"terminal","apps":["org.gnome.Ptyxis"],"comando":["rm","-rf","~"],"alto":0.5},{"nombre":"m","apps":["a"],"comando":["sh"]},{"apps":["b"]}],
        "sueltas":[{"id":"foto:1","x":0.5,"y":7,"ruta":"/dev/zero"},{"x":1},3]}})");
    const auto p = mudanza::entender(malo.dump(), opciones);
    REQUIRE(p);
    CHECK((*p)["diseno"] == json::parse(R"({"barra":{"izquierda":["hora"]},"tema":{"letra":"Una"},"noche":{},"sueltas":[{"id":"foto:1","x":0.5}],
        "cajon":[{"nombre":"terminal","apps":["org.gnome.Ptyxis"],"alto":0.5},{"nombre":"m","apps":["a"]}]})"));
    CHECK((*p)["recortado"] == true);
    const json v = mudanza::poner(json::object(), fabrica(), *p, opciones, true);
    CHECK(v["cajon"][0]["comando"] == json{"ptyxis", "--new-window"}); // el de esta PC
    CHECK_FALSE(v["cajon"][1].contains("comando"));
    CHECK(v["piezas"]["agua"] == json{{"van", 2}});
    CHECK(v["sueltas"][0] == json::parse(R"({"id":"foto:1","x":0.5,"texto":"hola"})"));
    for (const char *k : {"bloquearMinutos", "buscadorWeb", "pantallas", "fondo", "efecto", "aceptadas"}) { INFO(k); CHECK_FALSE(v.contains(k)); }
}

TEST_CASE("mudanza: de las páginas guardadas solo entran las de internet") {
    json lista = json::array();
    for (const char *u : {"https://a.org/x", "http://b.org", "file:///etc/passwd", "HTTPS://c.org", "javascript:1", "ssh://d", "https:e", ""}) lista.push_back({{"n", u}, {"u", u}});
    lista.push_back({{"n", "lista"}, {"u", json::array({"file:///"})}});
    const auto p = mudanza::entender(json{{"horyzon", "escritorio"}, {"formato", 1}, {"diseno", json::object()}, {"tuyo", {{"piezas", {{"enlaces", {{"lista", lista}}}}}}}}.dump(), {{"enlaces", json::array()}});
    REQUIRE(p);
    const json v = mudanza::poner(json::object(), fabrica(), *p, {{"enlaces", json::array()}}, true);
    std::vector<std::string> quedan;
    for (const auto &x : v["piezas"]["enlaces"]["lista"]) if (x.contains("u")) quedan.push_back(x["u"]);
    CHECK(quedan == std::vector<std::string>{"https://a.org/x", "http://b.org"});
}

TEST_CASE("mudanza: cortado, enorme, de otra cosa o de una versión más nueva") {
    const std::string t = mudanza::armar(efectivos(propios()), opciones, "", true).dump(2);
    for (size_t n = 0; n < t.size(); ++n) CHECK_FALSE(mudanza::entender(t.substr(0, n), opciones));
    CHECK_FALSE(mudanza::entender(std::string(mudanza::tope + 1, ' '), opciones));
    for (const char *x : {"", "[]", "null", "{}", R"({"horyzon":"escritorio"})", R"({"horyzon":1,"formato":1,"diseno":{}})"}) { INFO(x); CHECK_FALSE(mudanza::entender(x, opciones)); }
    CHECK_FALSE(mudanza::entender(std::string(500'000, '['), opciones));
    json hondo = 1;
    for (int i = 0; i < 50; ++i) hondo = json::array({hondo});
    const auto h = mudanza::entender(json{{"horyzon", "escritorio"}, {"formato", 1}, {"diseno", json::object()}, {"tuyo", {{"tareas", hondo}}}}.dump(), opciones);
    REQUIRE(h); CHECK((*h)["tuyo"]["tareas"].dump().size() < 20);
    json nuevo = json::parse(t);
    nuevo["formato"] = 9; nuevo["diseno"]["hologramas"] = true; nuevo["diseno"]["barra"]["forma"] = "anillo";
    const auto p = mudanza::entender(nuevo.dump(), opciones);
    REQUIRE(p);
    CHECK(mudanza::resumen(*p) == json::parse(R"({"barra":3,"sueltas":2,"otros":["dolar"],"tuyo":true,"nuevo":true,"recortado":true})"));
    CHECK(efectivos(mudanza::poner(json::object(), fabrica(), *p, opciones, false))["barra"] == propios()["barra"]);
}

TEST_CASE("mudanza: solo se lee un archivo común, y de un tamaño razonable") {
    Carpeta c;
    c.escribir("a", "1234");
    CHECK(leerAjeno(c.r / "a", 4) == "1234");
    CHECK_FALSE(leerAjeno(c.r / "a", 3));
    CHECK_FALSE(leerAjeno(c.r, 100));
    CHECK_FALSE(leerAjeno("/dev/zero", 100));
    REQUIRE(mkfifo((c.r / "cano").c_str(), S_IRUSR | S_IWUSR) == 0);
    CHECK_FALSE(leerAjeno(c.r / "cano", 100)); // sin quedarse esperando
}
