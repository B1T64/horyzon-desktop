// SPDX-License-Identifier: GPL-3.0-only
// Cambiar la pantalla: lo que se ofrece, lo que se guarda y que siempre se pueda volver.
#include "comun.hpp"
#include "equipo/aparatos.hpp"
using namespace horyzon;
using nlohmann::json;

namespace {
json monitor(const char *modelo, const char *serie, int actual) {
    json o = json::parse(R"({"make":"Philips","physical_size":[480,270],"vrr_supported":false,"vrr_enabled":false,"is_custom_mode":false,
        "modes":[{"width":1920,"height":1080,"refresh_rate":60000,"is_preferred":true},{"width":1920,"height":1080,"refresh_rate":74973,"is_preferred":false},
                 {"width":1920,"height":1080,"refresh_rate":59939,"is_preferred":false},{"width":1280,"height":720,"refresh_rate":60000,"is_preferred":false},
                 {"width":640,"height":480,"refresh_rate":59940,"is_preferred":false}],
        "logical":{"x":0,"y":0,"width":1920,"height":1080,"scale":1.0,"transform":"Normal"}})");
    o["model"] = modelo; o["serial"] = serie ? json(serie) : json(); o["current_mode"] = actual;
    return o;
}
struct Niri { // contesta Outputs y anota lo demás
    json salidas{{"HDMI-A-2", monitor("PHL", "0xADC", 1)}};
    std::vector<json> pedidas;
    bool falla = false;
    PruebaPantalla::Ordenar puerta() {
        return [this](const json &o) -> json {
            if (o == "Outputs") return {{"Ok", {{"Outputs", salidas}}}};
            pedidas.push_back(o);
            return falla ? json{{"Err", "no"}} : json{{"Ok", {{"OutputConfigChanged", "Applied"}}}};
        };
    }
    std::string ultimas() const { // las dos últimas: modo y escala
        const auto &m = pedidas.at(pedidas.size() - 2)["Output"]["action"]["Mode"]["mode"]["Specific"];
        return m["width"].dump() + "x" + m["height"].dump() + "@" + m["refresh"].dump() + " " + pedidas.back()["Output"]["action"]["Scale"]["scale"]["Specific"].dump();
    }
};
const json chica{{"id", "Philips PHL 0xADC"}, {"ancho", 1280}, {"alto", 720}, {"mhz", 60000}, {"escala", 1.25}};
const auto cero = PruebaPantalla::Reloj::time_point{};
}

TEST_CASE("pantalla: aparece elegido lo que tiene puesto, aunque no sea lo que prefiere el monitor") {
    const json p = pantallas({{"HDMI-A-2", monitor("PHL", "0xADC", 1)}}).at(0);
    CHECK(p["id"] == "Philips PHL 0xADC"); CHECK(p["titulo"] == "PHL");
    CHECK(p["ancho"] == 1920); CHECK(p["mhz"] == 74973);
    CHECK(p["tamanos"].size() == 3);
    CHECK(p["tamanos"][0]["veces"] == json::parse(R"([{"mhz":74973,"hz":75},{"mhz":60000,"hz":60}])")); // 59,939 se lee igual que 60
    CHECK(p["tamanos"][0]["escalas"] == json({1., 1.25, 1.5, 1.75, 2.}));
    CHECK(p["tamanos"][2]["escalas"] == json({1.})); // en 640x480 más grande no entra nada
    // Si está puesto el de 59,939, queda ese y no el de 60.
    CHECK(pantallas({{"X", monitor("PHL", "1", 2)}}).at(0)["tamanos"][0]["veces"][1]["mhz"] == 59939);
}

TEST_CASE("pantalla: apagadas, a medio conectar y dos iguales") {
    json apagada = monitor("A", "1", 0), sin = monitor("B", "2", 0), lejos = monitor("C", "3", 99);
    apagada["logical"] = nullptr; sin["current_mode"] = nullptr;
    CHECK(pantallas({{"X", apagada}, {"Y", sin}, {"Z", lejos}, {"W", json::object()}}).empty());
    CHECK(pantallas(nullptr).empty());
    const json dos = pantallas({{"DP-1", monitor("PHL", nullptr, 0)}, {"DP-2", monitor("PHL", nullptr, 0)}});
    CHECK(dos[0]["id"] == "DP-1"); CHECK(dos[1]["id"] == "DP-2");
    CHECK(pantallas({{"DP-1", monitor("A\" } spawn \"x", "1", 0)}}).at(0)["id"] == "DP-1");
}

TEST_CASE("pantalla: lo guardado entra en la configuración de niri, y lo raro no") {
    const json bien{{"ancho", 1920}, {"alto", 1080}, {"mhz", 74973}, {"escala", 1.25}};
    CHECK(pantallasNiri({{"Philips PHL 1", bien}}) == "output \"Philips PHL 1\" { mode \"1920x1080@74.973\"; scale 1.2500; }\n");
    json todo = bien;
    todo.update({{"x", -1920}, {"y", 0}, {"giro", "90"}, {"vrr", true}});
    CHECK(pantallasNiri({{"A", todo}}).contains("position x=-1920 y=0; transform \"90\"; variable-refresh-rate; }"));
    const json raros{{"ancho", "1920\" }"}, {"alto", 0}, {"mhz", -1}, {"escala", 50}, {"x", 1e9}}; // con nombre: g++ 14 destruye el temporal antes del bucle
    for (const auto &[k, v] : raros.items()) {
        json mal = todo; mal[k] = v;
        CHECK(pantallasNiri({{"A", mal}}).empty());
    }
    CHECK(pantallasNiri({{"A\" } spawn-at-startup \"x", bien}, {"B", 3}}).empty());
    json giro = bien; giro["giro"] = "90\" } spawn";
    CHECK_FALSE(pantallasNiri({{"A", giro}}).contains("spawn"));
    CHECK(pantallasNiri(7).empty());
}

TEST_CASE("pantalla: sin contestar vuelve sola a los 15 segundos") {
    Carpeta c; Niri n; PruebaPantalla p(c.r / "nota", n.puerta());
    REQUIRE(p.empezar(chica, cero));
    CHECK(n.ultimas() == "1280x720@60.0 1.25"); CHECK(p.pendiente() == cero + std::chrono::seconds(15));
    CHECK_FALSE(p.tic(cero + std::chrono::milliseconds(14999))); CHECK(n.pedidas.size() == 2);
    CHECK(p.tic(cero + PruebaPantalla::plazo)); CHECK(n.ultimas() == "1920x1080@74.973 1.0");
    CHECK_FALSE(p.pendiente()); CHECK_FALSE(p.volver()); CHECK(p.dejar().is_null()); CHECK_FALSE(std::filesystem::exists(c.r / "nota"));
}

TEST_CASE("pantalla: dejarla así devuelve lo que se guarda y ya no vuelve") {
    Carpeta c; Niri n; PruebaPantalla p(c.r / "nota", n.puerta());
    REQUIRE(p.empezar(chica, cero));
    json guardado{{"pantallas", {{"Philips PHL 0xADC", {{"giro", "90"}, {"x", 5}}}}}}; // de otra vez: lo que ya no va se borra
    guardado.merge_patch(p.dejar());
    CHECK(guardado["pantallas"]["Philips PHL 0xADC"] == json{{"ancho", 1280}, {"alto", 720}, {"mhz", 60000}, {"escala", 1.25}});
    CHECK_FALSE(p.tic(cero + std::chrono::hours(1))); CHECK(n.pedidas.size() == 2);
    CHECK_FALSE(PruebaPantalla(c.r / "nota", n.puerta()).volver());
}

TEST_CASE("pantalla: si el motor se cae en plena prueba, el siguiente vuelve") {
    Carpeta c; Niri n;
    REQUIRE(PruebaPantalla(c.r / "nota", n.puerta()).empezar(chica, cero));
    CHECK(PruebaPantalla(c.r / "nota", n.puerta()).volver()); CHECK(n.ultimas() == "1920x1080@74.973 1.0");
    CHECK_FALSE(PruebaPantalla(c.r / "nota", n.puerta()).volver());
    c.escribir("nota", "{ rota"); CHECK(PruebaPantalla(c.r / "nota", n.puerta()).volver()); CHECK(n.pedidas.size() == 4);
}

TEST_CASE("pantalla: no se prueba lo que el monitor no ofrece") {
    Carpeta c; Niri n; PruebaPantalla p(c.r / "nota", n.puerta());
    for (const json &cambio : {json{{"id", "otro"}}, json{{"mhz", 144000}}, json{{"ancho", 1281}}, json{{"escala", 7}}, json{{"escala", 2}}}) { // 1280x720 al doble no deja lugar
        json mal = chica; mal.update(cambio);
        CHECK_FALSE(p.empezar(mal, cero));
    }
    CHECK(n.pedidas.empty()); CHECK_FALSE(p.pendiente());
    n.falla = true;
    CHECK_FALSE(p.empezar(chica, cero)); CHECK_FALSE(p.pendiente()); CHECK_FALSE(std::filesystem::exists(c.r / "nota"));
}

TEST_CASE("pantalla: un modo puesto a mano no se toca, pero sí el tamaño de las cosas") {
    Carpeta c; Niri n; PruebaPantalla p(c.r / "nota", n.puerta());
    n.salidas["HDMI-A-2"]["is_custom_mode"] = true;
    CHECK(pantallas(n.salidas)[0]["tamanos"].size() == 1);
    CHECK_FALSE(p.empezar(chica, cero)); CHECK(n.pedidas.empty());
    json grande = chica; grande.update({{"ancho", 1920}, {"alto", 1080}, {"mhz", 74973}});
    REQUIRE(p.empezar(grande, cero)); REQUIRE(n.pedidas.size() == 1); CHECK(n.pedidas[0]["Output"]["action"].contains("Scale"));
    json guardado = json::object(); guardado.merge_patch(p.dejar());
    CHECK(pantallasNiri(guardado["pantallas"]) == "output \"Philips PHL 0xADC\" { mode custom=true \"1920x1080@74.973\"; scale 1.2500; }\n");
}
