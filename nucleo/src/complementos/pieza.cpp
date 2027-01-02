// SPDX-License-Identifier: GPL-3.0-only
#include "complementos/pieza.hpp"
#include "base/enchufe.hpp"
#include "complementos/manifiesto.hpp"
#include <algorithm>
#include <cmath>

namespace horyzon {
using namespace std::chrono_literals;
namespace {
constexpr auto pacienciaAbrir = 10s, paciencia = 2s; // abrir tarda más: systemd arma los topes, y con la PC ocupada puede demorar
constexpr auto memoria = 5min;                       // las fallas de antes no cuentan
constexpr std::array<std::chrono::seconds, 2> relanzar{1s, 5s}; // después de la primera y de la segunda; a la tercera queda apagada
constexpr int masMalos = 10;
constexpr size_t masRenglon = 4096;
constexpr std::string_view colores[] = {"texto", "tenue", "acento", "segundo", "alerta"}; // los de Tema.qml
struct Forma { std::string_view nombre; size_t menos, mas; }; // con cuántos números se dibuja
constexpr Forma formas[] = {{"barras", 1, 32}, {"linea", 2, 60}, {"medidor", 1, 1}, {"espectro", 1, 32}};

// Lo que dibuja la barra con los números de la pieza, en enteros de 0 a 100: menos detalle no se ve. null: no sirve.
json dibujo(const json &d) {
    if (!d.is_object() || d.size() != 2 || !d.contains("forma") || !d.contains("valores") || !d["valores"].is_array()) return nullptr;
    const auto f = std::ranges::find_if(formas, [&](const Forma &x) { return d["forma"] == x.nombre; });
    const auto &v = d["valores"];
    if (f == std::end(formas) || v.size() < f->menos || v.size() > f->mas || !std::ranges::all_of(v, [](const json &x) { return x.is_number(); })) return nullptr;
    json r{{"forma", f->nombre}, {"valores", json::array()}};
    for (const auto &x : v) r["valores"].push_back(std::lround(std::clamp(x.get<double>(), 0., 100.)));
    return r;
}
}

bool Pieza::apagada() const { return fallas_.size() > relanzar.size(); }
int Pieza::fd() const { return proceso_ && !descanso_ ? proceso_->salida() : -1; }
std::optional<Pieza::Hora> Pieza::pendiente() const {
    if (!proceso_) return apagada() ? std::nullopt : std::optional(sigue_);
    if (espera_ && descanso_) return std::min(*espera_, *descanso_);
    return espera_ ? espera_ : descanso_;
}

void Pieza::soltar() {
    proceso_.reset();
    resto_.clear();
    bandas_.clear();
    saludo_ = rato_ = false;
    malos_ = leidos_ = 0;
    espera_.reset();
    descanso_.reset();
}
void Pieza::parar() { soltar(); sigue_ = {}; }
void Pieza::fallar(Hora t) {
    soltar();
    muestra_ = nullptr;
    cambio_ = true;
    std::erase_if(fallas_, [&](Hora f) { return t - f > memoria; });
    fallas_.push_back(t);
    if (!apagada()) sigue_ = t + relanzar[fallas_.size() - 1];
}

void Pieza::tic(Hora t) {
    if (!proceso_) {
        if (apagada() || t < sigue_) return;
        proceso_ = std::make_unique<Proceso>(orden_);
        if (proceso_->salida() < 0) return fallar(t);
        return decir({{"hola", Manifiesto::api}}, t, pacienciaAbrir);
    }
    if (espera_ && t >= *espera_) return fallar(t);
    if (descanso_ && t >= *descanso_) { descanso_.reset(); renglones(t); }
}

void Pieza::decir(const json &j, Hora t, std::chrono::milliseconds cuanto) {
    if (!proceso_->decir(j.dump() + "\n")) return fallar(t);
    if (!espera_) espera_ = t + cuanto;
}
void Pieza::dato(int d, const std::string &texto, Hora t) { if (saludo_) decir({{"dato", "internet"}, {"direccion", d}, {"texto", texto}}, t, paciencia); }
void Pieza::sonido(const std::vector<int> &bandas, Hora t) {
    bandas_ = bandas;
    if (saludo_ && !espera_) decir({{"dato", "sonido"}, {"bandas", std::exchange(bandas_, {})}}, t, paciencia);
}
void Pieza::rato(Hora t) {
    rato_ = saludo_ && espera_;
    if (saludo_ && !espera_) decir({{"dato", "rato"}}, t, paciencia);
}
void Pieza::clic(const std::string &cual, Hora t) { if (saludo_) decir({{"clic", cual}}, t, paciencia); }

void Pieza::leer(Hora t) {
    if (!proceso_) return;
    char b[masRenglon];
    const ssize_t n = read(proceso_->salida(), b, sizeof b);
    if (n < 0 && (errno == EAGAIN || errno == EINTR)) return;
    if (n <= 0) return fallar(t); // se fue
    resto_.append(b, n);
    renglones(t);
}
void Pieza::renglones(Hora t) {
    if (t - segundo_ >= 1s) { segundo_ = t; leidos_ = 0; }
    for (size_t p; (p = resto_.find('\n')) != resto_.npos;) {
        // De más: no se le lee hasta el próximo segundo. Se le llena el caño y se frena sola.
        if (leidos_++ >= masPorSegundo_) { descanso_ = segundo_ + 1s; return; }
        const bool sirve = p <= masRenglon && entender(std::string_view(resto_).substr(0, p));
        resto_.erase(0, p + 1);
        malos_ = sirve ? 0 : malos_ + 1;
        if (sirve) espera_.reset();
        else if (!saludo_ || malos_ >= masMalos) return fallar(t);
    }
    if (resto_.size() > masRenglon) return fallar(t);
    if (!bandas_.empty()) sonido(bandas_, t);
    if (rato_) rato(t);
}

bool Pieza::entender(std::string_view l) {
    if (muyHondo(l)) return false;
    const json j = json::parse(l, nullptr, false);
    if (!j.is_object() || j.size() != 1) return false;
    const auto i = j.begin(); // no con items(): lo que devuelve se destruye antes de usarlo
    const std::string &que = i.key();
    const json &v = i.value();
    if (!saludo_) return saludo_ = que == "hola" && v == Manifiesto::api;
    if (que == "listo") return true;
    return que == "mostrar" && mostrar(v);
}
bool Pieza::mostrar(const json &m) {
    if (!m.is_object()) return false;
    json r{{"icono", ""}, {"texto", ""}, {"color", "texto"}, {"ayuda", ""}, {"dibujo", nullptr}};
    for (const auto &[k, v] : m.items()) {
        const bool numeros = k == "dibujo";
        if (!r.contains(k) || (!numeros && !v.is_string())) return false;
        r[k] = numeros ? dibujo(v) : v;
        if (r[k].is_null()) return false;
    }
    if (const auto i = r["icono"].get<std::string>(); !i.empty() && !nombreDeIcono(i)) return false;
    if (!std::ranges::contains(colores, r["color"].get<std::string>())) return false;
    r["texto"] = limpio(r["texto"].get<std::string>(), letrasTexto);
    // Siempre firmada: así no se puede hacer pasar por Horyzon.
    const auto a = limpio(r["ayuda"].get<std::string>(), letrasAyuda);
    r["ayuda"] = a.empty() ? nombre_ : nombre_ + ": " + a;
    if (r != muestra_) { muestra_ = std::move(r); cambio_ = true; }
    return true;
}
}
