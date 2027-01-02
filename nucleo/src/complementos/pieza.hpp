// SPDX-License-Identifier: GPL-3.0-only
// Una pieza de la barra hecha por otro, corriendo aparte. Habla de a un renglón de JSON por vez (docs: complementos/README.md).
// No lleva relojes: dice para cuándo hay que mirarla y fd() da -1 cuando no hay que leerle.
#pragma once
#include "complementos/proceso.hpp"
#include <chrono>
#include <memory>
#include <nlohmann/json.hpp>
#include <optional>
#include <vector>

namespace horyzon {
using json = nlohmann::json;
class Pieza {
public:
    using Reloj = std::chrono::steady_clock;
    using Hora = Reloj::time_point;
    Pieza(std::string nombre, std::vector<std::string> orden, bool oye = false) : nombre_(std::move(nombre)), orden_(std::move(orden)), masPorSegundo_(oye ? conSonido : sinSonido) {}

    void tic(Hora t);  // lanzarla, relanzarla, o darla por colgada
    void leer(Hora t); // hay algo en fd()
    void dato(int direccion, const std::string &texto, Hora t);
    void sonido(const std::vector<int> &bandas, Hora t); // de grave a agudo, de 0 a 100. Si todavía debe una respuesta, espera, y solo cuenta lo último
    void rato(Hora t);                                   // pasaron los segundos que pidió; también espera
    void clic(const std::string &cual, Hora t); // izquierdo, derecho, medio, arriba o abajo
    void parar();                               // un juego, el bloqueo: no cuenta como falla
    void probarDeNuevo() { fallas_.clear(); sigue_ = {}; cambio_ = true; }

    int fd() const;
    std::optional<Hora> pendiente() const;
    bool lista() const { return saludo_; }   // ya se le puede mandar algo
    bool apagada() const;                    // falló demasiado: no se lanza más
    bool tomarCambio() { return std::exchange(cambio_, false); }
    const json &muestra() const { return muestra_; } // icono, texto, color, ayuda y dibujo; null si no hay nada que mostrar

    static constexpr int letrasTexto = 40, letrasAyuda = 200;
    static constexpr int sinSonido = 10, conSonido = 40; // renglones por segundo; el sonido llega 30 veces

private:
    void decir(const json &j, Hora t, std::chrono::milliseconds paciencia);
    void renglones(Hora t);
    bool entender(std::string_view l); // false: no sirve
    bool mostrar(const json &m);
    void fallar(Hora t);
    void soltar();

    std::string nombre_;
    std::vector<std::string> orden_;
    int masPorSegundo_;
    std::unique_ptr<Proceso> proceso_;
    std::string resto_;
    json muestra_;
    std::vector<int> bandas_;     // el sonido que falta mandarle
    bool rato_ = false;           // falta despertarla
    bool saludo_ = false, cambio_ = false;
    int malos_ = 0, leidos_ = 0;  // renglones que no sirven, seguidos; y los de este segundo
    std::optional<Hora> espera_;  // para cuándo tiene que haber contestado
    std::optional<Hora> descanso_; // mandó demasiado: hasta acá no se le lee
    Hora segundo_{}, sigue_{};    // desde cuándo se cuentan; cuándo se puede lanzar
    std::vector<Hora> fallas_;
};
}
