// SPDX-License-Identifier: GPL-3.0-only
// Lo que hace el motor con un escritorio guardado en un archivo. Qué entra y qué no lo dice mudanza.cpp.
#include "base/archivos.hpp"
#include "base/enchufe.hpp"
#include "motor.hpp"
#include "mudanza.hpp"
#include <map>

namespace horyzon {
namespace {
fs::path notas() { return deDatos() / "notas.txt"; }
fs::path anterior() { return deEstado() / "escritorio-anterior.json"; } // el que había antes de traer otro
std::string lasNotas() { return leerArchivo(notas()).value_or(""); }
std::string escrito(const json &j) { return j.dump(2, ' ', false, json::error_handler_t::replace) + "\n"; }
}

std::string Motor::guardarEscritorio(const json &p, json &r) {
    const json x = mudanza::armar(ajustes_.todos(), p.at("opciones"), lasNotas(), p.value("tuyo", false));
    r["sinFondo"] = !x["diseno"].contains("fondo"); // una foto de esta PC
    const std::string t = escrito(x);
    if (t.size() > mudanza::tope) return "Tus notas son demasiado largas para llevarlas acá";
    return guardarArchivo(p.at("ruta").get<std::string>(), t) ? "" : "No pude escribir ahí";
}
std::string Motor::mirarEscritorio(const json &p, json &r) {
    paquete_ = json();
    const auto t = leerAjeno(p.at("ruta").get<std::string>(), mudanza::tope);
    if (!t) return "No lo pude leer, o es demasiado grande";
    auto x = mudanza::entender(*t, p.at("opciones"));
    if (!x) return x.error();
    paquete_ = std::move(*x);
    r["trae"] = mudanza::resumen(paquete_);
    return "";
}
std::string Motor::traerEscritorio(const json &p, json &) { // el que se miró, no el archivo: pudo cambiar en el medio
    if (!paquete_.is_object()) return "Primero elegí un archivo";
    const json x = std::exchange(paquete_, json());
    const bool tuyo = p.value("tuyo", false);
    return cambiarEscritorio(mudanza::poner(ajustes_.propios(), ajustes_.fabrica(), x, p.at("opciones"), tuyo), tuyo && x.contains("tuyo") ? x["tuyo"].value("notas", json()) : json());
}
std::string Motor::volverEscritorio(const json &, json &) {
    const json x = json::parse(leerArchivo(anterior()).value_or(""), nullptr, false);
    if (!x.is_object() || !x.value("propios", json()).is_object()) return "No hay uno anterior";
    return cambiarEscritorio(x["propios"], x.value("notas", json()));
}
std::string Motor::cambiarEscritorio(json propios, const json &escritas) { // lo de ahora queda guardado antes de pisar nada
    if (!guardarArchivo(anterior(), escrito({{"propios", ajustes_.propios()}, {"notas", lasNotas()}}))) return "No pude guardar una copia de lo que tenés, así que no toqué nada";
    const bool bien = ajustes_.reemplazar(std::move(propios)) && (!escritas.is_string() || escritas == lasNotas() || guardarArchivo(notas(), escritas));
    aplicarAjustes();
    decirAjustes();
    return bien ? "" : "No pude guardar todo. ¿Queda lugar en el disco?";
}

void Motor::mudar(const json &p) {
    static const std::map<std::string, std::string (Motor::*)(const json &, json &)> cuales{
        {"guardar", &Motor::guardarEscritorio}, {"mirar", &Motor::mirarEscritorio}, {"traer", &Motor::traerEscritorio}, {"volver", &Motor::volverEscritorio}};
    const std::string que = p.at("que");
    json r{{"tipo", "mudanza"}, {"que", que}, {"error", ""}};
    if (const auto i = cuales.find(que); i != cuales.end()) r["error"] = (this->*i->second)(p, r);
    std::error_code e;
    r["hayAnterior"] = fs::exists(anterior(), e);
    decir(r);
}
}
