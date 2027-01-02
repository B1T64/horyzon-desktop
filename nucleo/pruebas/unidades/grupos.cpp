// SPDX-License-Identifier: GPL-3.0-only
#include "comun.hpp"
#include "buscar/aplicaciones.hpp"
#include "ventanas/grupos.hpp"
using namespace horyzon;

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
        Grupos g(viejo, deAUna([&](const json &o) -> json {
            if (o == "Workspaces") { json l = json::array(); for (auto &[k, x] : e.escritorios) l.push_back({{"id", k}, {"idx", x.indice}, {"name", nullptr}, {"output", "A"}, {"is_urgent", false}, {"is_active", x.foco}, {"is_focused", x.foco}, {"active_window_id", nullptr}}); return {{"Ok", {{"Workspaces", l}}}}; }
            if (o == "Windows") { json l = json::array(); for (auto &[k, v] : e.ventanas) l.push_back({{"id", k}, {"title", ""}, {"app_id", ""}, {"pid", 1}, {"workspace_id", v.escritorio}, {"is_focused", false}, {"is_floating", false}, {"is_urgent", false}, {"layout", {{"pos_in_scrolling_layout", {v.columna, v.fila}}, {"tile_size", {9, 9}}, {"window_size", {9, 9}}, {"tile_pos_in_workspace_view", nullptr}, {"window_offset_in_tile", {0, 0}}}}}); return {{"Ok", {{"Windows", l}}}}; }
            const auto &a = o["Action"].begin();
            if (a.key() == "MoveWindowToWorkspace") {
                const Id d = a.value()["reference"]["Id"];
                RC_ASSERT(e.escritorios.contains(d)); // nunca a uno que ya no está
                e.ventanas.at(a.value()["window_id"]).escritorio = d;
                acomodarse();
            }
            return {{"Ok", "Handled"}};
        }));
        const auto grupos = [&](const Estado &s) { std::map<Id, std::set<Id>> m; for (auto &[k, v] : s.ventanas) m[v.escritorio].insert(k); std::set<std::set<Id>> r; for (auto &[k, x] : m) r.insert(x); return r; };
        const auto antes = grupos(e);
        const int movidas = g.porTipo({"a", "b", "c", "otros"}, [&](const Ventana &v) { return tipo[v.id]; }, {});
        for (auto &[k, v] : e.ventanas) for (auto &[k2, v2] : e.ventanas) RC_ASSERT((v.escritorio == v2.escritorio) == (tipo[k] == tipo[k2]));
        if (*rc::gen::arbitrary<bool>()) viejo = e; // deshacer en el momento: los avisos de lo ordenado todavía no llegaron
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
        Grupos g(e, deAUna([&](const json &o) -> json {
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
        }));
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
    Grupos g(e, deAUna([&](const json &o) -> json {
        if (o.is_string()) return {};
        const auto a = o["Action"].begin(); auto &foco = e.escritorios[1].ventana;
        if (a.key() == "FocusWindow") {
            foco = a.value()["id"].get<Id>();
            if (++van == cuando) { orden.insert(std::ranges::find(orden, *foco) + 1, 8); foco = 8; abrio = true; numerar(); } // niri la pone al lado de la que tiene el foco
        } else if (a.key() == "MoveColumnToIndex") { std::erase(orden, *foco); orden.insert(orden.begin() + a.value()["index"].get<int>() - 1, *foco); numerar(); }
        return {};
    }));
    if (aMano) g.acomodar("lado", usada); else g.revisar();
    if (!abrio) return;
    CHECK(e.escritorios[1].ventana == Id{8});
    CHECK(std::ranges::find(orden, Id{8}) > std::ranges::find(orden, usada));
}

TEST_CASE("grupos: lo que no hay que acomodar solo") {
    Estado e;
    e.escritorios[1] = {1, 1, "", "A", true, true};
    std::vector<std::string> pedidas;
    Grupos g(e, deAUna([&](const json &o) -> json { if (o.is_string()) return {}; pedidas.push_back(o["Action"].begin().key()); return {{"Ok", "Handled"}}; }));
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
    const int niri = GENERATE(0, 1, 2); // el del sistema, el de Horyzon de antes, que sabe solo la espiral, y el de ahora
    const bool sabe = niri == 2 || (niri == 1 && forma == "espiral");
    Estado e;
    e.escritorios[1] = {1, 1, "", "A", true, true};
    std::vector<std::string> pedidas;
    std::string pantalla;
    Grupos g(e, deAUna([&](const json &o) -> json {
        if (o.is_string()) return {};
        pedidas.push_back(o["Action"].begin().key());
        const auto &p = o["Action"].begin().value();
        if (pedidas.back() == "SetDefaultColumnDisplay" && (!niri || (niri == 1 && p["display"] == "Grid"))) return {{"Err", "error parsing request"}};
        if (p.contains("display")) pantalla = p["display"];
        return {{"Ok", "Handled"}};
    }));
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

TEST_CASE("grupos: los pasos para acomodar a mano, uno por uno") {
    Estado e;
    e.escritorios[1] = {1, 1, "", "A", true, true};
    for (const Id i : {5, 6, 7}) e.ventanas[i] = {.id = i, .escritorio = 1, .columna = i == 7 ? 2 : 1, .fila = i == 6 ? 2 : 1};
    std::string pasos;
    Grupos g(e, deAUna([&](const json &o) -> json {
        if (o.is_string()) return {};
        const auto a = o["Action"].begin(); const json &d = a.value();
        pasos += a.key() + (d.contains("id") ? " " + d["id"].dump() : "") + (d.contains("change") ? " " + d["change"]["SetProportion"].dump() : "") + (d.contains("display") ? " " + d["display"].get<std::string>() : "") + "\n";
        return {{"Ok", "Handled"}};
    }));
    g.acomodar("principal", 7);
    CHECK(pasos == "UnsetWindowMaximizedToEdges 5\nUnsetWindowMaximizedToEdges 6\nUnsetWindowMaximizedToEdges 7\nConsumeOrExpelWindowRight 6\nFocusWindow 7\nMoveColumnToFirst\n"
        "SetWindowWidth 7 60.0\nFocusWindow 7\nSetColumnDisplay Normal\nConsumeOrExpelWindowLeft 6\nSetWindowWidth 5 40.0\nFocusWindow 5\nSetColumnDisplay Normal\n"
        "ResetWindowHeight 7\nResetWindowHeight 5\nResetWindowHeight 6\nFocusWindow 7\nFocusWindow 7\n");
}

TEST_CASE("grupos: la que se abre mientras se juntan se queda con el foco") {
    const int cuando = GENERATE(1, 2, 3, 4, 5, 6, 7, 8, 9, 10), cuantas = GENERATE(1, 2, 3);
    Estado e;
    e.escritorios[1] = {1, 1, "", "A", true, true};
    auto &foco = e.escritorios[1].ventana;
    int van = -100;
    Grupos g(e, deAUna([&](const json &o) -> json {
        if (o.is_object() && o["Action"].begin().key() == "FocusWindow") foco = o["Action"].begin().value()["id"].get<Id>();
        if (o.is_object() && ++van == cuando) { e.ventanas[9] = {.id = 9, .escritorio = 1, .columna = 1, .fila = 2}; foco = 9; }
        return {{"Ok", "Handled"}};
    }));
    g.verFormas();
    g.acomodar(GENERATE("espiral", "grilla"));
    for (int i = 1; i <= cuantas; ++i) e.ventanas[Id(i)] = {.id = Id(i), .escritorio = 1, .columna = i, .fila = 1};
    foco = Id(cuantas); van = 0;
    g.revisar();
    CHECK(foco == (e.ventanas.contains(9) ? Id{9} : Id(cuantas)));
}

TEST_CASE("grupos: acomodar doce ventanas son pocos pedidos, no uno por paso") {
    const std::string forma = GENERATE("grilla", "lado", "principal", "pestanas", "espiral");
    Estado e;
    e.escritorios[1] = {1, 1, "", "A", true, true};
    for (int i = 1; i <= 12; ++i) e.ventanas[i] = {.id = Id(i), .escritorio = 1, .columna = (i + 1) / 2, .fila = 2 - i % 2};
    int pedidos = 0, pasos = 0;
    Grupos g(e, [&](const json &o) -> json { ++pedidos; if (o.is_array()) pasos += int(o.size()); return {{"Ok", "Handled"}}; });
    g.verFormas(); pedidos = 0;
    REQUIRE(g.acomodar(forma, 3));
    CAPTURE(forma, pasos);
    CHECK(pasos > 30);
    CHECK(pedidos <= 10); // tres preguntas dobles, y las órdenes que hay entre una y otra
}
