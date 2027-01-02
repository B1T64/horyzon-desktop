// SPDX-License-Identifier: GPL-3.0-only
// Ventanas a las que se les pidió cerrarse y no contestan. Solo avisa y, si la persona lo elige, fuerza: nunca solo.
// Quién no contesta lo averiguan niri y el traductor de X11 (parches/) con un saludo: un programa que pregunta si guardar contesta, y no cuenta.
#pragma once
#include "ventanas/estado.hpp"
#include <chrono>
#include <set>
#include <utility>

namespace horyzon {
// Un proceso que se puede forzar. Guarda su ficha en el núcleo (pidfd) y no su número: si termina y otro hereda el número, al otro no le pasa nada.
class Forzable {
public:
    explicit Forzable(int proceso); // vacía si no existe, es de otro usuario o es parte del escritorio
    Forzable(Forzable &&o) noexcept : fd_(std::exchange(o.fd_, -1)) {}
    Forzable &operator=(Forzable &&o) noexcept { std::swap(fd_, o.fd_); return *this; }
    ~Forzable();
    explicit operator bool() const { return fd_ >= 0; }
    bool sigue() const; // todavía no terminó
    bool forzar();      // false si ya había terminado
private:
    int fd_ = -1;
};

bool esTraductor(int proceso); // el de X11: todas esas ventanas figuran con su proceso

class Cierre {
public:
    using Reloj = std::chrono::steady_clock;
    using NoContesta = std::function<void(int proceso, const std::string &titulo, const std::string &app)>;
    Cierre(Estado &e, NoContesta n) : estado_(e), noContesta_(std::move(n)) {}
    void revisar();                         // después de cada evento de niri
    void deX11(const std::string &dicho, Reloj::time_point ahora); // "closing|unresponsive|answered PROCESO TÍTULO", de parches/satelite
    bool forzar(int proceso);               // uno que se avisó; false si ya contesta o terminó
    bool forzarVentana(Id v);               // sin aviso previo, el programa de esa ventana; false si no se puede
    // Va por título: el traductor solo habla de las que se pidió cerrar, así que otra con el mismo título se confunde únicamente si se pide cerrarla en ese instante.
    void esperarX11(const Ventana &v, Reloj::time_point ahora); // esa ventana se va a cerrar: cuando el traductor diga de qué proceso es, se lo fuerza
    std::optional<Reloj::time_point> pendiente() const;
    // El traductor no dijo nada (es el del sistema, sin los arreglos) y la ventana sigue ahí. Si se cerró, no hay nada que avisar.
    bool seVencio(Reloj::time_point ahora);
private:
    Forzable *ficha(int proceso);
    void olvidar(); // los que terminaron; va antes de anotar otro, que puede heredar el número
    void colgada(int proceso, const std::string &titulo, const std::string &app);
    struct Espera { Id ventana; std::string titulo; Reloj::time_point hasta; };
    Estado &estado_;
    NoContesta noContesta_;
    // La ficha se toma al ver la ventana o al pedirle el cierre, no al forzar: un número puede pasar a otro programa en el medio.
    std::map<int, Forzable> programas_, deX11_; // los que tienen ventanas; los de X11 a los que se les pidió cerrarse
    std::set<int> avisados_;
    std::set<Id> vistas_; // las ventanas de niri que no contestan
    std::optional<Espera> espera_;
};
}
