// SPDX-License-Identifier: GPL-3.0-only
#pragma once
#include "ventanas/estado.hpp"
#include <chrono>
#include <set>

namespace horyzon {
struct Gaveta {
    std::string nombre, titulo, icono;
    std::vector<std::string> apps, comando;
    static constexpr double anchoComun = .62, altoComun = .7; // parte de la pantalla que ocupa si no se dice otra cosa
    double ancho = anchoComun, alto = altoComun;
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
    static constexpr double barra = 56; // lo que se le deja arriba: mide 38, y un poco de aire
    double arriba = barra;
    void alternar(const std::string &nombre);
    void traer(Id v);                // la que se guardó acomodada vuelve acomodada; la flotante, flotando
    void guardarEnfocada();          // manda la ventana actual al cajón, o devuelve la última guardada
    void minimizar(Id v = 0);        // guarda esa ventana, o la actual; vuelve desde el dock
    void alAbrir(const Ventana &v);  // una ventana nueva puede ser la que se estaba esperando
    void ordenar();                  // el escritorio oculto existe solo mientras guarda algo, y va último
    std::optional<Reloj::time_point> pendiente() const;
    void tic(Reloj::time_point ahora);
    json resumen() const;
    bool deGaveta(Id v) const;

private:
    const Ventana *ventanaDe(const Gaveta &g) const;
    bool visible(const Ventana &v) const;
    void mostrar(Id v, double ancho, double alto);
    void esconder(Id v);
    void guardar(Id v);
    Id alLado(const Escritorio &c, int n) const;
    std::set<Id> coladas(const Escritorio &c);
    void dejarDeSerlo(const Escritorio &c);
    void saltear(const Escritorio &c);
    void alFinal(const Escritorio &c);
    Estado &estado_;
    Enviar enviar_;
    std::string esperando_;
    Reloj::time_point esperandoHasta_{};
    std::optional<Id> saliendo_, suelta_;
    std::set<Id> llegan_, guardadas_; // las que mandé y todavía no llegaron; las que están bien ahí
    bool empezo_ = false, aProposito_ = false;
    int desde_ = 0; // último escritorio normal en el que estuvo
    Reloj::time_point sale_{};
};
}
