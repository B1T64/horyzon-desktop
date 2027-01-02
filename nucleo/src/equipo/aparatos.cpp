// SPDX-License-Identifier: GPL-3.0-only
#include "equipo/aparatos.hpp"
#include "ajustes.hpp"
#include "base/texto.hpp"
#include <algorithm>
#include <array>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <format>
#include <fstream>
#include <limits>
#include <tuple>
#include <utility>
#include <vector>

namespace horyzon {
using nlohmann::json;
namespace {
constexpr std::array escalas{1., 1.25, 1.5, 1.75, 2.};
constexpr double escalaMenor = .5, escalaMayor = 4; // las que se aceptan de lo guardado
constexpr double lugarMinimo = 800 * 480;           // con menos que esto niri tampoco la ofrece: no entra nada
constexpr int ladoMayor = std::numeric_limits<std::uint16_t>::max(), mhzMayor = 1'000'000, lejosMayor = 100'000;
constexpr double mhzPorHz = 1000, parecidas = .01;
// Como los dice niri por su puerta y como los lee de su configuración.
constexpr std::array<std::pair<std::string_view, std::string_view>, 7> giros{{{"90", "90"}, {"180", "180"}, {"270", "270"}, {"Flipped", "flipped"}, {"Flipped90", "flipped-90"}, {"Flipped180", "flipped-180"}, {"Flipped270", "flipped-270"}}};

struct Modo {
    int ancho = 0, alto = 0, mhz = 0;
    bool operator==(const Modo &) const = default;
    bool mismoLugar(const Modo &o) const { return ancho == o.ancho && alto == o.alto; }
    int hz() const { return int(std::lround(mhz / mhzPorHz)); }
};
struct Pantalla {
    std::string conector, id, titulo;
    std::vector<Modo> modos;
    Modo actual;
    double escala = 1;
    bool aMano = false; // un modo escrito a mano en pc.kdl, que el monitor no ofrece: se cambia el tamaño de las cosas, el modo no
    json lugar;         // dónde está y cómo está girada, para no perderlo al guardar
};

bool nombreLimpio(const std::string &s) { return !s.empty() && std::ranges::none_of(s, [](unsigned char c) { return c < ' ' || c == suprimir || c == '"' || c == '\\'; }); }
std::string texto(const json &o, const char *k) { const auto i = o.find(k); return i != o.end() && i->is_string() ? i->get<std::string>() : "Unknown"; }
bool igual(double a, double b) { return std::abs(a - b) < parecidas; }

Pantalla leer(const std::string &conector, const json &o) {
    Pantalla p{conector, conector, conector, {}, {}, o.at("logical").at("scale"), o.value("is_custom_mode", false), json::object()};
    const std::string marca = texto(o, "make"), modelo = texto(o, "model"), serie = texto(o, "serial");
    if (modelo != "Unknown") p.titulo = modelo;
    // Por marca, modelo y número, así vale aunque el cable cambie de lugar.
    if (const std::string id = marca + " " + modelo + " " + serie; (marca != "Unknown" || modelo != "Unknown" || serie != "Unknown") && nombreLimpio(id)) p.id = id;
    for (const auto &m : o.at("modes")) p.modos.push_back({m.at("width"), m.at("height"), m.at("refresh_rate")});
    p.actual = p.modos.at(o.at("current_mode").get<size_t>());
    const auto &l = o["logical"];
    p.lugar = {{"x", l.at("x")}, {"y", l.at("y")}, {"giro", nullptr}, {"vrr", nullptr}, {"aMano", nullptr}};
    // Las pantallas que vienen puestas en el equipo pueden estar giradas de fábrica, y niri ya lo suma solo.
    const bool propia = std::ranges::any_of(std::array{"eDP", "DSI", "LVDS"}, [&](const char *c) { return conector.starts_with(c); });
    if (const std::string g = l.value("transform", "Normal"); !propia && g != "Normal") p.lugar["giro"] = g;
    if (o.value("vrr_enabled", false)) p.lugar["vrr"] = true;
    if (p.aMano) { p.lugar["aMano"] = true; p.modos = {p.actual}; }
    return p;
}

std::vector<Pantalla> leerTodas(const json &salidas) {
    std::vector<Pantalla> r;
    if (!salidas.is_object()) return r;
    for (const auto &[n, o] : salidas.items()) try { if (o.at("logical").is_object() && o.at("current_mode").is_number() && nombreLimpio(n)) r.push_back(leer(n, o)); } catch (const std::exception &) {} // apagada o a medio conectar
    // Dos iguales y sin número de serie: solo el conector las distingue.
    std::vector<std::string> ids;
    ids.reserve(r.size());
    for (const auto &p : r) ids.push_back(p.id);
    for (auto &p : r) if (std::ranges::count(ids, p.id) > 1) p.id = p.conector;
    if (r.size() == 1) { r[0].lugar["x"] = nullptr; r[0].lugar["y"] = nullptr; } // sola no hay dónde ponerla
    return r;
}

std::vector<double> escalasDe(const Modo &m, double puesta) {
    std::vector<double> r;
    for (const double e : escalas) if (m.ancho / e * (m.alto / e) >= lugarMinimo) r.push_back(e);
    if (std::ranges::none_of(r, [&](double e) { return igual(e, puesta); })) { r.push_back(puesta); std::ranges::sort(r); }
    return r;
}

// Sin repetir los que se leen igual (60 y 59,94): de esos queda el que está puesto o, si no, el primero que dijo el monitor.
std::vector<Modo> sinRepetir(const Pantalla &p) {
    std::vector<Modo> r{p.actual};
    for (const auto &m : p.modos) if (std::ranges::none_of(r, [&](const Modo &o) { return m.mismoLugar(o) && m.hz() == o.hz(); })) r.push_back(m);
    std::ranges::sort(r, [](const Modo &a, const Modo &b) { return std::tuple(a.ancho * a.alto, a.ancho, a.mhz) > std::tuple(b.ancho * b.alto, b.ancho, b.mhz); });
    return r;
}

// Si el modo es el mismo no se pide: la pantalla no parpadea, y uno hecho a mano queda tal cual.
json ordenesPara(const std::string &conector, const Modo &m, double escala, bool otroModo) {
    const auto orden = [&](json que) { return json{{"Output", {{"output", conector}, {"action", std::move(que)}}}}; };
    json r = json::array();
    if (otroModo) r.push_back(orden({{"Mode", {{"mode", {{"Specific", {{"width", m.ancho}, {"height", m.alto}, {"refresh", m.mhz / mhzPorHz}}}}}}}}));
    r.push_back(orden({{"Scale", {{"scale", {{"Specific", escala}}}}}}));
    return r;
}

int entero(const json &o, const char *k, int menor, int mayor) {
    const auto &v = o.at(k);
    if (!v.is_number_integer() || v.get<std::int64_t>() < menor || v.get<std::int64_t>() > mayor) throw std::out_of_range(k);
    return v;
}

std::string lineaNiri(const std::string &id, const json &o) {
    if (!nombreLimpio(id)) throw std::out_of_range("id");
    const double escala = o.at("escala");
    if (!(escala >= escalaMenor && escala <= escalaMayor)) throw std::out_of_range("escala");
    std::string r = std::format("output \"{}\" {{ mode {}\"{}x{}@{:.3f}\"; scale {:.4f}; ", id, o.value("aMano", false) ? "custom=true " : "", entero(o, "ancho", 1, ladoMayor), entero(o, "alto", 1, ladoMayor), entero(o, "mhz", 1, mhzMayor) / mhzPorHz, escala);
    if (o.contains("x") && o.contains("y")) r += std::format("position x={} y={}; ", entero(o, "x", -lejosMayor, lejosMayor), entero(o, "y", -lejosMayor, lejosMayor));
    if (const auto g = std::ranges::find(giros, o.value("giro", ""), [](const auto &x) { return x.first; }); g != giros.end()) r += std::format("transform \"{}\"; ", g->second);
    if (o.value("vrr", false)) r += "variable-refresh-rate; ";
    return r + "}\n";
}
}

json pantallas(const json &salidas) {
    json r = json::array();
    for (const auto &p : leerTodas(salidas)) {
        json tamanos = json::array();
        for (const auto &m : sinRepetir(p)) {
            if (tamanos.empty() || tamanos.back()["ancho"] != m.ancho || tamanos.back()["alto"] != m.alto) tamanos.push_back({{"ancho", m.ancho}, {"alto", m.alto}, {"escalas", escalasDe(m, p.actual.mismoLugar(m) ? p.escala : 1)}, {"veces", json::array()}});
            tamanos.back()["veces"].push_back({{"mhz", m.mhz}, {"hz", m.hz()}});
        }
        r.push_back({{"id", p.id}, {"titulo", p.titulo}, {"aMano", p.aMano}, {"ancho", p.actual.ancho}, {"alto", p.actual.alto}, {"mhz", p.actual.mhz}, {"escala", p.escala}, {"tamanos", tamanos}});
    }
    return r;
}

std::string pantallasNiri(const json &guardadas) {
    std::string r;
    if (!guardadas.is_object()) return r;
    for (const auto &[id, o] : guardadas.items()) try { r += lineaNiri(id, o); } catch (const std::exception &e) { std::fprintf(stderr, "horyzon: salteo la pantalla %s: %s\n", id.c_str(), e.what()); }
    return r;
}

bool PruebaPantalla::mandar(const json &ordenes) const {
    return std::ranges::all_of(ordenes, [&](const json &o) { const json r = ordenar_(o); return r.contains("Ok") && r["Ok"] != json{{"OutputConfigChanged", "OutputWasMissing"}}; });
}

bool PruebaPantalla::empezar(const json &pedido, Reloj::time_point ahora) {
    volver(); // una por vez, y siempre desde lo guardado
    const json salidas = ordenar_("Outputs");
    const auto todas = leerTodas(salidas.value("/Ok/Outputs"_json_pointer, json()));
    const auto p = std::ranges::find(todas, pedido.at("id").get<std::string>(), &Pantalla::id);
    if (p == todas.end()) return false;
    const Modo m{pedido.at("ancho"), pedido.at("alto"), pedido.at("mhz")};
    const double escala = pedido.at("escala");
    const auto sirven = escalasDe(m, p->actual.mismoLugar(m) ? p->escala : 1);
    if (!std::ranges::contains(p->modos, m) || std::ranges::none_of(sirven, [&](double e) { return igual(e, escala); })) return false;
    json o = p->lugar;
    o.update({{"ancho", m.ancho}, {"alto", m.alto}, {"mhz", m.mhz}, {"escala", escala}});
    const bool otro = m != p->actual;
    antes_ = ordenesPara(p->conector, p->actual, p->escala, otro);
    elegido_ = {{"pantallas", {{p->id, o}}}};
    if (!guardarArchivo(nota_, antes_.dump())) return false; // sin la nota, una caída la dejaría cambiada
    hasta_ = ahora + plazo;
    if (mandar(ordenesPara(p->conector, m, escala, otro))) return true;
    volver();
    return false;
}

json PruebaPantalla::dejar() {
    if (!hasta_) return nullptr;
    hasta_.reset();
    std::error_code e;
    std::filesystem::remove(nota_, e);
    return elegido_;
}

bool PruebaPantalla::volver() {
    if (!hasta_) { // ¿quedó una a medias de un motor que se cayó?
        std::ifstream f(nota_);
        if (!f) return false;
        antes_ = json::parse(f, nullptr, false);
        if (!antes_.is_array()) antes_ = json::array();
    }
    hasta_.reset();
    mandar(antes_);
    std::error_code e;
    std::filesystem::remove(nota_, e);
    return true;
}
}
