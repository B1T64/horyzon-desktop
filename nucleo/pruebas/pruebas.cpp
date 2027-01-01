// SPDX-License-Identifier: GPL-3.0-only
#include "acompanar.hpp"
#include "ajustes.hpp"
#include "sonido.hpp"
#include "sistema.hpp"
#include "aplicaciones.hpp"
#include "archivos.hpp"
#include "astros.hpp"
#include "erosion.hpp"
#include "lugar.hpp"
#include "cajon.hpp"
#include "calculo.hpp"
#include "compositor.hpp"
#include "copiado.hpp"
#include "grupos.hpp"
#include "luz.hpp"
#include "resorte.hpp"
#include "texto.hpp"
#include <catch2/catch_test_macros.hpp>
#include <catch2/generators/catch_generators.hpp>
#include <catch2/catch_approx.hpp>
#include <fstream>
#include <rapidcheck.h>
#include <thread>
#include <csignal>
#include <sys/wait.h>
#include <unistd.h>
using namespace horyzon;
using Catch::Approx;

static Ficha ficha(std::string n, std::string g = "", std::string k = "", double uso = 0) { return {Texto(n), Texto(g), Texto(k), Texto(""), uso}; }
static double p(const char *q, const Ficha &f) { return Consulta(q).puntaje(f); }

// Distancia de referencia (lenta y obvia) entre el patrón y el mejor pedazo del texto.
static int referencia(const std::string &t, const std::string &q) {
    std::vector<std::vector<int>> d(q.size() + 1, std::vector<int>(t.size() + 1, 0));
    for (size_t i = 1; i <= q.size(); ++i) {
        d[i][0] = i;
        for (size_t j = 1; j <= t.size(); ++j) {
            d[i][j] = std::min({d[i - 1][j] + 1, d[i][j - 1] + 1, d[i - 1][j - 1] + (q[i - 1] != t[j - 1])});
            if (i > 1 && j > 1 && q[i - 1] == t[j - 2] && q[i - 2] == t[j - 1]) d[i][j] = std::min(d[i][j], d[i - 2][j - 2] + 1);
        }
    }
    return *std::ranges::min_element(d.back());
}

TEST_CASE("buscador: orden que uno espera") {
    CHECK(p("disc", ficha("Discord")) > p("disc", ficha("Uso de discos")));
    CHECK(p("configuracion", ficha("Configuración")) > 0);
    CHECK(p("dicsord", ficha("Discord")) > 0);   // letras dadas vuelta
    CHECK(p("discrd", ficha("Discord")) > 0);    // falta una
    CHECK(p("vsc", ficha("Visual Studio Code")) > 0);
    CHECK(p("cadad", ficha("c a d a d")) > 0);   // lo encontró el azar: la prueba de abajo no contaba las iniciales
    CHECK(p("roblox stu", ficha("Roblox Studio")) > 0);
    CHECK(p("roblox xyz", ficha("Roblox Studio")) == 0); // todas las palabras
    CHECK(p("zz", ficha("Discord")) == 0);
    CHECK(p("gato", ficha("Calculator", "Navegador web")) == 0);
    CHECK(p("navegador", ficha("Brave", "Navegador web")) > 0);
    CHECK(p("di", ficha("Discord", "", "", 1)) > p("di", ficha("Discos", "", "", 0)));
    CHECK(p("steam", ficha("Steam")) > p("steam", ficha("Steam Link", "", "", 1))); // el nombre exacto gana al uso
}

TEST_CASE("buscador: el comparador rápido da lo mismo que el lento") {
    CHECK(rc::check("una edición como máximo", [] {
        const auto letra = rc::gen::elementOf(std::string("abcd "));
        const auto t = *rc::gen::container<std::string>(letra);
        const auto q = *rc::gen::suchThat(rc::gen::container<std::string>(rc::gen::elementOf(std::string("abcd"))), [](const std::string &s) { return s.size() >= 5 && s.size() < 40; });
        std::string iniciales; for (size_t i = 0; i < t.size(); ++i) if (t[i] != ' ' && (!i || t[i - 1] == ' ')) iniciales += t[i]; // también valen: "vsc"
        RC_ASSERT((Consulta(q).puntaje(ficha(t)) > 0) == (iniciales.contains(q) || (referencia(t, q) <= 1 && !t.empty())));
    }));
    CHECK(rc::check("no se rompe con cualquier texto", [](const std::string &a, const std::string &b) { RC_ASSERT(Consulta(a).puntaje(ficha(b, a, b)) >= 0); }));
}

TEST_CASE("cuentas") {
    const auto c = [](const char *t) { const auto r = calcular(t); return r ? r->resultado : "-"; };
    CHECK(c("2+2") == "4"); CHECK(c("2+3*4") == "14"); CHECK(c("-2^2") == "-4"); CHECK(c("2^3^2") == "512");
    CHECK(c("0,1+0,2") == "0,3"); CHECK(c("3x4") == "12"); CHECK(c("3 x (2+1)") == "9"); CHECK(c("0xff") == "255"); CHECK(c("0xff+1") == "256");
    CHECK(c("15% de 200") == "30"); CHECK(c("200+10%") == "220"); CHECK(c("200-10%") == "180"); CHECK(c("2(3+4)") == "14");
    CHECK(c("raiz(16)") == "4"); CHECK(c("sen(30)") == "0,5"); CHECK(c("5!") == "120"); CHECK(c("=7*6=") == "42"); CHECK(c("1.234,5+1") == "1235,5");
    CHECK(c("10 km a millas") == "6,21371192237 millas"); CHECK(c("100 f a c") == "37,7777777778 °C"); CHECK(c("1 gib en mib") == "1024 MiB");
    CHECK(c("90 min en horas") == "1,5 h"); CHECK(c("100 studs a metros") == "28 m"); CHECK(c("10000*10") == "100\u202F000");
    for (const char *n : {"2048", "7zip", "discord", "1/0", "3d", "", "-", "((", "10 km a kg", "raiz", "2+", "abs"}) CHECK(c(n) == "-");
    CHECK(rc::check("nunca se cae", [] { calcular(*rc::gen::container<std::string>(rc::gen::elementOf(std::string("0123456789+-*/()%!^., xeabdkmsqrtpi")))); }));
    CHECK(rc::check("suma y resta", [](int a, int b) { const auto r = calcular(std::to_string(a) + "+(" + std::to_string(b) + ")"); RC_ASSERT(r.has_value()); }));
    calcular(std::string(299, '('));
    calcular(std::string(299, '-'));
}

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

TEST_CASE("Exec de los .desktop") {
    CHECK(separarExec("/usr/bin/flatpak run --file-forwarding org.x -- @@u %u @@", "X", "") == std::vector<std::string>{"/usr/bin/flatpak", "run", "--file-forwarding", "org.x", "--"});
    CHECK(separarExec("\"/a b/c\" --n %c 100%%", "Mi App", "") == std::vector<std::string>{"/a b/c", "--n", "Mi App", "100%"});
}

TEST_CASE("aplicaciones: lee, tapa, esconde y recuerda el uso") {
    namespace fs = std::filesystem;
    const fs::path d = fs::current_path() / ("prueba-" + std::to_string(getpid()));
    fs::create_directories(d / "a"); fs::create_directories(d / "b");
    const auto crear = [&](const char *r, const char *t) { std::ofstream(d / r) << "[Desktop Entry]\nType=Application\n" << t; };
    crear("a/uno.desktop", "Name=Uno mio\nExec=uno\n");
    crear("b/uno.desktop", "Name=Uno viejo\nExec=uno\n");
    crear("b/dos.desktop", "Name=Two\nName[es]=Dos\nExec=dos %U\nStartupWMClass=DosVentana\nCategories=Game;\n[Desktop Action x]\nName=Otra\nExec=no\n");
    crear("b/tres.desktop", "Name=Tres\nExec=tres\nNoDisplay=true\n");
    {
        Aplicaciones a({d / "a", d / "b"}, d / "uso", "es");
        REQUIRE(a.todas().size() == 2);
        CHECK(a.porId("uno")->nombre == "Uno mio");
        CHECK(a.porId("dos")->nombre == "Dos"); CHECK(a.porId("dos")->juego);
        CHECK(a.porId("dos")->comando == std::vector<std::string>{"dos"});
        CHECK(a.porVentana("dosventana")->id == "dos");
        CHECK(a.buscar("two", 5).size() == 1); // también por el nombre en inglés
        a.usar("dos"); a.usar("dos");
        CHECK(a.buscar("", 5)[0]->id == "dos");
        CHECK_FALSE(a.actualizar());
    }
    CHECK(Aplicaciones({d / "a", d / "b"}, d / "uso", "es").buscar("", 5)[0]->id == "dos");
    fs::remove_all(d);
}

static json ventana(int id, const char *app, int esc, bool foco = false, bool flot = false, double x = 0, double y = 0, int w = 900, int h = 900) {
    return {{"id", id}, {"app_id", app}, {"title", app}, {"workspace_id", esc}, {"is_focused", foco}, {"is_floating", flot}, {"is_urgent", false},
        {"layout", {{"pos_in_scrolling_layout", flot ? json() : json{1, 1}}, {"tile_size", {w, h}}, {"window_size", {w, h}}, {"tile_pos_in_workspace_view", flot ? json{x, y} : json()}, {"window_offset_in_tile", {0, 0}}}}};
}
static json escritorio(int id, int idx, json nombre, bool foco) { return {{"id", id}, {"idx", idx}, {"name", nombre}, {"output", "X"}, {"is_active", foco}, {"is_focused", foco}, {"is_urgent", false}, {"active_window_id", nullptr}}; }
static void preparar(Estado &e, json ventanas) {
    e.leer({{"WorkspacesChanged", {{"workspaces", {escritorio(1, 1, "cajon", false), escritorio(2, 2, nullptr, true), escritorio(3, 3, nullptr, false)}}}}});
    e.leer({{"WindowsChanged", {{"windows", ventanas}}}});
}

TEST_CASE("estado: ventanas, dock y pantalla completa") {
    Estado e;
    preparar(e, {ventana(10, "a", 2, true, true, 100, 100, 300, 300), ventana(11, "b", 1)});
    CHECK_FALSE(e.tapaDock());
    CHECK(e.resumen()["escritorios"].size() == 2); // el cajón no se ve
    CHECK(e.escondida(e.ventanas[11]));
    e.leer({{"WindowOpenedOrChanged", {{"window", ventana(10, "a", 2, true, true, 800, 900, 300, 300)}}}});
    CHECK(e.tapaDock());
    e.leer({{"WindowOpenedOrChanged", {{"window", ventana(12, "c", 2, true, false, 0, 0, 1920, 1080)}}}});
    CHECK(e.pantallaCompleta()); CHECK_FALSE(e.ventanas[10].foco);
    e.leer({{"WorkspaceActivated", {{"id", 3}, {"focused", true}}}});
    CHECK(e.enfocado()->id == 3); CHECK_FALSE(e.tapaDock());
    e.leer({{"WindowClosed", {{"id", 12}}}});
    CHECK_FALSE(e.pantallaCompleta()); CHECK_FALSE(e.leer({{"AlgoNuevo", {{"x", 1}}}}));
}

TEST_CASE("cajón: abre, muestra, esconde y no se lleva ventanas ajenas") {
    Estado e;
    std::vector<std::string> hechos;
    std::vector<json> todo;
    Cajon c(e, [&](const json &o) { hechos.push_back(o["Action"].begin().key()); todo.push_back(o["Action"].begin().value()); });
    c.gavetas = {{"chat", "Chat", "", {"discord"}, {"discord"}, .6, .7, false, {}}, {"term", "Terminal", "", {"ptyxis"}, {"ptyxis"}, .6, .5, true, {}}};
    preparar(e, {ventana(10, "ptyxis", 2, true)});
    c.alternar("chat");
    CHECK(hechos == std::vector<std::string>{"Spawn"});
    c.alternar("chat");
    CHECK(hechos.size() == 1); // no lo abre dos veces
    e.leer({{"WindowOpenedOrChanged", {{"window", ventana(20, "discord", 2, true)}}}});
    c.alAbrir(e.ventanas[20]);
    CHECK(hechos.back() == "FocusWindow");
    e.leer({{"WindowOpenedOrChanged", {{"window", ventana(20, "discord", 2, true, true, 300, 14)}}}});
    CHECK(c.resumen()[0]["visible"]);
    hechos.clear(); todo.clear();
    c.alternar("chat");
    CHECK(hechos == std::vector<std::string>{"MoveFloatingWindow"});
    REQUIRE(c.pendiente());
    c.tic(*c.pendiente());
    CHECK(hechos.back() == "MoveWindowToWorkspace"); CHECK(todo.back()["reference"]["Id"] == 1);
    CHECK_FALSE(c.pendiente());
    hechos.clear();
    c.alternar("term"); // hay un ptyxis abierto, pero es del usuario: abre otro
    CHECK(hechos == std::vector<std::string>{"Spawn"});
}

TEST_CASE("cajón: el escritorio oculto nace, se saltea y desaparece") {
    Estado e;
    std::vector<std::pair<std::string, json>> h;
    Cajon c(e, [&](const json &o) { h.emplace_back(o["Action"].begin().key(), o["Action"].begin().value()); });
    const auto espacios = [&](json l) { e.leer({{"WorkspacesChanged", {{"workspaces", l}}}}); };
    const auto abierta = [&](json v) { e.leer({{"WindowOpenedOrChanged", {{"window", v}}}}); };
    espacios({escritorio(2, 1, nullptr, true), escritorio(3, 2, nullptr, false)});
    e.leer({{"WindowsChanged", {{"windows", {ventana(10, "a", 2, true), ventana(11, "b", 2)}}}}});
    c.ordenar();
    CHECK(h.empty());
    c.minimizar(); // le pone nombre al último, que está vacío
    REQUIRE(h.size() == 2);
    CHECK(h[0].first == "SetWorkspaceName"); CHECK(h[0].second["workspace"]["Id"] == 3);
    CHECK(h[1].second == json{{"window_id", 10}, {"reference", {{"Name", "cajon"}}}, {"focus", false}});
    h.clear();
    espacios({escritorio(2, 1, nullptr, true), escritorio(3, 2, "cajon", false), escritorio(4, 3, nullptr, false)});
    c.ordenar();
    CHECK(h.empty()); // vacío, pero la ventana está en camino
    abierta(ventana(10, "a", 3));
    c.ordenar();
    CHECK(h.empty()); CHECK_FALSE(c.deGaveta(10));
    SECTION("con la rueda o Súper+2 se saltea, para los dos lados") {
        e.leer({{"WorkspaceActivated", {{"id", 3}, {"focused", true}}}});
        c.ordenar();
        REQUIRE(h.size() == 1); CHECK(h[0].first == "FocusWorkspace"); CHECK(h[0].second["reference"]["Id"] == 4);
        e.leer({{"WorkspaceActivated", {{"id", 4}, {"focused", true}}}}); c.ordenar();
        e.leer({{"WorkspaceActivated", {{"id", 3}, {"focused", true}}}}); c.ordenar();
        CHECK(h.back().second["reference"]["Id"] == 2);
    }
    SECTION("elegido en la vista pasa a ser uno más") {
        e.vista = true;
        e.leer({{"WorkspaceActivated", {{"id", 3}, {"focused", true}}}}); c.ordenar();
        CHECK(h.empty());
        e.vista = false; c.ordenar();
        REQUIRE(h.size() == 1); CHECK(h[0].first == "UnsetWorkspaceName");
    }
    SECTION("una ventana llevada abajo sigue de largo; soltada ahí en la vista, se guarda") {
        abierta(ventana(11, "b", 3)); c.ordenar();
        REQUIRE(h.size() == 1); CHECK(h[0].first == "MoveWindowToWorkspace"); CHECK(h[0].second["window_id"] == 11); CHECK(h[0].second["reference"]["Id"] == 2);
        h.clear(); e.vista = true; c.ordenar(); e.vista = false; c.ordenar();
        CHECK(h.empty());
    }
    SECTION("siempre último, y se va al vaciarse") {
        espacios({escritorio(2, 1, nullptr, true), escritorio(3, 2, "cajon", false), escritorio(4, 3, nullptr, false), escritorio(5, 4, nullptr, false)});
        c.ordenar();
        REQUIRE(h.size() == 1); CHECK(h[0].first == "MoveWorkspaceToIndex"); CHECK(h[0].second["index"] == 3);
        c.traer(10);
        CHECK(h.back().first == "FocusWindow"); CHECK(h[h.size() - 2].second["reference"]["Id"] == 2); // acomodada, sin flotar
        abierta(ventana(10, "a", 2)); c.ordenar();
        CHECK(h.back().first == "UnsetWorkspaceName");
    }
}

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

struct Carpeta { // vacía y propia de la prueba
    std::filesystem::path r = std::filesystem::temp_directory_path() / ("horyzon-prueba-" + std::to_string(getpid()));
    Carpeta() { std::filesystem::create_directories(r); }
    ~Carpeta() { std::filesystem::remove_all(r); }
    void escribir(const std::string &n, const std::string &t) const { std::filesystem::create_directories((r / n).parent_path()); std::ofstream(r / n) << t; }
    std::string leer(const std::string &n) const { std::ifstream f(r / n); return {std::istreambuf_iterator<char>(f), {}}; }
};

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

TEST_CASE("ajustes: un valor mal escrito se saltea y el resto vale") {
    const auto f = std::filesystem::temp_directory_path() / ("horyzon-tipos-" + std::to_string(getpid()) + ".json");
    guardarArchivo(f, R"({"lista":5,"tema":{"radio":"grande","letra":"Otra"},"juegos":["a",3],"numero":2.5,"mio":[1]})");
    Ajustes a(json::parse(R"({"lista":["x"],"tema":{"radio":16,"letra":"Una"},"juegos":["b"],"numero":1})"), f);
    CHECK(a.todos() == json::parse(R"({"lista":["x"],"tema":{"radio":16,"letra":"Otra"},"juegos":["a"],"numero":2.5,"mio":[1]})"));
    CHECK(a.cambiar({{"lista", {"y"}}})); // corregirlo desde la interfaz alcanza
    CHECK(a.todos()["lista"] == json({"y"}));
    std::filesystem::remove(f);
}

TEST_CASE("archivos: encuentra lo propio y saltea lo generado y lo oculto") {
    Carpeta c;
    for (const char *n : {"Documentos/Apunte de Física.pdf", "proy/src/main.cpp", "proy/node_modules/x/main.js", "proy/build/main.o", ".oculto/main.txt"}) c.escribir(n, "x");
    auto l = recorrer(c.r, 1000, 7);
    std::vector<std::string> n; for (auto &a : l) if (!a.esCarpeta) n.push_back(a.nombre);
    std::ranges::sort(n);
    CHECK(n == std::vector<std::string>{"Apunte de Física.pdf", "main.cpp"});
    CHECK(recorrer(c.r, 2, 7).size() == 2);
    c.escribir("vs/1/workspace.json", "{\"folder\":\"file://" + (c.r / "proy").string() + "\"}");
    c.escribir("vs/2/workspace.json", "{\"folder\":\"vscode-remote://x/y\"}");
    auto p = proyectosDeCode(c.r / "vs");
    REQUIRE(p.size() == 1); CHECK(p[0].nombre == "proy");
    Archivos a(c.r); a.refrescar();
    for (int i = 0; i < 100 && !a.cuantos(); ++i) std::this_thread::sleep_for(std::chrono::milliseconds(10));
    auto r = a.buscar(Consulta("fisica"), 5);
    REQUIRE(r.size() == 1); CHECK(r[0].ruta().ends_with("Documentos/Apunte de Física.pdf"));
    a.soltar(); CHECK(a.cuantos() == 0);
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

TEST_CASE("Hyprland: se ve igual que niri y las órdenes se traducen") {
    const json monitores = json::parse(R"([{"id":0,"name":"DP-1","x":100,"y":0,"width":1920,"height":1080,"scale":1.0,"focused":true,"reserved":[0,46,0,0],"activeWorkspace":{"id":2,"name":"2"}}])");
    const json escritorios = json::parse(R"([{"id":2,"name":"2","monitor":"DP-1"},{"id":1,"name":"1","monitor":"DP-1"},{"id":-98,"name":"special:cajon","monitor":"DP-1"}])");
    const json ventanas = json::parse(R"([{"address":"0x5a","mapped":true,"at":[150,96],"size":[800,600],"workspace":{"id":2,"name":"2"},"floating":true,"monitor":0,"class":"foot","title":"uno"},
        {"address":"0x5b","mapped":true,"at":[0,0],"size":[10,10],"workspace":{"id":-98,"name":"special:cajon"},"floating":true,"monitor":0,"class":"discord","title":"dos"}])");
    Estado e;
    for (const auto &x : hyprland::eventos(ventanas, escritorios, monitores, {{"address", "0x5a"}})) CHECK(e.leer(x));
    CHECK(e.enfocado()->id == 2); CHECK(e.ventanaEnfocada()->titulo == "uno");
    CHECK(e.ventanas.at(0x5a).x == 50); CHECK(e.ventanas.at(0x5a).y == 50);
    CHECK(e.escondida(e.ventanas.at(0x5b))); CHECK(e.resumen()["escritorios"].size() == 2);
    hyprland::Traductor t; t.x = 100; t.y = 46;
    // Las dos las encontró el fuzzing: reabrir los programas en su espacio y acomodar se cortaban por la mitad.
    CHECK(t.ordenes(ordenes::accion("MoveWindowToWorkspace", {{"window_id", 0x55}, {"reference", {{"Index", 3}}}, {"focus", false}})) == std::vector<std::string>{"dispatch movetoworkspacesilent 3,address:0x55"});
    CHECK(t.ordenes(ordenes::accion("SetWindowWidth", {{"id", 0x55}, {"change", {{"SetProportion", 50.}}}})).empty());
    using V = std::vector<std::string>;
    CHECK(t.ordenes(ordenes::enfocar(0x5a)) == V{"dispatch focuswindow address:0x5a"});
    CHECK(t.ordenes(ordenes::mover(0x5a, hyprland::idCajon, false)) == V{"dispatch movetoworkspacesilent special:cajon,address:0x5a"});
    CHECK(t.ordenes(ordenes::mover(0x5a, 2, true)) == V{"dispatch movetoworkspace 2,address:0x5a"});
    CHECK(t.ordenes(ordenes::posicion(0x5a, 10, -20)) == V{"dispatch movewindowpixel exact 110 26,address:0x5a"});
    const auto tam = ordenes::tamano(0x5a, 640, 480);
    CHECK(t.ordenes(tam[0]).empty()); CHECK(t.ordenes(tam[1]) == V{"dispatch resizewindowpixel exact 640 480,address:0x5a"});
    CHECK(t.ordenes(ordenes::lanzar({"foot", "-T", "it's; rm"})) == V{"dispatch exec 'foot' '-T' 'it'\\''s; rm'"});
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

static Estado dosEspacios() {
    Estado e;
    e.escritorios[1] = {.id = 1, .indice = 1, .nombre = "cajon", .salida = "A"};
    e.escritorios[2] = {.id = 2, .indice = 2, .salida = "A", .activo = true, .foco = true};
    e.escritorios[3] = {.id = 3, .indice = 3, .salida = "A"};
    e.ventanas[7] = {.id = 7, .escritorio = 2, .app = "brave-browser", .titulo = "Pantalla en Pantalla"};
    e.ventanas[8] = {.id = 8, .escritorio = 2, .app = "code", .titulo = "x"};
    return e;
}
TEST_CASE("pegadas: el video flotante te sigue y el resto no") {
    Estado e = dosEspacios();
    std::vector<json> hechas;
    Pegadas p(e, [&](const json &o) { hechas.push_back(o); });
    p.titulos = {"pantalla en pantalla"};
    p.revisar();
    CHECK(p.tiene(7)); CHECK_FALSE(p.tiene(8));
    hechas.clear();
    p.revisar();
    CHECK(hechas.empty()); // sin cambios no manda nada
    e.escritorios[2].foco = false; e.escritorios[3].foco = true;
    p.revisar();
    REQUIRE(hechas.size() == 1);
    CHECK(hechas[0] == ordenes::mover(7, 3, false));
    e.ventanas[7].escritorio = 3; hechas.clear();
    CHECK_FALSE(p.alternar(7)); // si la soltás, no se vuelve a pegar sola
    e.escritorios[3].foco = false; e.escritorios[2].foco = true;
    p.revisar();
    CHECK(hechas.empty());
    p.alternar(8);
    e.escritorios[2].foco = false; e.escritorios[1].foco = true; hechas.clear();
    p.revisar();
    CHECK(hechas.empty()); // nunca se mete en el cajón
    e.ventanas.clear();
    p.revisar();
    CHECK_FALSE(p.tiene(8));
}

TEST_CASE("cuadros: van con el programa que los pidió, y tocarlo te lleva al cuadro") {
    Estado e = dosEspacios();
    std::vector<json> hechas;
    Cuadros c(e, [&](const json &o) { hechas.push_back(o); });
    const auto foco = [&](Id id) { for (auto &[k, v] : e.ventanas) v.foco = k == id; c.revisar(); };
    foco(8); foco(7);
    e.ventanas[9] = {.id = 9, .escritorio = 2, .app = "org.gnome.Nautilus", .titulo = "x desea guardar", .flotante = true};
    c.alAbrir(e.ventanas[9]); foco(9);
    CHECK(hechas.empty()); // recién abierto está donde tiene que estar
    foco(8);
    CHECK(hechas.empty()); // las demás ventanas siguen andando
    foco(7);
    REQUIRE(hechas.size() == 1); CHECK(hechas[0] == ordenes::enfocar(9));
    c.revisar();
    CHECK(hechas.size() == 1); // una sola vez por toque
    foco(9); hechas.clear();
    e.ventanas[7].escritorio = 3; c.revisar();
    REQUIRE(hechas.size() == 1); CHECK(hechas[0] == ordenes::mover(9, 3, false));
    e.ventanas[9].escritorio = 3; hechas.clear();
    e.ventanas[7].escritorio = 1; c.revisar();
    CHECK(hechas.empty()); // no se mete en el cajón
    e.ventanas[7].escritorio = 3; e.ventanas[9].escritorio = 1; c.revisar();
    CHECK(hechas.empty()); // si guardaste el cuadro, queda guardado hasta que toques el programa
    foco(7);
    REQUIRE(hechas.size() == 2); CHECK(hechas[0] == ordenes::mover(9, 3, false)); CHECK(hechas[1] == ordenes::enfocar(9));
    e.ventanas.erase(9); foco(8); hechas.clear(); foco(7);
    CHECK(hechas.empty()); // cerrado el cuadro, el programa vuelve a ser común
    e.ventanas[10] = {.id = 10, .escritorio = 2, .app = "org.gnome.Nautilus", .titulo = "Descargas"};
    c.alAbrir(e.ventanas[10]); foco(10); foco(7);
    CHECK(hechas.empty()); // una ventana común de Archivos no es un cuadro
}

TEST_CASE("reabrir: guarda lo estable, no lo que queda al apagar") {
    const auto dir = std::filesystem::temp_directory_path() / ("horyzon-reabrir-" + std::to_string(getpid()));
    const auto t = Reabrir::Reloj::now();
    {
        Reabrir r(dir / "sesion.json");
        CHECK(r.empezar(t).empty());
        r.anotar({{"code", 2}, {"brave", 3}}, t);
        REQUIRE(r.pendiente());
        r.tic(t + std::chrono::seconds(11));
        r.anotar({{"code", 2}}, t + std::chrono::seconds(20)); // se está apagando
    }
    Reabrir r(dir / "sesion.json");
    CHECK(r.empezar(t) == Reabrir::Lista{{"code", 2}, {"brave", 3}});
    CHECK_FALSE(r.alAbrir("otro"));
    CHECK(r.alAbrir("brave") == 3);
    CHECK_FALSE(r.alAbrir("brave")); // la segunda ventana queda donde se abrió
    { std::ofstream(dir / "roto.json") << "[[1,2],\"x\",[\"a\"]"; }
    CHECK(Reabrir(dir / "roto.json").empezar(t).empty());
    std::filesystem::remove_all(dir);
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

TEST_CASE("grupos: cada plantilla usa todas las ventanas") {
    CHECK(Grupos::columnas("grilla", 3) == std::vector{1, 2});
    CHECK(Grupos::columnas("grilla", 4) == std::vector{2, 2});
    CHECK(Grupos::columnas("grilla", 5) == std::vector{1, 2, 2});
    CHECK(Grupos::columnas("principal", 4) == std::vector{1, 3});
    CHECK(Grupos::columnas("lado", 3) == std::vector{1, 1, 1});
    CHECK(Grupos::columnas("pestanas", 3) == std::vector{3});
    CHECK(Grupos::columnas("grilla", 0).empty());
    CHECK(rc::check("suman n, y ninguna columna queda vacía", [] {
        const int n = *rc::gen::inRange(1, 40);
        const std::string f = *rc::gen::element<std::string>("lado", "grilla", "principal", "pestanas");
        int suma = 0;
        for (const int c : Grupos::columnas(f, n)) { RC_ASSERT(c > 0); suma += c; }
        RC_ASSERT(suma == n);
    }));
}

TEST_CASE("grupos: ordenar por tipo no pierde ventanas y se deshace") {
    CHECK(tipoDe("Network;FileTransfer;Game;") == "Juegos");
    CHECK(tipoDe("GNOME;GTK;System;TerminalEmulator;") == "Programar");
    CHECK(tipoDe("Network;WebBrowser;") == "Internet");
    CHECK(tipoDe("System;Utility;PackageManager;Network;Settings;") == "Varios");
    CHECK(tipoDe("Audio;Music;Player;AudioVideo;") == "Multimedia");
    CHECK(tipoDe("") == "Varios");
    CHECK(rc::check("un niri de mentira", [] {
        Estado e;
        const int n = *rc::gen::inRange(1, 4), cuantas = *rc::gen::inRange(1, 12);
        for (int i = 1; i <= n + 1; ++i) e.escritorios[i] = {Id(i), i, "", "A", i == 1, i == 1}; // el último, vacío
        std::map<Id, std::string> tipo;
        for (int i = 0; i < cuantas; ++i) {
            const Id id = 100 + i;
            e.ventanas[id] = {.id = id, .escritorio = Id(*rc::gen::inRange(1, n + 1)), .columna = i + 1, .fila = 1};
            tipo[id] = *rc::gen::element<std::string>("a", "b", "c", "raro");
        }
        Id nuevo = 50;
        // Como niri: siempre hay uno vacío al final y los demás vacíos se van.
        const auto acomodarse = [&] {
            std::vector<Escritorio> l;
            for (auto &[k, x] : e.escritorios) if (x.foco || std::ranges::any_of(e.ventanas, [&](auto &v) { return v.second.escritorio == k; })) l.push_back(x);
            std::ranges::sort(l, {}, &Escritorio::indice);
            const auto vacio = std::ranges::max_element(e.escritorios, {}, [](auto &x) { return x.second.indice; })->second;
            const bool usado = std::ranges::any_of(l, [&](auto &x) { return x.id == vacio.id; });
            l.push_back(usado ? Escritorio{++nuevo, 0, "", "A"} : vacio);
            e.escritorios.clear();
            for (size_t i = 0; i < l.size(); ++i) { l[i].indice = int(i) + 1; e.escritorios[l[i].id] = l[i]; }
        };
        acomodarse();
        // El motor lee el estado de antes mientras ordena, porque los eventos llegan después: por eso va una copia.
        Estado viejo = e;
        Grupos g(viejo, [&](const json &o) -> json {
            if (o == "Workspaces") { json l = json::array(); for (auto &[k, x] : e.escritorios) l.push_back({{"id", k}, {"idx", x.indice}, {"output", "A"}}); return {{"Ok", {{"Workspaces", l}}}}; }
            const auto &a = o["Action"].begin();
            if (a.key() == "MoveWindowToWorkspace") {
                const Id d = a.value()["reference"]["Id"];
                RC_ASSERT(e.escritorios.contains(d)); // nunca a uno que ya no está
                e.ventanas.at(a.value()["window_id"]).escritorio = d;
                acomodarse();
            }
            return {{"Ok", "Handled"}};
        });
        const auto grupos = [&](const Estado &s) { std::map<Id, std::set<Id>> m; for (auto &[k, v] : s.ventanas) m[v.escritorio].insert(k); std::set<std::set<Id>> r; for (auto &[k, x] : m) r.insert(x); return r; };
        const auto antes = grupos(e);
        const int movidas = g.porTipo({"a", "b", "c", "otros"}, [&](const Ventana &v) { return tipo[v.id]; }, {});
        for (auto &[k, v] : e.ventanas) for (auto &[k2, v2] : e.ventanas) RC_ASSERT((v.escritorio == v2.escritorio) == (tipo[k] == tipo[k2]));
        viejo = e;
        if (movidas) { RC_ASSERT(g.deshacer()); RC_ASSERT(grupos(e) == antes); }
        RC_ASSERT(!g.deshacer());
    }));
}

TEST_CASE("grupos: al abrir y cerrar, las ventanas entran todas") {
    CHECK(rc::check("un niri de mentira con columnas", [] {
        Estado e;
        e.escritorios[1] = {1, 1, "", "A", true, true};
        e.escritorios[2] = {2, 2, "", "A"};
        std::vector<std::vector<Id>> columnas;
        std::map<Id, double> ancho;
        int ordenes = 0;
        const auto anotar = [&] {
            for (size_t c = 0; c < columnas.size(); ++c) for (size_t f = 0; f < columnas[c].size(); ++f) { auto &v = e.ventanas.at(columnas[c][f]); v.columna = int(c) + 1; v.fila = int(f) + 1; }
        };
        const auto donde = [&](Id v) { for (size_t c = 0; c < columnas.size(); ++c) if (std::ranges::contains(columnas[c], v)) return c; RC_FAIL("ventana que no está"); return size_t(0); };
        Grupos g(e, [&](const json &o) -> json {
            if (o.is_string()) return {};
            ++ordenes;
            const auto &a = o["Action"].begin();
            const Id v = a.value().value("id", Id{});
            if (a.key() == "FocusWindow") e.escritorios[1].ventana = v;
            else if (a.key() == "SetWindowWidth") ancho[v] = a.value()["change"]["SetProportion"];
            else if (a.key().starts_with("ConsumeOrExpel")) { // el estado cambia después, cuando llegan los avisos
                const size_t c = donde(v);
                const bool sola = columnas[c].size() == 1, izquierda = a.key().ends_with("Left");
                if (sola && izquierda && c == 0) return {};
                std::erase(columnas[c], v);
                if (sola) { columnas[izquierda ? c - 1 : c + 1].push_back(v); columnas.erase(columnas.begin() + long(c)); }
                else columnas.insert(columnas.begin() + long(izquierda ? c : c + 1), std::vector<Id>{v});
            }
            return {{"Ok", "Handled"}};
        });
        Id ultima = 100;
        for (const bool abre : *rc::gen::container<std::vector<bool>>(rc::gen::weightedElement<bool>({{3, true}, {1, false}}))) {
            const Id foco = e.escritorios[1].ventana.value_or(0);
            std::vector<Id> orden;
            for (const auto &c : columnas) orden.insert(orden.end(), c.begin(), c.end());
            if (abre) {
                ++ultima;
                e.ventanas[ultima] = {.id = ultima, .escritorio = 1};
                columnas.insert(columnas.begin() + (columnas.empty() ? 0 : long(donde(foco)) + 1), std::vector<Id>{ultima});
                e.escritorios[1].ventana = ultima;
            } else if (!orden.empty()) {
                const Id v = *rc::gen::elementOf(orden);
                std::erase(columnas[donde(v)], v);
                std::erase_if(columnas, [](const auto &c) { return c.empty(); });
                e.ventanas.erase(v);
                if (foco == v) e.escritorios[1].ventana = columnas.empty() ? std::nullopt : std::optional(columnas[0][0]);
            }
            const auto quien = e.escritorios[1].ventana;
            anotar();
            g.revisar();
            anotar();
            std::vector<int> forma;
            double suma = 0;
            for (const auto &c : columnas) { forma.push_back(int(c.size())); suma += ancho.at(c[0]); }
            RC_ASSERT(forma == Grupos::columnas("grilla", int(e.ventanas.size())));
            RC_ASSERT(columnas.empty() || std::abs(suma - 100) < .01);
            RC_ASSERT(e.escritorios[1].ventana == quien); // el foco vuelve a donde estaba
            const int antes = ordenes;
            g.revisar();
            RC_ASSERT(ordenes == antes); // si no entró ni salió ninguna, no toca nada
        }
    }));
}

TEST_CASE("grupos: la que se abre mientras se acomoda va después de la que usabas, y con el foco") {
    const bool aMano = GENERATE(true, false); const int cuando = GENERATE(1, 2, 3, 4, 5); const Id usada = GENERATE(Id{5}, Id{6}, Id{7});
    Estado e;
    e.escritorios[1] = {1, 1, "", "A", true, true};
    std::vector<Id> orden{5, 6, 7};
    const auto numerar = [&] { for (size_t i = 0; i < orden.size(); ++i) { auto &v = e.ventanas[orden[i]]; v.id = orden[i]; v.escritorio = 1; v.columna = int(i) + 1; v.fila = 1; } };
    numerar(); e.escritorios[1].ventana = usada;
    int van = 0; bool abrio = false;
    Grupos g(e, [&](const json &o) -> json {
        if (o.is_string()) return {};
        const auto a = o["Action"].begin(); auto &foco = e.escritorios[1].ventana;
        if (a.key() == "FocusWindow") {
            foco = a.value()["id"].get<Id>();
            if (++van == cuando) { orden.insert(std::ranges::find(orden, *foco) + 1, 8); foco = 8; abrio = true; numerar(); } // niri la pone al lado de la que tiene el foco
        } else if (a.key() == "MoveColumnToIndex") { std::erase(orden, *foco); orden.insert(orden.begin() + a.value()["index"].get<int>() - 1, *foco); numerar(); }
        return {};
    });
    if (aMano) g.acomodar("lado", usada); else g.revisar();
    if (!abrio) return;
    CHECK(e.escritorios[1].ventana == Id{8});
    CHECK(std::ranges::find(orden, Id{8}) > std::ranges::find(orden, usada));
}

TEST_CASE("grupos: lo que no hay que acomodar solo") {
    Estado e;
    e.escritorios[1] = {1, 1, "", "A", true, true};
    std::vector<std::string> pedidas;
    Grupos g(e, [&](const json &o) -> json { if (o.is_string()) return {}; pedidas.push_back(o["Action"].begin().key()); return {{"Ok", "Handled"}}; });
    e.ventanas[5] = {.id = 5, .escritorio = 1, .columna = 1, .fila = 1};
    g.yaEstaban();
    g.revisar();
    CHECK(pedidas.empty()); // al arrancar queda todo como estaba
    e.ventanas[6] = {.id = 6, .escritorio = 1, .flotante = true};
    g.revisar();
    CHECK(pedidas.empty()); // un cuadro flotante no achica nada
    e.ventanas[7] = {.id = 7, .escritorio = 1, .columna = 2, .fila = 1, .ancho = 1920, .alto = 1080};
    g.revisar();
    CHECK(pedidas.empty()); // un juego en pantalla completa no se toca
    e.ventanas[7].ancho = 900;
    g.revisar();
    CHECK(!pedidas.empty()); // y al salir de ella, sí
    CHECK(std::ranges::count(pedidas, "SetColumnDisplay") == 0);
    pedidas.clear();
    g.acomodar("lado", 5);
    g.revisar();
    pedidas.clear();
    e.ventanas[8] = {.id = 8, .escritorio = 1, .columna = 3, .fila = 1};
    g.revisar();
    CHECK(std::ranges::count(pedidas, "ConsumeOrExpelWindowLeft") == 0); // sigue la forma elegida a mano: una al lado de la otra
}

TEST_CASE("grupos: niri acomoda solo y acá se suma lo que quedó afuera") {
    const std::string forma = GENERATE("espiral", "", "grilla"); // sin elegir nada, en cuadros
    const int niri = GENERATE(0, 1, 2); // el del sistema, el de parches/ de antes, que sabe solo la espiral, y el de ahora
    const bool sabe = niri == 2 || (niri == 1 && forma == "espiral");
    Estado e;
    e.escritorios[1] = {1, 1, "", "A", true, true};
    std::vector<std::string> pedidas;
    std::string pantalla;
    Grupos g(e, [&](const json &o) -> json {
        if (o.is_string()) return {};
        pedidas.push_back(o["Action"].begin().key());
        const auto &p = o["Action"].begin().value();
        if (pedidas.back() == "SetDefaultColumnDisplay" && (!niri || (niri == 1 && p["display"] == "Grid"))) return {{"Err", "error parsing request"}};
        if (p.contains("display")) pantalla = p["display"];
        return {{"Ok", "Handled"}};
    });
    g.verFormas();
    if (!forma.empty()) g.acomodar(forma);
    const auto abrir = [&](Id id, int columna, int fila) { pedidas.clear(); e.ventanas[id] = {.id = id, .escritorio = 1, .columna = columna, .fila = fila}; e.escritorios[1].ventana = id; g.revisar(); };
    const auto cuantas = [&](const char *q) { return std::ranges::count(pedidas, q); };
    abrir(5, 1, 1);
    CHECK(cuantas("SetColumnDisplay") == 0);
    CHECK((cuantas("FocusWindow") == 0 || !sabe)); // si en ese instante se abre otra, le sacaría el foco
    abrir(6, 1, 2);
    CHECK(pedidas.empty() == sabe); // ya entró sola
    if (!sabe) { CHECK(cuantas("ConsumeOrExpelWindowRight") == 1); return; } // en cuadros, como siempre
    abrir(7, 2, 1);
    CHECK(cuantas("ConsumeOrExpelWindowLeft") == 1);
    CHECK(cuantas("ConsumeOrExpelWindowRight") == 0);
    CHECK(pantalla == (forma == "espiral" ? "Dwindle" : "Grid"));
    g.acomodar("lado", 5);
    CHECK(pantalla == "Normal");
    CHECK(pedidas.back() == "FocusWindow");
    CHECK(cuantas("SetDefaultColumnDisplay") == 1); // lo próximo ya se abre en su columna
    abrir(8, 4, 1);
    CHECK(cuantas("SetDefaultColumnDisplay") == 0);
    CHECK(cuantas("ConsumeOrExpelWindowLeft") == 0); // la forma elegida a mano se respeta
    CHECK(cuantas("SetWindowWidth") == 4);
    g.verFormas(false);
    CHECK(pantalla == "Normal"); // sin acomodar solas, cada una se abre en su columna
}

TEST_CASE("grupos: la que se abre mientras se juntan se queda con el foco") {
    const int cuando = GENERATE(1, 2, 3, 4, 5, 6, 7, 8, 9, 10), cuantas = GENERATE(1, 2, 3);
    Estado e;
    e.escritorios[1] = {1, 1, "", "A", true, true};
    auto &foco = e.escritorios[1].ventana;
    int van = -100;
    Grupos g(e, [&](const json &o) -> json {
        if (o.is_object() && o["Action"].begin().key() == "FocusWindow") foco = o["Action"].begin().value()["id"].get<Id>();
        if (o.is_object() && ++van == cuando) { e.ventanas[9] = {.id = 9, .escritorio = 1, .columna = 1, .fila = 2}; foco = 9; }
        return {{"Ok", "Handled"}};
    });
    g.verFormas();
    g.acomodar(GENERATE("espiral", "grilla"));
    for (int i = 1; i <= cuantas; ++i) e.ventanas[Id(i)] = {.id = Id(i), .escritorio = 1, .columna = i, .fila = 1};
    foco = Id(cuantas); van = 0;
    g.revisar();
    CHECK(foco == (e.ventanas.contains(9) ? Id{9} : Id(cuantas)));
}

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
