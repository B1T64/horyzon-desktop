// SPDX-License-Identifier: GPL-3.0-only
#pragma once
#include "estado.hpp"
#include <chrono>

namespace tero {
struct Gaveta {
    std::string nombre, titulo, icono;
    std::vector<std::string> apps, comando;
    double ancho = .62, alto = .7;
    bool propia = false; // solo la ventana que abrió el cajón (así no se lleva otra terminal)
    std::optional<Id> ventana{};
};

// Ventanas que aparecen desde arriba y se esconden, sobre cualquier escritorio.
class Cajon {
public:
    using Enviar = std::function<void(const json &)>;
    using Reloj = std::chrono::steady_clock;
    Cajon(Estado &e, Enviar enviar) : estado_(e), enviar_(std::move(enviar)) {}
    std::vector<Gaveta> gavetas;
    double arriba = 56; // espacio de la barra
    void alternar(const std::string &nombre);
    void traer(Id v) { mostrar(v, .62, .7); }
    void guardarEnfocada();          // manda la ventana actual al cajón, o devuelve la última guardada
    void alAbrir(const Ventana &v);  // una ventana nueva puede ser la que se estaba esperando
    void alActivarCajon();           // el escritorio oculto nunca se muestra solo
    std::optional<Reloj::time_point> pendiente() const;
    void tic(Reloj::time_point ahora);
    json resumen() const;

private:
    const Ventana *ventanaDe(const Gaveta &g) const;
    bool visible(const Ventana &v) const;
    void mostrar(Id v, double ancho, double alto);
    void esconder(Id v);
    Estado &estado_;
    Enviar enviar_;
    std::string esperando_;
    Reloj::time_point esperandoHasta_{};
    std::optional<Id> saliendo_, suelta_;
    Reloj::time_point sale_{};
};
}
