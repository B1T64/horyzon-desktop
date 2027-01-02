// SPDX-License-Identifier: GPL-3.0-only
// Cada cosa que se le puede pedir al motor: qué le ordena al motor de ventanas y qué le contesta a la interfaz.
#include "comun.hpp"
#include "motor.hpp"
#include <fcntl.h>
#include <poll.h>
#include <csignal>
#include <sys/prctl.h>
#include <sys/wait.h>
#include <thread>
using namespace horyzon;

namespace {
using Lineas_ = std::vector<std::string>;
struct Falso final : Compositor { // hace de niri: anota las órdenes junto con lo que dice el motor, en el mismo lugar
    const char *nombre() const override { return "niri"; }
    int fd() const override { return -1; }
    bool atender(const AlLlegar &) override { return true; }
    json ordenar(const json &o) override {
        if (o == "Outputs") return json::parse(R"({"Ok":{"Outputs":{"X":{"modes":[{"width":1920,"height":1080,"refresh_rate":60000},{"width":1280,"height":720,"refresh_rate":60000}],"current_mode":0,"logical":{"x":0,"y":0,"width":1920,"height":1080,"scale":1.0}}}}})");
        if (o.contains("Output")) { escribir(STDOUT_FILENO, o["Output"]["action"].dump() + "\n"); return {{"Ok", {{"OutputConfigChanged", "Applied"}}}}; }
        if (o.contains("Action")) { const auto i = o["Action"].begin(); escribir(STDOUT_FILENO, i.key() + " " + i.value().dump() + "\n"); }
        return {{"Ok", "Handled"}};
    }
};
struct Entorno { // cambia una variable mientras dura la prueba
    std::string n, antes; bool habia;
    Entorno(const char *v, const std::string &x) : n(v), antes(entorno(v)), habia(std::getenv(v)) { setenv(v, x.c_str(), 1); }
    Entorno(const Entorno &) = delete;
    ~Entorno() { habia ? setenv(n.c_str(), antes.c_str(), 1) : unsetenv(n.c_str()); }
};
struct Salida { // mientras existe, lo que se escribe en la salida va a un archivo
    fs::path f; int antes;
    explicit Salida(fs::path r) : f(std::move(r)), antes(dup(STDOUT_FILENO)) { const int a = open(f.c_str(), O_CREAT | O_TRUNC | O_WRONLY | O_CLOEXEC, 0600); dup2(a, STDOUT_FILENO); close(a); }
    Salida(const Salida &) = delete;
    ~Salida() { dup2(antes, STDOUT_FILENO); close(antes); }
};
struct Escena { // una casa vacía con dos programas, dos ventanas acomodadas (2 y 3) y una flotante (4)
    Carpeta c;
    Entorno casa{"HOME", c.r}, sesion{"XDG_RUNTIME_DIR", c.r}, config{"XDG_CONFIG_HOME", c.r / "config"}, estado{"XDG_STATE_HOME", c.r / "estado"}, datos{"XDG_DATA_HOME", c.r / "datos"}, mas{"XDG_DATA_DIRS", "/nada"}, pantalla{"WAYLAND_DISPLAY", "prueba"}, idioma{"LANG", "es_AR.UTF-8"};
    std::unique_ptr<Motor> m;
    Escena() {
        c.escribir("datos/applications/uno.desktop", "[Desktop Entry]\nType=Application\nName=Uno\nComment=El primero\nKeywords=zqxunico;\nExec=uno %U\nIcon=i1\n");
        c.escribir("datos/applications/dos.desktop", "[Desktop Entry]\nType=Application\nName=Dos\nExec=dos\nIcon=i2\nTerminal=true\nCategories=Game;\n");
        en([&] { m = std::make_unique<Motor>(json{{"buscarArchivos", false}, {"achicar", false}}, std::make_unique<Falso>()); });
        cuenta(R"({"WorkspacesChanged":{"workspaces":[{"id":1,"idx":1,"name":null,"output":"X","is_active":true,"is_focused":true},{"id":5,"idx":2,"name":null,"output":"X","is_active":false,"is_focused":false}]}})");
        cuenta(R"({"WindowsChanged":{"windows":[]}})");
        for (const char *v : {R"("id":2,"app_id":"uno","title":"A","pid":0,"is_focused":false)", R"("id":3,"app_id":"dos","title":"B","pid":0,"is_focused":true)", R"("id":4,"app_id":"x","title":"C","pid":0,"is_focused":false,"is_floating":true)"})
            cuenta("{\"WindowOpenedOrChanged\":{\"window\":{" + std::string(v) + R"(,"workspace_id":1,"layout":{"pos_in_scrolling_layout":[1,1],"window_size":[900,900],"tile_pos_in_workspace_view":[12,58]}}}})");
        en([&] { m->avisar(); }); // lo del principio ya está contado
    }
    template <class F> Lineas_ en(F &&f) {
        { const Salida s(c.r / "dicho"); f(); }
        Lineas_ r; std::ifstream a(c.r / "dicho");
        for (std::string l; std::getline(a, l);) r.push_back(l);
        return r;
    }
    Lineas_ cuenta(const std::string &e) { return en([&] { m->evento(json::parse(e)); }); }
    Lineas_ pedir(const std::string &p) { return en([&] { m->pedido(p); }); }
    json dice(const std::string &p) { const auto r = pedir(p); return r.empty() ? json() : json::parse(r.back()); }
    json estadoDespuesDe(const std::string &p) { const auto r = en([&] { m->pedido(p); m->avisar(); }); return r.empty() ? json() : json::parse(r.back()); }
};
}

TEST_CASE("pedidos: las órdenes que van derecho al motor de ventanas") {
    Escena e;
    for (const auto &[pedido, ordenes] : std::vector<std::pair<const char *, Lineas_>>{
        {R"({"hace":"cerrar","id":2})", {R"(CloseWindow {"id":2})"}},
        {R"({"hace":"escritorio","id":5})", {R"(FocusWorkspace {"reference":{"Id":5}})"}},
        {R"({"hace":"vista"})", {"ToggleOverview {}"}},
        {R"({"hace":"acercar","id":2})", {R"(ToggleWindowZoom {"id":2})"}},
        {R"({"hace":"acercar"})", {R"(ToggleWindowZoom {"id":null})"}},
        {R"({"hace":"agrandar","id":2})", {R"(MaximizeWindowToEdges {"id":2})"}},
        {R"({"hace":"flotar","id":2})", {R"(ToggleWindowFloating {"id":2})"}},
        {R"({"hace":"completa","id":2})", {R"(FullscreenWindow {"id":2})"}},
        {R"({"hace":"ancho","id":2,"dato":40.5})", {R"(UnsetWindowMaximizedToEdges {"id":2})", R"(SetWindowWidth {"change":{"SetProportion":40.5},"id":2})"}},
        {R"({"hace":"ancho","id":2,"dato":100})", {R"(UnsetWindowMaximizedToEdges {"id":2})", R"(MaximizeWindowToEdges {"id":2})"}},
        {R"({"hace":"andar","dato":"izquierda"})", {"FocusColumnLeft {}"}}, {R"({"hace":"andar","dato":"derecha"})", {"FocusColumnRight {}"}},
        {R"({"hace":"andar","dato":"arriba"})", {"FocusWindowOrWorkspaceUp {}"}}, {R"({"hace":"andar","dato":"abajo"})", {"FocusWindowOrWorkspaceDown {}"}},
        {R"({"hace":"andar","dato":"grupoAnterior"})", {"FocusWorkspaceUp {}"}}, {R"({"hace":"andar","dato":"grupoSiguiente"})", {"FocusWorkspaceDown {}"}},
        {R"({"hace":"andar","dato":"otro lado"})", {}},
        {R"({"hace":"lanzar","comando":["a","b"]})", {R"(Spawn {"command":["a","b"]})"}},
        {R"({"hace":"apagarPantallas"})", {"PowerOffMonitors {}"}},
        {R"({"hace":"salir"})", {R"(Quit {"skip_confirmation":true})"}},
        {R"({"hace":"captura","id":2,"ruta":"/x.png"})", {R"(ScreenshotWindow {"id":2,"path":"/x.png","send_notification":false,"show_pointer":false,"write_to_disk":true})"}},
        {R"({"hace":"enfocar","id":2})", {R"(FocusWindow {"id":2})"}}, {R"({"hace":"enfocar","id":77})", {}},
        {R"({"hace":"abrir","id":"uno"})", {R"(Spawn {"command":["uno"]})"}}, {R"({"hace":"abrir","id":"dos"})", {R"(Spawn {"command":["ptyxis","--","dos"]})"}}, {R"({"hace":"abrir","id":"no está"})", {}},
    }) { CAPTURE(pedido); CHECK(e.pedir(pedido) == ordenes); }
}

TEST_CASE("pedidos: lo que no se entiende se ignora y no rompe nada") {
    Escena e;
    for (const char *p : {"", "{", "[]", "7", "null", "{}", R"({"hace":7})", R"({"hace":null})", R"({"hace":""})", R"({"hace":"inventado"})", R"({"hace":"cerrar"})", R"({"hace":"escritorio"})", R"({"hace":"enfocar","id":"a"})", R"({"hace":"ancho","id":2,"dato":"x"})",
        R"({"hace":"buscar"})", R"({"hace":"calcular"})", R"({"hace":"calcular","texto":7})", R"({"hace":"fichas","ids":7})", R"({"hace":"captura","id":2})", R"({"hace":"mostrar"})", R"({"hace":"terminar","nombre":"x"})", R"({"hace":"dock","ancho":"x"})", R"({"hace":"fijar","id":99})", R"({"hace":"seguir","id":99})", R"({"hace":"forzar","id":99})", R"({"hace":"copiarImagen","ruta":"/dev/zero"})"}) { CAPTURE(p); CHECK(e.pedir(p).empty()); }
    CHECK(e.pedir(R"({"hace":"vista"})").size() == 1);
}

TEST_CASE("pedidos: la pantalla se prueba, se deja o se vuelve") {
    Escena e;
    const std::string chica = R"({"Mode":{"mode":{"Specific":{"height":720,"refresh":60.0,"width":1280}}}})", grande = R"({"Mode":{"mode":{"Specific":{"height":1080,"refresh":60.0,"width":1920}}}})", probar = R"({"hace":"probarPantalla","id":"X","ancho":1280,"alto":720,"mhz":60000,"escala":1})";
    CHECK(e.dice(R"({"hace":"pantallas"})")["lista"][0]["ancho"] == 1920); CHECK_FALSE(e.dice(R"({"hace":"pantallas"})").contains("quedan"));
    auto r = e.pedir(probar);
    REQUIRE(r.size() == 3); CHECK(r[0] == chica); CHECK(json::parse(r[2])["quedan"] > 14);
    CHECK(e.pedir(R"({"hace":"volverPantalla"})")[0] == grande); CHECK(e.pedir(R"({"hace":"volverPantalla"})").size() == 1);
    e.pedir(probar);
    CHECK_FALSE(e.c.leer("config/horyzon/niri.kdl").contains("output")); // probando no se escribe
    e.pedir(R"({"hace":"dejarPantalla"})");
    CHECK(e.c.leer("config/horyzon/niri.kdl").contains("output \"X\" { mode \"1280x720@60.000\"; scale 1.0000; }"));
    e.pedir(R"({"hace":"ajustar","parche":{"pantallas":{"X":null}}})"); CHECK_FALSE(e.c.leer("config/horyzon/niri.kdl").contains("output")); // vuelve a mandar pc.kdl
    CHECK(json::parse(e.pedir(R"({"hace":"probarPantalla","id":"X","ancho":1,"alto":1,"mhz":1,"escala":1})")[0])["titulo"] == "No pude cambiar la pantalla");
    CHECK(e.pedir(R"({"hace":"probarPantalla"})").empty());
}

TEST_CASE("pedidos: buscar, fichas y avisos para la interfaz") {
    Escena e;
    const json uno{{"id", "uno"}, {"nombre", "Uno"}, {"detalle", "El primero"}, {"icono", "i1"}};
    // Una palabra que no tenga ningún programa de la PC: los de snap y flatpak se suman siempre.
    auto r = e.dice(R"({"hace":"buscar","texto":"zqxunico"})");
    CHECK(r["tipo"] == "resultados"); CHECK(r["texto"] == "zqxunico"); REQUIRE(r["lista"].size() == 2);
    CHECK(r["lista"][0] == uno); CHECK(r["lista"][1]["comando"] == json{"xdg-open", "https://duckduckgo.com/?q=zqxunico"});
    CHECK(e.dice(R"({"hace":"buscar","texto":"2+2"})")["lista"][0]["cuenta"] == "4");
    CHECK(e.dice(R"({"hace":"calcular","texto":"2+3*4"})") == json{{"tipo", "calculo"}, {"texto", "2+3*4"}, {"cuenta", "14"}});
    CHECK(e.dice(R"({"hace":"calcular","texto":"1 km a m"})")["cuenta"] == "1000 m"); CHECK(e.dice(R"({"hace":"calcular","texto":"2+"})")["cuenta"] == "");
    CHECK(e.dice(R"({"hace":"buscar","texto":"ñ o"})")["lista"].back()["comando"][1] == "https://duckduckgo.com/?q=%C3%B1%20o");
    CHECK(e.dice(R"({"hace":"buscar","texto":"","maximo":1})")["lista"].size() == 1);
    CHECK(e.dice(R"({"hace":"buscar","texto":"","maximo":1,"todos":true})")["lista"].size() >= 2); // los dos de acá, y los de snap y flatpak que tenga la PC
    CHECK(e.dice(R"({"hace":"buscar","texto":"zqxunico","todos":true})") == e.dice(R"({"hace":"buscar","texto":"zqxunico"})")); // escribiendo, busca como siempre
    CHECK(e.dice(R"({"hace":"fichas","ids":["no/está","uno"]})") == json{{"tipo", "fichas"}, {"lista", {uno}}});
    CHECK(e.dice(R"({"hace":"mostrar","dato":"control"})") == json{{"tipo", "mostrar"}, {"que", "control"}});
    CHECK(e.dice(R"({"hace":"captura","dato":"video"})") == json{{"tipo", "mostrar"}, {"que", "captura video"}});
    CHECK(e.dice(R"({"hace":"nota","titulo":"a","texto":"b","icono":"c"})") == json{{"tipo", "nota"}, {"titulo", "a"}, {"texto", "b"}, {"icono", "c"}});
    CHECK(e.dice(R"({"hace":"vivo"})") == json{{"tipo", "vivo"}});
    CHECK(e.dice(R"({"hace":"terminar","nombre":"x","procesos":[]})") == json{{"tipo", "terminado"}, {"nombre", "x"}, {"cuantos", 0}});
    CHECK(e.dice(R"({"hace":"ordenar"})")["tipo"] == "ordenado");
    r = e.dice(R"({"hace":"medir"})");
    CHECK(r["tipo"] == "sistema"); CHECK_FALSE(r.contains("programas"));
    CHECK(e.dice(R"({"hace":"medir","detalle":true})").contains("programas"));
    const auto a = e.pedir(R"({"hace":"ajustar","parche":{"achicar":false,"mio":1}})");
    CHECK(json::parse(a.back())["ajustes"]["mio"] == 1); CHECK(json::parse(a.back())["tipo"] == "inicio");
    CHECK(json::parse(e.c.leer("config/horyzon/ajustes.json"))["mio"] == 1);
}

TEST_CASE("pedidos: los que cambian lo que se ve de las ventanas") {
    Escena e;
    const auto pegada = [](const json &r, int id) { for (const auto &v : r["ventanas"]) if (v["id"] == id) return v["pegada"].get<bool>(); return false; };
    CHECK(e.dice(R"({"hace":"seguir"})")["titulo"] == "Te va a seguir"); // sin decir cuál, la que se está usando
    CHECK(pegada(e.estadoDespuesDe(R"({"hace":"seguir","id":2})"), 3));
    CHECK(e.dice(R"({"hace":"seguir","id":3})")["titulo"] == "Ya no te sigue");
    CHECK(e.pedir(R"({"hace":"minimizar","id":2})").front().starts_with("SetWorkspaceName"));
    CHECK(e.pedir(R"({"hace":"guardar"})").front().starts_with("SetWorkspaceName"));
    e.cuenta(R"({"WindowClosed":{"id":2}})");
    const auto r = e.en([&] { e.m->avisar(); });
    CHECK(json::parse(r.back())["cerrada"] == "Uno");
    CHECK(e.pedir(R"({"hace":"reabrir"})") == Lineas_{R"(Spawn {"command":["uno"]})"});
    CHECK(e.pedir(R"({"hace":"reabrir"})").empty());
    CHECK(e.estadoDespuesDe(R"({"hace":"dock","ancho":700,"alto":76})")["cerrada"] == "");
}

TEST_CASE("eventos: capturas, configuración releída y lo que no se entiende") {
    Escena e;
    CHECK(json::parse(e.cuenta(R"({"ScreenshotCaptured":{"path":"/home/x/a.png"}})").back()) == json{{"tipo", "captura"}, {"ruta", "/home/x/a.png"}});
    CHECK(json::parse(e.cuenta(R"({"ScreenshotCaptured":{"path":null}})").back())["ruta"] == "");
    CHECK(e.cuenta("{\"ScreenshotCaptured\":{\"path\":\"" + (e.c.r / "propia.png").string() + "\"}}").empty());
    CHECK(e.cuenta(R"({"ConfigLoaded":{"failed":false}})").back() == R"(SetDefaultColumnDisplay {"display":"Normal"})");
    for (const char *x : {R"({"Inventado":{}})", R"({"WindowClosed":{}})", R"({"WindowClosed":{"id":"a"}})", R"({"WindowsChanged":7})"}) { CAPTURE(x); CHECK(e.cuenta(x).empty()); }
}

TEST_CASE("nombrar: los grupos llevan nombre, sin repetir ni pisar el del cajón") {
    Escena e;
    const auto nombra = [&](const json &n, int id = 1) { return e.pedir(json{{"hace", "nombrar"}, {"id", id}, {"nombre", n}}.dump()); };
    const auto orden = [](const std::string &n) { return Lineas_{"SetWorkspaceName " + json{{"name", n}, {"workspace", {{"Id", 1}}}}.dump()}; };
    CHECK(nombra("Juegos") == orden("Juegos"));
    CHECK(nombra("  De\n  todo\tun\rpoco \x7f ") == orden("De todo un poco"));
    std::string largo, justo;
    for (int i = 0; i < 40; ++i) { largo += "ñ"; if (i < 24) justo += "ñ"; }
    CHECK(nombra(largo) == orden(justo)); // cuenta letras, no bytes, y no parte ninguna
    CHECK(nombra(std::string(24, 'a') + " b") == orden(std::string(24, 'a')));
    for (const char *vacio : {"", " ", "\n"}) CHECK(nombra(vacio) == Lineas_{R"(UnsetWorkspaceName {"reference":{"Id":1}})"});
    CHECK(nombra("Juegos", 99).empty()); CHECK(nombra(7).empty());
    for (const char *malo : {"cajon", "CAJON", " Cajón\n"}) CHECK(json::parse(nombra(malo).back())["tipo"] == "nota");
    e.cuenta(R"({"WorkspacesChanged":{"workspaces":[{"id":1,"idx":1,"name":"Juegos","output":"X","is_active":true,"is_focused":true},{"id":5,"idx":2,"name":"cajon","output":"X","is_active":false,"is_focused":false},{"id":6,"idx":3,"name":null,"output":"X","is_active":false,"is_focused":false}]}})");
    CHECK(json::parse(nombra("juegos", 6).back())["tipo"] == "nota"); // ya lo tiene otro
    CHECK(nombra("JUEGOS") == orden("JUEGOS"));                       // el mismo puede cambiarle las mayúsculas
    CHECK(nombra("Otro", 5).empty());                                 // el cajón no se toca
}

TEST_CASE("sin bordes: con un niri que no sabe no pasa nada, y con uno que sí se prende en ese grupo") {
    Escena e;
    CHECK(e.pedir(R"({"hace":"acomodar","dato":"sinbordes"})").empty());
    const auto grupo = [&](const char *lienzo) { e.cuenta(R"({"WorkspacesChanged":{"workspaces":[{"id":1,"idx":1,"name":null,"output":"X","is_active":true,"is_focused":true,"canvas":)" + std::string(lienzo) + "}]}}"); };
    grupo("null");
    CHECK(e.pedir(R"({"hace":"acomodar","dato":"sinbordes"})") == Lineas_{R"(SetWorkspaceCanvas {"id":1,"on":true})"});
    grupo(R"({"x":-10,"y":5.5,"zoom":0.5})");
    for (const auto &[id, x] : {std::pair(2, 0), std::pair(3, 1000), std::pair(4, 9000)})
        e.cuenta(R"({"WindowLayoutsChanged":{"changes":[[)" + std::to_string(id) + R"(,{"pos_in_scrolling_layout":null,"window_size":[900,900],"tile_pos_in_workspace_view":[5,2],"pos_in_canvas":[)" + std::to_string(x) + ",0]}]]}}");
    const json g = e.estadoDespuesDe(R"({"hace":"isla","que":"nueva","id":1})")["escritorios"][0]["lienzo"];
    CHECK(g["camara"] == json{{"x", -10}, {"y", 5.5}, {"zoom", .5}}); CHECK(g["ventanas"].size() == 3); CHECK(g["islas"][0]["cuantas"] == 2);
    CHECK(e.dice(R"({"hace":"isla","que":"nueva","id":1})")["titulo"] == "No hay ventanas para juntar");
    CHECK(e.estadoDespuesDe(R"({"hace":"isla","que":"nombrar","id":1,"nombre":"  Mi   estudio "})")["escritorios"][0]["lienzo"]["islas"][0]["nombre"] == "Mi estudio");
    CHECK(e.pedir(R"({"hace":"isla","que":"mover","id":1,"x":0,"y":0})").empty());
    const auto movida = e.en([&] { e.m->avisar(); });
    CHECK(movida.front().starts_with(R"(PlaceWindowsOnCanvas {"id":1,"windows":[[)")); CHECK(movida.size() == 2); // y cómo quedó
    CHECK(e.pedir(R"({"hace":"isla","dato":"todo"})").at(0).contains("SetCanvasView")); // con la tecla no se dice de qué grupo
    CHECK(json::parse(e.cuenta(R"({"CanvasViewChanged":{"workspace_id":1,"x":1,"y":2,"zoom":1}})").at(0))["tipo"] == "camara");
    const auto r = e.pedir(R"({"hace":"acomodar","dato":"grilla"})"); // elegir otra forma es salir
    REQUIRE_FALSE(r.empty()); CHECK(r[0] == R"(SetWorkspaceCanvas {"id":1,"on":false})");
}

TEST_CASE("abrirGrupo: cada uno va a su grupo, y lo que no está instalado se saca y se avisa una vez") {
    Escena e;
    e.cuenta(R"({"WorkspacesChanged":{"workspaces":[{"id":1,"idx":1,"name":null,"output":"X","is_active":true,"is_focused":true},{"id":5,"idx":2,"name":"Taller","output":"X","is_active":false,"is_focused":false}]}})");
    e.pedir(R"({"hace":"ajustar","parche":{"programas":{"Taller":[{"id":"ido","icono":""},{"id":"uno","icono":""}]}}})");
    for (const char *p : {R"({"hace":"abrirGrupo"})", R"({"hace":"abrirGrupo","id":99,"programas":["ido"]})", R"({"hace":"abrirGrupo","id":5,"programas":7})", R"({"hace":"abrirGrupo","id":5,"programas":[null]})", R"({"hace":"abrirGrupo","id":"x","programas":["ido"]})"}) CHECK(e.pedir(p).empty());
    const auto r = e.pedir(R"({"hace":"abrirGrupo","id":5,"programas":["ido","uno"]})"); // el que falta va primero y no traba al otro
    const auto nota = json::parse(r.back());
    CHECK(nota["tipo"] == "nota"); CHECK(nota["texto"] == "ido");
    const json queda = json::parse(r.at(r.size() - 2));
    CHECK(queda.dump().find(R"("programas":{"Taller":[{"icono":"","id":"uno"}]})") != std::string::npos);
    const auto abre = e.cuenta(R"({"WindowOpenedOrChanged":{"window":{"id":9,"app_id":"uno","title":"N","pid":0,"is_focused":true,"workspace_id":1,"layout":{"pos_in_scrolling_layout":[2,1],"window_size":[900,900],"tile_pos_in_workspace_view":[12,58]}}}})");
    CHECK(std::ranges::count_if(abre, [](const std::string &l) { return l.starts_with("MoveWindowToWorkspace") && l.find(R"("Id":5)") != std::string::npos; }) == 1);
}

TEST_CASE("la primera vez: la tarjeta es solo para quien nunca usó Horyzon, y queda pendiente hasta que la cierra") {
    Escena e;
    const fs::path ajustes = e.c.r / "config/horyzon/ajustes.json", uso = e.c.r / "estado/horyzon/uso";
    const auto arranca = [&](const json &fabrica = json::object()) {
        e.en([&] { e.m.reset(); e.m = std::make_unique<Motor>(fabrica, std::make_unique<Falso>()); });
        std::ifstream f(ajustes);
        return f ? json::parse(f) : json();
    };
    const auto limpia = [&] { fs::remove(ajustes); fs::remove(uso); };
    const json pendiente{{"bienvenida", true}}, cerrada{{"bienvenida", false}}, otros{{"rayas", true}};
    e.c.escribir(".local/share/gnome-shell/application_state", R"(<application-state><context id=""><application id="uno.desktop" score="9" last-seen="1"/></context></application-state>)");
    limpia(); CHECK(arranca() == pendiente); CHECK(fs::exists(uso)); // lo de GNOME crea ese archivo: se mira antes
    CHECK(arranca() == pendiente);                                    // se cayó sin que la cierre
    e.pedir(R"({"hace":"ajustar","parche":{"bienvenida":false}})"); CHECK(arranca() == cerrada);
    fs::remove(ajustes); CHECK(arranca().is_null()); // ya abrió programas desde acá
    limpia(); e.c.escribir("config/horyzon/ajustes.json", otros.dump()); CHECK(arranca() == otros); // ya cambió algo
    limpia(); CHECK(arranca(cerrada).is_null());     // de fábrica no va: las demás pruebas
}

TEST_CASE("forzar: si no se sabe de qué programa es la ventana, lo dice y no le manda nada") {
    Escena e;
    const auto r = e.pedir(R"({"hace":"forzar","id":2})");
    REQUIRE(r.size() == 1); CHECK(json::parse(r.front())["titulo"] == "No se puede forzar");
}

TEST_CASE("forzar: mata al programa, pero nunca al traductor de X11, que es de todas las ventanas X11") {
    hacenFaltaFichas();
    Escena e;
    for (const bool x11 : {false, true}) {
        const pid_t h = fork();
        if (!h) { if (x11) prctl(PR_SET_NAME, "xwayland-satell"); pause(); _exit(0); }
        usleep(100'000);
        e.cuenta("{\"WindowOpenedOrChanged\":{\"window\":{\"id\":8,\"app_id\":\"z\",\"title\":\"Z\",\"pid\":" + std::to_string(h) + R"(,"is_focused":false,"workspace_id":1,"layout":{"pos_in_scrolling_layout":[1,1],"window_size":[900,900],"tile_pos_in_workspace_view":[12,58]}}}})");
        const auto r = e.pedir(R"({"hace":"forzar","id":8})");
        usleep(50'000);
        int s = 0;
        const bool murio = waitpid(h, &s, WNOHANG) == h;
        if (!murio) { kill(h, SIGKILL); waitpid(h, &s, 0); }
        CHECK(murio == !x11); REQUIRE(r.size() == (x11 ? 1 : 0)); // de cuál es, lo dice después el traductor: cierre.cpp
        if (x11) CHECK(r.front() == R"(CloseWindow {"id":8})");
    }
}

TEST_CASE("eventos: al pasar a otro monitor se pregunta el tamaño otra vez, y solo entonces") {
    struct Dos final : Compositor {
        int &veces;
        explicit Dos(int &v) : veces(v) {}
        const char *nombre() const override { return "niri"; }
        int fd() const override { return -1; }
        bool atender(const AlLlegar &) override { return true; }
        json ordenar(const json &o) override { if (o == "Outputs") ++veces; return json::object(); }
    };
    Escena e;
    int veces = 0;
    e.en([&] { e.m = std::make_unique<Motor>(json::object(), std::make_unique<Dos>(veces)); });
    e.cuenta(R"({"WorkspacesChanged":{"workspaces":[{"id":1,"idx":1,"name":null,"output":"X","is_active":true,"is_focused":true},{"id":2,"idx":2,"name":null,"output":"X","is_active":false,"is_focused":false},{"id":3,"idx":1,"name":null,"output":"Y","is_active":true,"is_focused":false}]}})");
    CHECK(veces == 1);
    e.cuenta(R"({"WorkspaceActivated":{"id":2,"focused":true}})"); CHECK(veces == 1);
    e.cuenta(R"({"WorkspaceActivated":{"id":3,"focused":true}})"); CHECK(veces == 2);
}

TEST_CASE("correr: atiende a la interfaz y a los de afuera, y se va cuando la interfaz se cierra") {
    Escena e;
    const struct Adentro { // la puerta no puede pasar las 107 letras: dicha desde su carpeta entra siempre, esté donde esté
        fs::path antes = fs::current_path();
        explicit Adentro(const fs::path &r) { fs::current_path(r); }
        Adentro(const Adentro &) = delete;
        ~Adentro() { fs::current_path(antes); }
    } adentroDe{e.c.r};
    const Entorno corta{"XDG_RUNTIME_DIR", "."};
    int entra[2], sale[2];
    REQUIRE(pipe2(entra, O_CLOEXEC) == 0); REQUIRE(pipe2(sale, O_CLOEXEC) == 0);
    const int antes0 = dup(STDIN_FILENO), antes1 = dup(STDOUT_FILENO);
    dup2(entra[0], STDIN_FILENO); dup2(sale[1], STDOUT_FILENO); close(entra[0]); close(sale[1]);
    int fin = -1;
    std::jthread motor([&] { fin = e.m->correr(); });
    std::string dicho;
    const auto espera = [&](const char *que) { // hasta que lo diga, o cinco segundos
        for (pollfd p{sale[0], POLLIN, 0}; !dicho.contains(que) && poll(&p, 1, 5000) > 0;) { char b[4096]; const auto n = read(sale[0], b, sizeof b); if (n <= 0) break; dicho.append(b, size_t(n)); }
        return dicho.contains(que);
    };
    const bool inicio = espera("\"inicio\"");
    escribir(entra[1], "{\"hace\":\"mostrar\",\"dato\":\"de adentro\"}\n{\"hace\":\"mostrar\",\"da"); // una entera y una cortada
    const bool adentro = espera("de adentro");
    escribir(entra[1], "to\":\"la otra mitad\"}\n");
    const bool mitad = espera("la otra mitad");
    const int s = conectar(rutaPropia()), otro = conectar(rutaPropia());
    escribir(s, "{\"hace\":\"mostrar\",\"dato\":\"de afuera\"}\n");
    const bool afuera = espera("de afuera");
    close(s);
    escribir(otro, "{\"hace\":\"mostrar\",\"dato\":\"el segundo\"}\n");
    const bool segundo = espera("el segundo");
    close(otro); close(entra[1]);
    motor.join();
    dup2(antes0, STDIN_FILENO); dup2(antes1, STDOUT_FILENO); close(antes0); close(antes1); close(sale[0]);
    CHECK(inicio); CHECK(adentro); CHECK(mitad); CHECK(afuera); CHECK(segundo); CHECK(fin == 0);
    CHECK_FALSE(fs::exists(rutaPropia()));
}
