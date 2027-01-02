// SPDX-License-Identifier: GPL-3.0-only
// IDEA de mutter y KWin (preguntar antes de forzar, y solo si no contesta el saludo). Código propio.
#include "ventanas/cierre.hpp"
#include "equipo/sistema.hpp"
#include <algorithm>
#include <csignal>
#include <fstream>
#include <poll.h>
#include <sstream>
extern "C" {
#include <sys/pidfd.h> // en glibc 2.43 no se declara en C por su cuenta
}
#include <unistd.h>

namespace horyzon {
using namespace std::chrono_literals;
namespace {
constexpr auto esperaTraductor = 1s; // contesta en milésimas; si tarda más, es que no tiene los arreglos
constexpr std::string_view traductor = "xwayland-satell"; // el núcleo corta los nombres en 15 letras

struct Datos { std::string nombre; uid_t dueno = uid_t(-1); };
Datos datos(int proceso) {
    constexpr std::string_view nombre = "Name:\t", dueno = "Uid:\t";
    Datos d;
    std::ifstream f("/proc/" + std::to_string(proceso) + "/status");
    for (std::string l; std::getline(f, l);) {
        if (l.starts_with(nombre)) d.nombre = l.substr(nombre.size());
        else if (l.starts_with(dueno)) { d.dueno = uid_t(std::stoul(l.substr(dueno.size()))); break; }
    }
    return d;
}
}

bool esTraductor(int proceso) { return datos(proceso).nombre == traductor; }

Forzable::Forzable(int proceso) {
    if (proceso <= 1 || proceso == getpid() || proceso == getppid()) return;
    fd_ = pidfd_open(proceso, 0);
    if (fd_ < 0) return;
    // Primero la ficha y después los datos: si al final sigue vivo, los datos eran de él.
    const Datos d = datos(proceso);
    if (d.dueno == getuid() && !propio(d.nombre) && sigue()) return;
    close(fd_);
    fd_ = -1;
}
Forzable::~Forzable() { if (fd_ >= 0) close(fd_); }
bool Forzable::sigue() const { pollfd p{fd_, POLLIN, 0}; return fd_ >= 0 && poll(&p, 1, 0) == 0; } // se puede leer recién cuando termina
bool Forzable::forzar() { return sigue() && !pidfd_send_signal(fd_, SIGKILL, nullptr, 0); }

Forzable *Cierre::ficha(int proceso) {
    for (auto *m : {&deX11_, &programas_}) if (const auto i = m->find(proceso); i != m->end() && i->second.sigue()) return &i->second;
    return nullptr;
}

void Cierre::colgada(int proceso, const std::string &titulo, const std::string &app) {
    if (!ficha(proceso)) return;
    avisados_.insert(proceso); // si se le pide otra vez, se avisa otra vez
    noContesta_(proceso, titulo, app);
}

void Cierre::olvidar() {
    std::erase_if(deX11_, [](const auto &x) { return !x.second.sigue(); });
    std::erase_if(avisados_, [&](int p) { return !ficha(p); });
}

void Cierre::revisar() {
    olvidar();
    std::set<int> con;
    for (const auto &[k, v] : estado_.ventanas) con.insert(v.proceso);
    std::erase_if(programas_, [&](const auto &x) { return !con.contains(x.first); });
    for (const int p : con) if (!programas_.contains(p)) programas_.emplace(p, Forzable(p));
    std::set<Id> ahora;
    for (const auto &[k, v] : estado_.ventanas) if (!v.contesta) ahora.insert(k);
    if (ahora == vistas_) return;
    const auto antes = std::exchange(vistas_, ahora);
    const auto de = [&](int proceso) { return std::ranges::any_of(vistas_, [&](Id k) { return estado_.ventanas.at(k).proceso == proceso; }); };
    for (const Id k : antes) if (const auto i = estado_.ventanas.find(k); i != estado_.ventanas.end() && !de(i->second.proceso)) avisados_.erase(i->second.proceso); // volvió
    for (const Id k : ahora) if (const auto &v = estado_.ventanas.at(k); !antes.contains(k)) colgada(v.proceso, v.titulo, v.app);
}

void Cierre::deX11(const std::string &dicho, Reloj::time_point ahora) {
    std::istringstream s(dicho);
    std::string que, titulo;
    int proceso = 0;
    if (!(s >> que >> proceso)) return;
    s.ignore(1);
    std::getline(s, titulo, '\0');
    olvidar();
    if (que == "answered") { avisados_.erase(proceso); deX11_.erase(proceso); return; }
    if (que == "unresponsive") {
        const auto i = std::ranges::find_if(estado_.ventanas, [&](const auto &x) { return x.second.titulo == titulo && esTraductor(x.second.proceso); });
        colgada(proceso, titulo, i == estado_.ventanas.end() ? "" : i->second.app);
        return;
    }
    if (que != "closing") return;
    if (!deX11_.contains(proceso)) deX11_.emplace(proceso, Forzable(proceso));
    if (!espera_ || espera_->titulo != titulo || ahora >= espera_->hasta) return;
    espera_.reset();
    if (auto *f = ficha(proceso)) f->forzar();
}

bool Cierre::forzar(int proceso) {
    if (!avisados_.erase(proceso)) return false;
    auto *f = ficha(proceso);
    return f && f->forzar();
}
bool Cierre::forzarVentana(Id v) {
    const auto i = estado_.ventanas.find(v);
    const auto f = i == estado_.ventanas.end() ? programas_.end() : programas_.find(i->second.proceso);
    return f != programas_.end() && f->second.forzar();
}

void Cierre::esperarX11(const Ventana &v, Reloj::time_point ahora) { espera_ = Espera{v.id, v.titulo, ahora + esperaTraductor}; }
std::optional<Cierre::Reloj::time_point> Cierre::pendiente() const { return espera_ ? std::optional(espera_->hasta) : std::nullopt; }
bool Cierre::seVencio(Reloj::time_point ahora) {
    if (!espera_ || ahora < espera_->hasta) return false;
    const Id ventana = espera_->ventana;
    espera_.reset();
    return estado_.ventanas.contains(ventana);
}
}
