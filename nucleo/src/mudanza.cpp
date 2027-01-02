// SPDX-License-Identifier: GPL-3.0-only
#include "mudanza.hpp"
#include <algorithm>
#include <functional>
#include <map>
#include <ranges>
#include <set>

namespace horyzon::mudanza {
namespace {
constexpr int formato = 1;
constexpr std::size_t letrasId = 120, letrasTexto = 200, masLista = 2000;
constexpr int hondoEscrito = 4; // una lista de objetos con listas adentro; más que eso no lo guarda ninguna pieza

using Forma = std::function<json(const json &)>; // lo que sirve de un valor; null si nada
using Campos = std::map<std::string, Forma>;

Forma texto(std::size_t letras) {
    return [letras](const json &x) -> json {
        if (!x.is_string()) return nullptr;
        const auto &t = x.get_ref<const std::string &>();
        return t.size() <= letras && std::ranges::none_of(t, [](unsigned char c) { return std::iscntrl(c); }) ? x : json();
    };
}
json id(const json &x) {
    const json t = texto(letrasId)(x);
    const auto va = [](unsigned char c) { return std::isalnum(c) || std::string_view("._:@+- ").contains(char(c)); };
    return t.is_string() && !t.get_ref<const std::string &>().empty() && std::ranges::all_of(t.get_ref<const std::string &>(), va) ? t : json();
}
json siNo(const json &x) { return x.is_boolean() ? x : json(); }
Forma numero(double menos, double mas) { return [=](const json &x) { return x.is_number() && x.get<double>() >= menos && x.get<double>() <= mas ? x : json(); }; }
Forma una(std::vector<std::string> cuales) { return [c = std::move(cuales)](const json &x) { return x.is_string() && std::ranges::contains(c, x.get_ref<const std::string &>()) ? x : json(); }; }
Forma lista(Forma cada) {
    return [cada = std::move(cada)](const json &x) -> json {
        if (!x.is_array() || x.size() > masLista) return nullptr;
        json r = json::array();
        for (const auto &v : x) if (json s = cada(v); !s.is_null() && !std::ranges::contains(r, s)) r.push_back(std::move(s));
        return r;
    };
}
json filtrar(const json &x, const Campos &campos) {
    json r = json::object();
    if (x.is_object()) for (const auto &[k, forma] : campos) if (const auto i = x.find(k); i != x.end()) if (json s = forma(*i); !s.is_null()) r[k] = std::move(s);
    return r;
}
Forma objeto(Campos campos, std::string clave = "") { // sin la clave no sirve
    return [c = std::move(campos), clave = std::move(clave)](const json &x) -> json {
        json r = filtrar(x, c);
        return !x.is_object() || (!clave.empty() && !r.contains(clave)) ? json() : r;
    };
}
json color(const json &x) {
    constexpr std::string_view molde = "#rrggbb";
    if (!x.is_string()) return nullptr;
    const auto &t = x.get_ref<const std::string &>();
    return t.size() == molde.size() && t[0] == molde[0] && std::all_of(t.begin() + 1, t.end(), [](unsigned char c) { return std::isxdigit(c); }) ? x : json();
}
json fondo(const json &x) { // el que se dibuja solo, o uno que viene con el sistema
    if (!x.is_string()) return nullptr;
    const auto &t = x.get_ref<const std::string &>();
    const bool sistema = (t.starts_with("/usr/share/backgrounds/") || t.starts_with("/usr/share/wallpapers/")) && !t.contains("..");
    return t == "horizonte" || sistema ? texto(letrasTexto)(x) : json();
}
json efecto(const json &x) { return x.is_string() && std::ranges::all_of(x.get_ref<const std::string &>(), [](unsigned char c) { return std::isalpha(c); }) ? texto(letrasId)(x) : json(); }
// Lo que escribió la persona tiene la forma que le dio cada pieza, y el largo ya lo limita el archivo: se mira qué tan hondo.
// "u" es una dirección que se abre con un clic (la pieza Páginas): solo de internet.
bool seAbre(const std::string &k, const json &v) { return k != "u" || (v.is_string() && (v.get_ref<const std::string &>().starts_with("https://") || v.get_ref<const std::string &>().starts_with("http://"))); }
json escrito(const json &x, int hondo = hondoEscrito) {
    if (!x.is_structured()) return x;
    if (!hondo || x.size() > masLista) return nullptr;
    json r = x.is_array() ? json::array() : json::object();
    for (const auto &[k, v] : x.items()) if (json s = seAbre(k, v) ? escrito(v, hondo - 1) : json(); !s.is_null()) { if (x.is_array()) r.push_back(std::move(s)); else r[k] = std::move(s); }
    return r;
}

const Campos &diseno() {
    constexpr double lejosDelBorde = 5000, unDia = 24, unaSemana = 7 * 24 * 60; // píxeles, horas y minutos
    static const Campos r{
        {"barra", objeto({{"borde", una({"arriba", "abajo"})}, {"lejos", numero(0, lejosDelBorde)}, {"izquierda", lista(id)}, {"medio", lista(id)}, {"derecha", lista(id)}})},
        {"sueltas", lista(objeto({{"id", id}, {"x", numero(0, 1)}, {"y", numero(0, 1)}, {"escala", numero(.1, 10)}, {"encima", siNo}}, "id"))},
        {"fijadas", lista(id)}, {"dockSiempre", siNo}, {"dockIcono", numero(16, 128)},
        // Sin "comando": el programa se busca entre los instalados.
        {"cajon", lista(objeto({{"nombre", texto(letrasTexto)}, {"titulo", texto(letrasTexto)}, {"apps", lista(id)}, {"alto", numero(.1, 1)}, {"ancho", numero(.1, 1)}, {"propia", siNo}}, "nombre"))},
        {"tema", objeto({{"fondo", color}, {"superficie", color}, {"texto", color}, {"tenue", color}, {"acento", color}, {"segundo", color}, {"alerta", color}, {"letra", texto(letrasTexto)}, {"radio", numero(0, 64)}})},
        {"fondo", fondo}, {"fondoCada", numero(0, unaSemana)}, {"coloresDelFondo", siNo}, {"efecto", efecto},
        {"noche", objeto({{"modo", una({"no", "si", "horario"})}, {"kelvin", numero(1000, 10000)}, {"desde", numero(0, unDia)}, {"hasta", numero(0, unDia)}})},
        {"rayas", siNo}, {"achicar", siNo}, {"reabrir", siNo}, {"buscarArchivos", siNo},
    };
    return r;
}
// Dónde vive, sus fechas, los nombres de sus grupos, qué programas usa.
const Campos &tuyo() {
    static const Forma libre = [](const json &x) { return escrito(x); };
    static const Campos r{{"tareas", libre}, {"faltan", libre}, {"clima", libre}, {"grupos", libre}, {"programas", libre}, {"juegos", libre}, {"noSonJuegos", libre}, {"pegadas", libre}, {"letra", siNo}, {"notas", [](const json &x) { return x.is_string() ? x : json(); }},
        {"sueltas", libre}, {"piezas", libre}};
    return r;
}

const json &en(const json &x, std::string_view k) { static const json nada; const auto i = x.is_object() ? x.find(k) : x.end(); return x.is_object() && i != x.end() ? *i : nada; }
std::string clase(const std::string &pieza) { return pieza.substr(0, pieza.find(':')); } // "contador:17" es de la clase "contador"
// Una pieza de un Horyzon más nuevo, o inventada, no se pone: sería un lugar vacío.
void sacarDesconocidas(json &diseno, const json &opciones) {
    const auto falta = [&](const json &x) { const std::string c = clase(x.is_object() ? x["id"] : x); return c != "app" && c != "otro" && !opciones.contains(c); };
    for (const char *z : {"/barra/izquierda", "/barra/medio", "/barra/derecha", "/sueltas"})
        if (const json::json_pointer p(z); diseno.contains(p)) { auto &l = diseno[p]; l.erase(std::remove_if(l.begin(), l.end(), falta), l.end()); }
}
bool seElige(const json &opciones, const std::string &pieza, const std::string &k) {
    const json &o = en(opciones, clase(pieza));
    return o.is_array() && std::ranges::contains(o, json(k));
}
// Las opciones de las piezas (elegidas = true) o lo que se escribió en ellas.
json dePiezas(const json &piezas, const json &opciones, bool elegidas) {
    json r = json::object();
    if (piezas.is_object()) for (const auto &[i, p] : piezas.items()) {
        if (!p.is_object() || id(i).is_null()) continue;
        for (const auto &[k, v] : p.items())
            if (seElige(opciones, i, k) == elegidas) if (json s = elegidas && v.is_structured() ? json() : escrito(v); !s.is_null()) r[i][k] = std::move(s);
    }
    return r;
}
bool deLugar(const std::string &k) { return k == "id" || k == "x" || k == "y" || k == "escala" || k == "encima"; }
// Lo escrito en un papelito va con su lugar. La foto elegida no: es una carpeta de esta PC.
json escritoEnSueltas(const json &sueltas) {
    json r = json::object();
    if (sueltas.is_array()) for (const auto &s : sueltas) {
        const json &i = en(s, "id");
        if (id(i).is_null()) continue;
        for (const auto &[k, v] : s.items()) if (!deLugar(k) && k != "ruta") if (json x = escrito(v); !x.is_null()) r[i.get_ref<const std::string &>()][k] = std::move(x);
    }
    return r;
}
json sueltas(const json &traidas, const json &deAca, const json &escritas) {
    json r = traidas;
    const auto sumar = [](json &a, const json &de) { if (de.is_object()) for (const auto &[k, v] : de.items()) if (!deLugar(k)) a[k] = v; };
    if (deAca.is_array()) for (const auto &s : deAca) {
        const json &i = en(s, "id");
        const auto ya = std::ranges::find_if(r, [&](const json &x) { return x["id"] == i; });
        if (ya != r.end()) sumar(*ya, s);
        else if (const json &t = en(s, "texto"); t.is_string() && t != "") r.push_back(s); // un papelito escrito no se pierde
    }
    for (auto &s : r) sumar(s, en(escritas, s["id"].get_ref<const std::string &>()));
    return r;
}
json conComando(json cajon, const json &deAca, const json &fabrica) { // el programa que abre cada gaveta es el de esta PC
    for (auto &g : cajon) for (const json *de : {&deAca, &fabrica}) {
        const auto m = std::ranges::find_if(*de, [&](const json &x) { return en(x, "nombre") == g["nombre"] && en(x, "apps") == en(g, "apps") && x.contains("comando"); });
        if (m != de->end() && !g.contains("comando")) g["comando"] = (*m)["comando"];
    }
    return cajon;
}
json piezas(const json &deAca, const json &opcionesQueVienen, const json &escritas, const json &opciones) { // de las de acá queda lo escrito, y las opciones son las que vienen
    json r = opcionesQueVienen.is_object() ? dePiezas(deAca, opciones, false) : deAca.is_object() ? deAca : json::object();
    for (const json *de : {&opcionesQueVienen, &escritas}) if (de->is_object()) r.merge_patch(*de);
    return r;
}
}

json armar(const json &a, const json &opciones, const std::string &notas, bool conTuyo) {
    json r{{"horyzon", "escritorio"}, {"formato", formato}, {"diseno", filtrar(a, diseno())}};
    r["diseno"]["piezas"] = dePiezas(en(a, "piezas"), opciones, true);
    if (!conTuyo) return r;
    json t = a;
    t["sueltas"] = escritoEnSueltas(en(a, "sueltas"));
    t["piezas"] = dePiezas(en(a, "piezas"), opciones, false);
    t["notas"] = notas;
    r["tuyo"] = filtrar(t, tuyo());
    return r;
}

std::expected<json, std::string> entender(const std::string &t, const json &opciones) {
    if (t.size() > tope) return std::unexpected("Es demasiado grande para ser un escritorio");
    const json x = json::parse(t, nullptr, false);
    if (x.is_discarded()) return std::unexpected("Está cortado o no es un escritorio de Horyzon");
    if (en(x, "horyzon") != "escritorio" || !en(x, "formato").is_number() || !en(x, "diseno").is_object()) return std::unexpected("No es un escritorio de Horyzon");
    json r{{"nuevo", x["formato"] > formato}, {"diseno", filtrar(x["diseno"], diseno())}};
    if (const json &p = en(x["diseno"], "piezas"); p.is_object()) r["diseno"]["piezas"] = dePiezas(p, opciones, true);
    sacarDesconocidas(r["diseno"], opciones);
    r["recortado"] = r["diseno"] != x["diseno"];
    if (const json &s = en(x, "tuyo"); s.is_object()) {
        r["tuyo"] = filtrar(s, tuyo());
        if (json &p = r["tuyo"]["piezas"]; p.is_object()) p = dePiezas(p, opciones, false); else r["tuyo"].erase("piezas");
        if (json &p = r["tuyo"]["sueltas"]; p.is_object()) { for (auto &q : p) if (q.is_object()) q.erase("ruta"); } else r["tuyo"].erase("sueltas");
    }
    return r;
}

json poner(json propios, const json &fabrica, const json &paquete, const json &opciones, bool conTuyo) {
    static const std::set<std::string> aparte{"piezas", "sueltas", "cajon", "notas"};
    json ahora = fabrica;
    ahora.merge_patch(propios);
    const json &d = paquete["diseno"], &t = en(paquete, conTuyo ? "tuyo" : "");
    const auto dejar = [&](const std::string &k, json v) { if (v == en(fabrica, k)) propios.erase(k); else propios[k] = std::move(v); }; // lo igual a lo de fábrica no se anota: así sigue sus mejoras
    for (const json *de : {&d, &t}) if (de->is_object()) for (const auto &[k, v] : de->items()) if (!aparte.contains(k)) dejar(k, v);
    if (d.contains("cajon")) dejar("cajon", conComando(d["cajon"], en(ahora, "cajon"), en(fabrica, "cajon")));
    if (d.contains("sueltas")) dejar("sueltas", sueltas(d["sueltas"], en(ahora, "sueltas"), en(t, "sueltas")));
    if (json p = piezas(en(ahora, "piezas"), en(d, "piezas"), en(t, "piezas"), opciones); p.empty()) propios.erase("piezas"); else propios["piezas"] = std::move(p);
    return propios;
}

json resumen(const json &p) {
    const json &d = p["diseno"], &b = en(d, "barra");
    json otros = json::array();
    std::size_t barra = 0;
    for (const char *z : {"izquierda", "medio", "derecha"}) for (const auto &x : en(b, z)) { ++barra; if (const std::string i = x; i.starts_with("otro:")) otros.push_back(i.substr(i.find(':') + 1)); }
    const json &t = en(p, "tuyo");
    return {{"barra", barra}, {"sueltas", en(d, "sueltas").size()}, {"otros", otros}, {"tuyo", t.is_object() && !t.empty()}, {"nuevo", p["nuevo"]}, {"recortado", p["recortado"]}};
}
}
