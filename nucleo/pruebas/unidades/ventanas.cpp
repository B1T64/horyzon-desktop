// SPDX-License-Identifier: GPL-3.0-only
#include "comun.hpp"
#include "ventanas/acompanar.hpp"
#include "ventanas/cajon.hpp"
#include "ventanas/compositor.hpp"
#include "ventanas/estado.hpp"
#include <thread>
using namespace horyzon;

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
    CHECK_FALSE(e.tapaDock(*e.enfocado()));
    CHECK(e.resumen()["escritorios"].size() == 2); // el cajón no se ve
    CHECK(e.escondida(e.ventanas[11]));
    e.leer({{"WindowOpenedOrChanged", {{"window", ventana(10, "a", 2, true, true, 800, 900, 300, 300)}}}});
    CHECK(e.tapaDock(*e.enfocado()));
    e.leer({{"WindowOpenedOrChanged", {{"window", ventana(12, "c", 2, true, false, 0, 0, 1920, 1080)}}}});
    CHECK(e.pantallaCompleta()); CHECK_FALSE(e.ventanas[10].foco);
    e.leer({{"WorkspaceActivated", {{"id", 3}, {"focused", true}}}});
    CHECK(e.enfocado()->id == 3); CHECK_FALSE(e.tapaDock(*e.enfocado()));
    // Dos monitores: el dock de cada uno depende de lo que tiene a la vista ese, no del que tiene el foco.
    auto otro = escritorio(4, 1, nullptr, true); otro["output"] = "Y"; otro["is_focused"] = false;
    auto este = escritorio(3, 3, nullptr, true);
    Estado dos;
    dos.leer({{"WorkspacesChanged", {{"workspaces", {este, otro}}}}});
    dos.leer({{"WindowsChanged", {{"windows", {ventana(20, "d", 4, false, false, 0, 0, 900, 900)}}}}});
    const json es = dos.resumen()["escritorios"];
    CHECK(es[0]["salida"] == "X"); CHECK_FALSE(es[0]["tapaDock"]);
    CHECK(es[1]["salida"] == "Y"); CHECK(es[1]["tapaDock"]);
    e.leer({{"WindowClosed", {{"id", 12}}}});
    CHECK_FALSE(e.pantallaCompleta()); CHECK_FALSE(e.leer({{"AlgoNuevo", {{"x", 1}}}}));
}

TEST_CASE("estado: cada aviso de niri cambia lo suyo") {
    Estado e;
    preparar(e, {ventana(10, "a", 2, true), ventana(11, "b", 3)});
    const auto llega = [&](const char *que, json d) { return e.leer({{que, std::move(d)}}); };
    CHECK(llega("WindowFocusChanged", {{"id", 11}})); CHECK(e.ventanaEnfocada()->id == 11);
    CHECK(llega("WindowFocusChanged", {{"id", nullptr}})); CHECK(e.ventanaEnfocada() == nullptr);
    CHECK(llega("WindowUrgencyChanged", {{"id", 11}, {"urgent", true}})); CHECK(e.ventanas[11].urgente);
    CHECK(llega("WindowLayoutsChanged", {{"changes", {{11, ventana(11, "b", 3, false, true, 5, 6, 70, 80)["layout"]}, {99, json::object()}}}})); // la 99 ya no está
    CHECK(e.ventanas[11].ancho == 70); CHECK_FALSE(e.ventanas.contains(99));
    CHECK_FALSE(llega("WorkspaceActiveWindowChanged", {{"workspace_id", 3}, {"active_window_id", 11}})); CHECK(e.escritorios[3].ventana == Id{11}); // no se ve
    CHECK(llega("WorkspaceUrgencyChanged", {{"id", 3}, {"urgent", true}})); CHECK(e.escritorios[3].urgente);
    CHECK(llega("WorkspaceActivated", {{"id", 3}, {"focused", false}})); CHECK(e.escritorios[3].activo); CHECK(e.enfocado()->id == 2); // a la vista, sin el foco
    CHECK_FALSE(llega("WorkspaceActivated", {{"id", 99}, {"focused", true}})); CHECK(e.enfocado()->id == 2);
    CHECK(llega("OverviewOpenedOrClosed", {{"is_open", true}})); CHECK(e.vista);
    CHECK(llega("CastsChanged", {{"casts", {{{"stream_id", 1}, {"is_active", false}}}}})); CHECK_FALSE(e.resumen()["miran"]);
    CHECK(llega("CastStartedOrChanged", {{"cast", {{"stream_id", 2}, {"is_active", true}}}})); CHECK(e.resumen()["miran"]);
    CHECK(llega("CastStopped", {{"stream_id", 2}})); CHECK_FALSE(e.resumen()["miran"]);
    CHECK_FALSE(e.leer(7)); CHECK_FALSE(e.leer(json::object()));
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
    // El resto de la tabla, una por una.
    const json esa{{"id", 0x5a}};
    const std::pair<const char *, V> todas[] = {{"CloseWindow", {"dispatch closewindow address:0x5a"}}, {"MoveWindowToFloating", {"dispatch setfloating address:0x5a"}}, {"ToggleWindowFloating", {"dispatch togglefloating address:0x5a"}},
        {"MaximizeWindowToEdges", {"dispatch focuswindow address:0x5a", "dispatch fullscreen 1"}}, {"ToggleWindowZoom", {"dispatch focuswindow address:0x5a", "dispatch fullscreen 1"}}, {"FullscreenWindow", {"dispatch focuswindow address:0x5a", "dispatch fullscreen 0"}},
        {"FocusColumnLeft", {"dispatch movefocus l"}}, {"FocusColumnRight", {"dispatch movefocus r"}}, {"PowerOffMonitors", {"dispatch dpms off"}}, {"Quit", {"dispatch exit"}}, {"NoExiste", {}}};
    for (const auto &[que, da] : todas) { INFO(que); CHECK(t.ordenes(ordenes::accion(que, esa)) == da); }
    CHECK(t.ordenes(ordenes::accion("ToggleWindowZoom", {{"id", nullptr}})) == V{"dispatch fullscreen 1"}); // la que tiene el foco
    CHECK(t.ordenes(ordenes::accion("FocusWorkspace", {{"reference", {{"Id", 3}}}})) == V{"dispatch workspace 3"});
    CHECK(t.ordenes("Windows").empty());
}
TEST_CASE("Hyprland: columna, fila y espacio de cada ventana, con dos monitores") {
    const json monitores = json::parse(R"([{"id":0,"name":"A","x":0,"y":0,"focused":false,"reserved":[0,46,0,0],"activeWorkspace":{"id":1}},{"id":1,"name":"B","x":1920,"y":0,"focused":true,"reserved":[0,0,0,0],"activeWorkspace":{"id":3}}])");
    const json escritorios = json::parse(R"([{"id":3,"name":"Juegos","monitor":"B"},{"id":1,"name":"1","monitor":"A"},{"id":-98,"name":"special:cajon","monitor":"A"}])");
    const auto v = [](const char *d, int x, int y, int e, bool visible = true) { return json{{"address", d}, {"mapped", visible}, {"at", {x, y}}, {"size", {9, 9}}, {"workspace", {{"id", e}, {"name", std::to_string(e)}}}, {"monitor", e == 3 ? 1 : 0}}; };
    const auto es = hyprland::eventos({v("0x1", 1930, 10, 3), v("0x2", 2500, 500, 3), v("0x3", 2500, 10, 3), v("0x4", 0, 56, 1), v("0x5", 0, 900, 1, false)}, escritorios, monitores, json::array());
    const json ws = es[0]["WorkspacesChanged"]["workspaces"], vs = es[1]["WindowsChanged"]["windows"];
    REQUIRE(ws.size() == 3); // el cajón va una sola vez, adelante y en la pantalla que se usa
    CHECK(ws[0]["name"] == "cajon"); CHECK(ws[0]["output"] == "B");
    CHECK(ws[1]["name"].is_null()); CHECK(ws[1]["is_active"] == true); CHECK(ws[1]["is_focused"] == false);
    CHECK(ws[2]["name"] == "Juegos"); CHECK(ws[2]["is_focused"] == true);
    REQUIRE(vs.size() == 4); // la que todavía no se ve no cuenta
    const auto lugar = [&](int i) { return vs[size_t(i)]["layout"]["pos_in_scrolling_layout"]; };
    CHECK(lugar(0) == json{1, 1}); CHECK(lugar(1) == json{2, 2}); CHECK(lugar(2) == json{2, 1}); CHECK(lugar(3) == json{1, 1});
    CHECK(vs[0]["layout"]["tile_pos_in_workspace_view"] == json{10., 10.}); CHECK(vs[3]["layout"]["tile_pos_in_workspace_view"] == json{0., 10.});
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
    CHECK(r.alAbrir("otro").is_null());
    CHECK(r.alAbrir("brave") == json{{"Index", 3}});
    CHECK(r.alAbrir("brave").is_null()); // la segunda ventana queda donde se abrió
    // Los de un grupo van por id: el número cambia si se vacía otro. Un segundo clic no los abre de nuevo.
    CHECK(r.pedir("code", 7, t)); CHECK_FALSE(r.pedir("code", 7, t)); CHECK(r.pedir("code", 8, t));
    CHECK(r.alAbrir("code") == json{{"Id", 7}}); CHECK(r.alAbrir("code") == json{{"Id", 8}});
    CHECK(r.alAbrir("code") == json{{"Index", 2}}); // y el de la sesión sigue esperando el suyo
    CHECK(r.pedir("lento", 7, t)); CHECK(r.pedir("lento", 7, t + std::chrono::seconds(61))); // si no abrió en un minuto, se puede pedir otra vez
    { std::ofstream(dir / "roto.json") << "[[1,2],\"x\",[\"a\"]"; }
    CHECK(Reabrir(dir / "roto.json").empezar(t).empty());
    std::filesystem::remove_all(dir);
}

namespace {
struct NiriDeMentira { // solo el enchufe: lo que contesta lo pone cada prueba
    Carpeta c;
    int s = socket(AF_UNIX, SOCK_STREAM | SOCK_CLOEXEC, 0);
    std::unique_ptr<Compositor> niri;
    explicit NiriDeMentira(int espera) {
        const std::string ruta = c.r / "niri.sock";
        sockaddr_un d{};
        d.sun_family = AF_UNIX;
        ruta.copy(d.sun_path, sizeof d.sun_path - 1);
        REQUIRE(bind(s, reinterpret_cast<sockaddr *>(&d), sizeof d) == 0);
        REQUIRE(listen(s, 8) == 0);
        setenv("NIRI_SOCKET", ruta.c_str(), 1);
        niri = Compositor::elegir(espera);
        unsetenv("NIRI_SOCKET");
        REQUIRE(niri);
    }
    ~NiriDeMentira() { close(s); }
};
}

TEST_CASE("niri: un pedido que no contesta no traba al motor") {
    NiriDeMentira m(50);
    const auto &[c, s, niri] = m;
    const int ordenes = accept(s, nullptr, nullptr), eventos = accept(s, nullptr, nullptr); // en la primera charla no contesta nunca
    std::string llego;
    std::thread otra([&] {
        const int n = accept(s, nullptr, nullptr);
        Lineas l;
        while (l.leer(n, [&](std::string_view x) { llego += x; if (x.contains("Windows")) escribir(n, "{\"Ok\":{\"Windows\":[]}}\n"); })) {}
        close(n);
    });
    CHECK(niri->ordenar("Windows").contains("Ok")); // la pregunta se hace de nuevo
    CHECK(niri->ordenar({{"Action", "x"}}).is_null()); // la orden no: quizás la hizo
    otra.join();
    CHECK(llego == "\"Windows\"{\"Action\":\"x\"}");
    for (const int f : {ordenes, eventos}) close(f);
}

TEST_CASE("niri: varias órdenes viajan en un solo pedido, y uno que no sabe no las hace dos veces") {
    const bool sabe = GENERATE(true, false);
    NiriDeMentira m(5000);
    const int ordenes = accept(m.s, nullptr, nullptr), eventos = accept(m.s, nullptr, nullptr);
    std::string llego;
    std::thread otra([&] { Lineas l; while (l.leer(ordenes, [&](std::string_view x) { llego += x; escribir(ordenes, sabe ? "{\"Ok\":\"Handled\"}\n" : "{\"Err\":\"error parsing request\"}\n"); })) {} });
    const json dos = json::array({{{"Action", "a"}}, {{"Action", "b"}}});
    CHECK(m.niri->juntas(dos) == sabe);
    CHECK(m.niri->juntas(dos) == sabe);
    m.niri.reset(); // cierra, y el otro hilo termina
    otra.join();
    const std::string una = "{\"Actions\":[\"a\",\"b\"]}";
    CHECK(llego == (sabe ? una + una : una)); // al que no sabe se le pregunta una sola vez
    for (const int f : {ordenes, eventos}) close(f);
}
