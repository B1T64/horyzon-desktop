// SPDX-License-Identifier: GPL-3.0-only
// Lo que mutation testing mostró que se podía romper sin que fallara ninguna prueba de ventanas.
#include "comun.hpp"
#include "ventanas/acompanar.hpp"
#include "ventanas/cajon.hpp"
#include "ventanas/compositor.hpp"
#include "ventanas/grupos.hpp"
using namespace horyzon;
using Ordenes = std::vector<json>;

static Estado conCajon() {
    Estado e;
    e.escritorios[1] = {.id = 1, .indice = 3, .nombre = "cajon", .salida = "A"};
    e.escritorios[2] = {.id = 2, .indice = 1, .salida = "A", .activo = true, .foco = true};
    return e;
}

TEST_CASE("cajón: cada programa baja a su lugar, de a uno, y se va por arriba") {
    Estado e = conCajon();
    Ordenes h;
    Cajon c(e, [&](const json &o) { h.push_back(o); });
    c.gavetas = {{"chat", "Chat", "", {"discord"}, {"discord"}, .6, .7, false, {}}, {"term", "Terminal", "", {"foot"}, {"foot"}, .5, .5, false, {}}};
    e.ventanas[20] = {.id = 20, .escritorio = 1, .app = "discord"};
    e.ventanas[30] = {.id = 30, .escritorio = 2, .app = "foot", .flotante = true, .x = 480, .y = 14, .alto = 512};
    CHECK(c.deGaveta(20)); CHECK_FALSE(c.deGaveta(99));
    CHECK(c.resumen()[0]["abierta"] == true); CHECK(c.resumen()[0]["visible"] == false); CHECK(c.resumen()[1]["visible"] == true);
    c.alternar("chat"); // la otra estaba a la vista: se va
    const auto tam = ordenes::tamano(20, 1152, 717); // el .6 de 1920 y el .7 de lo que queda debajo de la barra
    CHECK(h == Ordenes{ordenes::posicion(30, 480, -512), ordenes::accion("MoveWindowToFloating", {{"id", 20}}), tam[0], tam[1],
        ordenes::posicion(20, 384, -717), ordenes::mover(20, 2, true), ordenes::posicion(20, 384, 14), ordenes::enfocar(20)});
    // Volver a pedir la que se estaba yendo la trae de nuevo, y ya no se guarda sola.
    h.clear(); c.alternar("term");
    CHECK(h.back() == ordenes::enfocar(30)); CHECK_FALSE(c.pendiente());
    // La que se esconde se guarda recién cuando terminó de salir, o si antes se esconde otra.
    e.ventanas[20].escritorio = 2; e.ventanas[20].flotante = true; e.ventanas[20].alto = 717; e.ventanas[20].x = 384;
    h.clear(); c.alternar("chat"); CHECK(h == Ordenes{ordenes::posicion(20, 384, -717)});
    h.clear(); c.alternar("term"); CHECK(h == Ordenes{ordenes::mover(20, 1, false), ordenes::posicion(30, 480, -512)});
    c.tic(*c.pendiente()); CHECK(h.back() == ordenes::mover(30, 1, false));
}

TEST_CASE("cajón: solo la ventana que se esperaba, y nada queda perdido arriba") {
    Estado e = conCajon();
    Ordenes h;
    Cajon c(e, [&](const json &o) { h.push_back(o); });
    SECTION("la segunda ventana del mismo programa se abre donde estás") {
        c.gavetas = {{"chat", "Chat", "", {"discord"}, {"discord"}, .6, .7, false, {}}};
        c.alternar("chat"); CHECK(h == Ordenes{ordenes::lanzar({"discord"})});
        e.ventanas[20] = {.id = 20, .escritorio = 2, .app = "discord"}; c.alAbrir(e.ventanas[20]); CHECK(h.back() == ordenes::enfocar(20));
        h.clear(); e.ventanas[21] = {.id = 21, .escritorio = 2, .app = "discord"}; c.alAbrir(e.ventanas[21]); CHECK(h.empty());
    }
    SECTION("si el cajón pasa a ser un escritorio más, las que estaban arriba bajan") {
        e.ventanas[10] = {.id = 10, .escritorio = 1, .flotante = true, .x = -5, .y = -300}; e.ventanas[11] = {.id = 11, .escritorio = 1, .flotante = true, .x = 40, .y = 90};
        c.ordenar(); e.escritorios[2].foco = false; e.escritorios[1].foco = true; e.vista = true; c.ordenar(); e.vista = false; h.clear(); c.ordenar();
        CHECK(h == Ordenes{ordenes::posicion(10, 0, 14), ordenes::accion("UnsetWorkspaceName", {{"reference", {{"Id", 1}}}})});
    }
    SECTION("si quedó primero, se saltea para abajo aunque vengas de ahí") {
        e.escritorios[1].indice = 1; e.escritorios[2].indice = 2; e.escritorios[4] = {.id = 4, .indice = 3, .salida = "A"}; e.ventanas[10] = {.id = 10, .escritorio = 1};
        e.escritorios[2].foco = false; e.escritorios[4].foco = true; c.ordenar(); e.escritorios[4].foco = false; e.escritorios[1].foco = true; h.clear(); c.ordenar();
        CHECK(h == Ordenes{ordenes::accion("FocusWorkspace", {{"reference", {{"Id", 2}}}})});
    }
    SECTION("la que llega con vos adentro sigue al de abajo") {
        e.escritorios[4] = {.id = 4, .indice = 4, .salida = "A"}; e.ventanas[10] = {.id = 10, .escritorio = 1};
        c.ordenar(); e.escritorios[2].foco = false; e.escritorios[1].foco = true; e.ventanas[11] = {.id = 11, .escritorio = 1}; h.clear(); c.ordenar();
        CHECK(h == Ordenes{ordenes::mover(11, 4, true)});
    }
}

TEST_CASE("cajón: guardar la que estás usando y traerla de vuelta") {
    Estado e = conCajon();
    Ordenes h;
    Cajon c(e, [&](const json &o) { h.push_back(o); });
    const bool flota = GENERATE(false, true);
    e.ventanas[5] = {.id = 5, .escritorio = 2, .foco = true, .flotante = flota, .x = 100, .y = 50, .alto = 300};
    c.guardarEnfocada();
    if (flota) { CHECK(h == Ordenes{ordenes::posicion(5, 100, -300)}); c.tic(*c.pendiente()); }
    CHECK(h.back() == ordenes::mover(5, 1, false));
    auto &v = e.ventanas[5]; v.escritorio = 1; v.foco = false; if (flota) v.y = -300;
    h.clear(); c.guardarEnfocada();
    CHECK(h.size() == (flota ? 7u : 2u)); CHECK(h.back() == ordenes::enfocar(5)); // la flotante vuelve a bajar; la acomodada, a su lugar
    h.clear(); c.guardarEnfocada(); CHECK(h.empty()); // ya se trajo: no queda otra para devolver
}

TEST_CASE("estado: una lista nueva reemplaza a la anterior") {
    Estado e;
    const auto escritorio = [](int id, int idx) { return json{{"id", id}, {"idx", idx}, {"name", nullptr}, {"output", "A"}, {"is_active", idx == 1}, {"is_focused", idx == 1}, {"active_window_id", nullptr}}; };
    e.escritorios[9] = {.id = 9}; e.ventanas[9] = {.id = 9}; e.capturas[9] = true;
    e.leer({{"WindowsChanged", {{"windows", json::array()}}}}); CHECK(e.ventanas.empty());
    e.leer({{"CastsChanged", {{"casts", json::array()}}}}); CHECK(e.capturas.empty());
    e.leer({{"WorkspacesChanged", {{"workspaces", {escritorio(1, 2), escritorio(2, 1)}}}}}); CHECK(e.escritorios.size() == 2);
    e.ventanas[5] = {.id = 5, .escritorio = 2, .columna = 3, .fila = 2}; e.ventanas[6] = {.id = 6, .escritorio = 2, .columna = 1, .fila = 1};
    const json r = e.resumen();
    CHECK(r["escritorios"][0]["id"] == 2); CHECK(r["escritorios"][0]["ventanas"] == 2); CHECK(r["escritorios"][1]["ventanas"] == 0); // por lugar, no por id
    CHECK(r["ventanas"][0]["orden"] == 302);
    // El dock va de 610 a 1310, abajo de todo: una flotante lo tapa si lo pisa de cualquiera de los dos lados.
    e.ventanas.clear(); auto &v = e.ventanas[7] = {.id = 7, .escritorio = 2, .flotante = true, .y = 900, .ancho = 200, .alto = 180};
    for (const auto &[x, tapa] : {std::pair{400., false}, {500., true}, {1200., true}, {1320., false}}) { CAPTURE(x); v.x = x; CHECK(e.tapaDock(*e.enfocado()) == tapa); }
}

TEST_CASE("pegadas: al pegarla, flota") {
    Estado e = conCajon(); e.ventanas[5] = {.id = 5, .escritorio = 2};
    Ordenes h; Pegadas p(e, [&](const json &o) { h.push_back(o); });
    p.alternar(5); CHECK(h == Ordenes{ordenes::accion("MoveWindowToFloating", {{"id", 5}})});
}

TEST_CASE("grupos: los pasos para juntar, para separar y para repartir") {
    Estado e;
    e.escritorios[1] = {.id = 1, .indice = 1, .salida = "A", .activo = true, .foco = true};
    std::string pasos;
    Grupos g(e, deAUna([&](const json &o) -> json {
        if (o.is_string()) return {};
        const auto a = o["Action"].begin(); const json &d = a.value();
        pasos += a.key(); for (const char *k : {"id", "window_id", "index", "display", "reference", "change"}) if (d.contains(k)) pasos += " " + d[k].dump();
        pasos += "\n"; return {{"Ok", "Handled"}};
    }));
    const auto pone = [&](Id id, int columna, int fila, Id donde = 1) { e.ventanas[id] = {.id = id, .escritorio = donde, .columna = columna, .fila = fila}; };
    SECTION("juntar: la agrandada se achica y la que está en otra pila sale primero") {
        g.verFormas(); pone(5, 1, 1); pone(6, 2, 1); pone(7, 2, 2); pasos.clear(); g.revisar();
        CHECK(pasos == "UnsetWindowMaximizedToEdges 5\nUnsetWindowMaximizedToEdges 6\nUnsetWindowMaximizedToEdges 7\nConsumeOrExpelWindowLeft 6\nConsumeOrExpelWindowLeft 7\nConsumeOrExpelWindowLeft 7\nSetColumnDisplay \"Grid\"\n");
    }
    SECTION("salir de los cuadros: primero se desarma la columna") {
        g.verFormas(); pone(5, 1, 1); pone(6, 1, 2); pasos.clear(); g.acomodar("lado", 6);
        CHECK(pasos.contains("SetDefaultColumnDisplay \"Normal\"\n")); // lo próximo se abre en su columna
        CHECK(pasos.contains("FocusWindow 5\nSetColumnDisplay \"Normal\"\nFocusWindow 6\nConsumeOrExpelWindowRight 6\n"));
    }
    SECTION("con el foco en una flotante, el lugar principal es de la primera") {
        pone(5, 1, 1); pone(6, 2, 1); pone(9, 0, 0); e.ventanas[9].flotante = true; g.acomodar("lado", 9);
        CHECK(pasos.ends_with("FocusWindow 5\nFocusWindow 5\n"));
    }
    SECTION("una sola ocupa todo el ancho, también en la forma principal") {
        pone(5, 1, 1); g.acomodar("principal", 5); CHECK(pasos.contains("SetWindowWidth 5 {\"SetProportion\":100.0}\n"));
    }
    SECTION("al sumarse una, la vista vuelve al principio solo si no está ahí") {
        const double x = GENERATE(12., 0., 100., 150.); const bool vuelve = x != 12; CAPTURE(x); // en 0, quedó afuera de la vista
        pone(5, 1, 1); pone(6, 2, 1); e.ventanas[5].x = x; e.escritorios[1].ventana = 6; g.revisar();
        CHECK(pasos.ends_with("FocusWindow 5\nFocusWindow 6\n") == vuelve);
    }
    SECTION("cada escritorio abre en su forma, y al vaciarse la olvida") {
        const auto abre = [&](const char *como) { const bool si = pasos == std::string("SetDefaultColumnDisplay \"") + como + "\"\n"; pasos.clear(); return si; };
        const auto voy = [&](Id a) { for (auto &[k, x] : e.escritorios) x.foco = k == a; g.revisar(); };
        e.escritorios[2] = {.id = 2, .indice = 2, .salida = "A"};
        g.verFormas(); pone(5, 1, 1); g.acomodar("lado", 5); g.revisar(); pasos.clear();
        voy(2); CHECK(abre("Grid")); voy(1); CHECK(abre("Normal"));
        e.ventanas.clear(); g.revisar(); CHECK(abre("Grid"));
        g.verFormas(false); pone(5, 1, 1); pasos.clear(); g.acomodar("grilla", 5); CHECK(pasos.starts_with("SetDefaultColumnDisplay \"Grid\"\n"));
        g.acomodar("lado", 5); pasos.clear(); g.olvidar(); g.revisar(); CHECK(pasos.starts_with("SetDefaultColumnDisplay \"Grid\"\n"));
    }
    SECTION("repartir: cada grupo queda donde tiene más, y en orden") {
        for (const Id i : {2, 3}) e.escritorios[i] = {.id = i, .indice = int(i), .salida = "A"};
        pone(10, 1, 1, 2); pone(11, 2, 1, 2); pone(12, 1, 1, 1); pone(20, 2, 1, 1); pone(21, 3, 1, 1);
        CHECK(g.porTipo({"a", "b"}, [](const Ventana &v) { return v.id < 20 ? "a" : "b"; }, {}) == 1);
        CHECK(pasos == "MoveWindowToWorkspace 12 {\"Id\":2}\nMoveWorkspaceToIndex 1 {\"Id\":2}\nMoveWorkspaceToIndex 2 {\"Id\":1}\n");
        pasos.clear(); g.llevar(20, Id{1}); CHECK(pasos.empty()); // ya está ahí
        g.llevar(20, Id{3}); CHECK(pasos == "MoveWindowToWorkspace 20 {\"Id\":3}\n");
    }
}

TEST_CASE("Hyprland: pestañas y espiral, orden por orden") {
    const auto da = [](const hyprland::Reparto &r) { std::string s; for (const auto &o : r.ordenes()) s += o + "\n"; return s; };
    const auto entra = [](const std::string &antes, const std::string &nueva, const char *lado) {
        return "dispatch focuswindow address:" + antes + "\ndispatch layoutmsg preselect " + lado + "\ndispatch settiled address:" + nueva + "\ndispatch focuswindow address:" + antes + "\ndispatch splitratio exact 1.0000\n"; };
    const std::string sueltas = "dispatch setfloating address:0x2\ndispatch setfloating address:0x3\n", foco = "dispatch focuswindow address:0x3\n";
    CHECK(da({{1, 2, 3}, "espiral", {}, 3}) == sueltas + entra("0x1", "0x2", "r") + entra("0x2", "0x3", "d") + foco);
    CHECK(da({{1, 2, 3}, "pestanas", {}, 3}) == sueltas + "dispatch focuswindow address:0x1\ndispatch togglegroup\n" + entra("0x1", "0x2", "r") + "dispatch focuswindow address:0x2\ndispatch moveintogroup l\n"
        + entra("0x1", "0x3", "r") + "dispatch focuswindow address:0x3\ndispatch moveintogroup l\n" + foco);
    CHECK(da({{1}, "pestanas", {}, 0}).empty()); // una sola no se agrupa
    CHECK(da({{1}, "lado", {}, 1, 7}) == "dispatch focuswindow address:0x7\ndispatch togglegroup\ndispatch focuswindow address:0x1\n"); // estaban en pestañas: primero se sueltan
}
