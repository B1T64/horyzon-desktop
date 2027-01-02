// SPDX-License-Identifier: GPL-3.0-only
// Lo que mutation testing mostró que se podía romper sin que fallara ninguna prueba del buscador.
#include "comun.hpp"
#include "buscar/aplicaciones.hpp"
#include "buscar/archivos.hpp"
#include "buscar/calculo.hpp"
#include <chrono>
#include <ctime>
#include <thread>
using namespace horyzon;
using namespace std::chrono_literals;
namespace fs = std::filesystem;

static double p(const char *q, const char *nombre, const char *generico = "", const char *id = "", const char *claves = "", double uso = 0) {
    Ficha f; f.nombre = Texto(nombre); f.generico = Texto(generico); f.id = Texto(id); f.claves = Texto(claves); f.uso = uso;
    return Consulta(q).puntaje(f);
}

TEST_CASE("buscador: las iniciales de un nombre, también las mayúsculas de adentro") {
    for (const auto &[nombre, son] : {std::pair{"YouTube", "yt"}, {"LibreOffice Writer", "low"}, {"GIMP", "g"}, {"0 9 z", "09z"}, {"zAb", "za"}, {"aZb", "az"}, {"aB", "ab"}}) { CAPTURE(nombre); CHECK(Texto(nombre).iniciales == son); }
    CHECK_FALSE(Texto("日本").iniciales.empty());
}

TEST_CASE("buscador: cuánto vale cada coincidencia") {
    // El nombre, qué es, el identificador y las palabras clave, en ese orden.
    CHECK(p("web", "web x") > p("web", "x", "web")); CHECK(p("web", "x", "web") > p("web", "x", "", "web"));
    CHECK(p("web", "x", "", "web") > p("web", "x", "", "", "web")); CHECK(p("web", "x", "", "", "web") > 0);
    // Si coinciden igual, gana el nombre más corto; también con un error de tipeo.
    CHECK(p("code", "code ab") > p("code", "code abcdef")); CHECK(p("codigo", "codgo") > p("codigo", "codgo abcdef"));
    CHECK(p("code", "xcodes code") > p("code", "xcode xcode")); // vale la mejor de las veces que aparece
    CHECK(p("steam", "Steam", "", "", "", 1) > p("steam", "Steam"));
    // Varias palabras: el promedio, en cualquier orden y sin contar espacios de más.
    CHECK(p("ab cd", "ab cd x") < p("ab", "ab")); CHECK(p("uno dos tres", "tres dos uno") > 0);
    CHECK(p("roblox  stu", "Roblox Studio") == p("roblox stu", "Roblox Studio"));
}

TEST_CASE("cuentas: lo que se escribe de otra forma") {
    for (const auto &[t, da] : {std::pair{"6/2", "3"}, {"6÷2", "3"}, {"3×4", "12"}, {"√(16)", "4"}, {"2π-2*pi", "0"}, {"10 mod 3", "1"}, {"10 mod 0", "-"}, {"cos(60)", "0,5"}, {"sin(30)", "0,5"}, {"tan(45)", "1"}, {"2abs(3)", "6"}, {"171!", "-"},
             {"20 °C a °F", "68 °F"}, {"0 c a k", "273,15 K"}, {"300 k a c", "26,85 °C"}, {"10 km  a m", "10\u202F000 m"}, {"1 semana en dias", "7 días"}, {"16 oz a g", "453,59237 g"},
             {"12345*1", "12\u202F345"}, {"-12345*1", "-12\u202F345"}, {"-1234*1", "-1234"}, {"1.234.567,5*1", "1\u202F234\u202F567,5"}, {"1.234+1,5", "2,734"},
             {"10x10", "100"}, {"20x3", "60"}, {"1+0xff", "256"}, {"0x10", "16"}, {"1+0x10", "17"}, {"0 x 5", "0"}, {"3 x4", "12"}, {"0!", "1"}, {"(2)x3", "6"}, {"3x(2)", "6"}}) {
        CAPTURE(t); const auto r = calcular(t); CHECK((r ? r->resultado : "-") == da);
    }
    CHECK(calcular("170!").has_value()); // el más grande que entra
}

TEST_CASE("aplicaciones: el uso ordena, se gasta con los días y se va con el programa") {
    Carpeta c;
    const auto crear = [&](const char *id, const std::string &nombre, const std::string &exec) { c.escribir("a/" + std::string(id) + ".desktop", "[Desktop Entry]\nType=Application\nName=" + nombre + "\nExec=" + exec + "\n"); };
    crear("dos", "Dos", "/usr/bin/brave-browser-stable"); crear("uno", "Uno", "gimp");
    const auto lee = [&] { return Aplicaciones({c.r / "a"}, c.r / "uso", "es"); };
    const auto primera = [](const Aplicaciones &a) { return a.buscar("", 5).at(0)->id; };
    const auto dia = [](int hace) { return std::to_string(std::time(nullptr) - hace * 86400LL); };
    CHECK(primera(lee()) == "dos"); CHECK(lee().buscar("", 5).size() == 2); CHECK(lee().buscar("", 1).size() == 1); // sin uso, por nombre
    CHECK(separarExec("\"a\\", "", "") == std::vector<std::string>{"a\\"}); // un comando cortado por la mitad no agrega basura
    c.escribir("uso", "10 " + dia(30) + " dos\n5 " + dia(0) + " uno\n"); CHECK(primera(lee()) == "uno");
    c.escribir("uso", "10 " + dia(1) + " dos\n5 " + dia(0) + " uno\n"); CHECK(primera(lee()) == "dos");
    fs::remove(c.r / "uso");
    { auto a = lee(); a.usar("uno"); CHECK(primera(a) == "uno"); }
    CHECK(primera(lee()) == "uno"); // y queda guardado
    // Lo que ya usabas en GNOME cuenta al empezar, pero en unos días manda el uso nuevo.
    fs::remove(c.r / "uso");
    c.escribir("gnome", "<application id=\"uno.desktop\" score=\"300\" last-seen=\"1\"/>\n<application id=\"dos.desktop\" score=\"100\" last-seen=\"1\"/>\n");
    auto a = lee(); a.importarGnome(c.r / "gnome"); CHECK(primera(a) == "uno");
    for (int i = 0; i < 25; ++i) a.usar("dos");
    CHECK(primera(a) == "dos");
    // Un proceso puede llamarse distinto que su comando, o tener el nombre cortado en 15 letras.
    for (const char *n : {"brave", "brave-browser-s"}) { CAPTURE(n); const auto *q = a.porProceso(n); REQUIRE(q); CHECK(q->id == "dos"); }
    CHECK(a.porProceso("brav") == nullptr); CHECK(a.porProceso("bra") == nullptr); REQUIRE(a.porProceso("gimp")); CHECK(a.porProceso("gimp")->id == "uno");
    fs::remove(c.r / "a/dos.desktop"); fs::last_write_time(c.r / "a", fs::file_time_type::clock::now() + 10s);
    CHECK(a.actualizar()); CHECK(a.todas().size() == 1); CHECK(a.porId("dos") == nullptr); CHECK(a.porVentana("dos") == nullptr);
}

TEST_CASE("archivos: el mejor primero, y los proyectos del más nuevo al más viejo") {
    Carpeta c;
    for (const char *n : {"b/c/informe x.txt", "x informe.txt", "informe x.txt", "d1/nota/a", "d2/nota"}) c.escribir(n, "x");
    CHECK(recorrer(c.r, 1000, 1).size() == 5); // un solo nivel: dos archivos y tres carpetas
    const std::string code = ".config/Code/User/workspaceStorage/";
    for (const auto &[n, carpeta, uri] : {std::tuple{"1", "proyecto viejo", "proyecto%20viejo"}, {"2", "proyecto ñu", "proyecto%20%C3%B1u"}, {"3", "proyecto viejo", "proyecto%20viejo"}}) {
        fs::create_directories(c.r / carpeta); c.escribir(code + n + "/workspace.json", "{\"folder\":\"file://" + (c.r / uri).string() + "\"}");
        fs::last_write_time(c.r / (code + n), fs::file_time_type::clock::now() - (n[0] == '2' ? 1h : 5h));
    }
    Archivos a(c.r); a.refrescar();
    for (int i = 0; i < 300 && !a.cuantos(); ++i) std::this_thread::sleep_for(10ms);
    const auto r = a.buscar(Consulta("informe"), 2);
    REQUIRE(r.size() == 2); CHECK(r[0].ruta() == c.r / "informe x.txt"); CHECK(r[1].ruta() == c.r / "b/c/informe x.txt"); // empieza igual, pero está más adentro
    const auto n = a.buscar(Consulta("nota"), 5);
    REQUIRE(n.size() == 2); CHECK(n[0].esCarpeta); // a igual nombre, la carpeta
    const auto ps = a.proyectos(Consulta("proyecto"), 5);
    REQUIRE(ps.size() == 2); CHECK(ps[0].nombre == "proyecto ñu"); CHECK(ps[1].nombre == "proyecto viejo");
    CHECK(a.proyectos(Consulta("proyecto"), 1).size() == 1); CHECK(a.proyectos(Consulta("zzz"), 5).empty());
    a.soltar(); CHECK(a.proyectos(Consulta("proyecto"), 5).empty());
}
