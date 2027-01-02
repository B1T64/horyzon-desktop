// SPDX-License-Identifier: GPL-3.0-only
#pragma once
#include "buscar/aplicaciones.hpp"
#include "ventanas/estado.hpp"
#include <chrono>
#include <filesystem>
#include <set>

namespace horyzon {
// Ventanas que te siguen al cambiar de espacio: el video flotante del navegador, o la que elijas.
class Pegadas {
public:
    using Enviar = std::function<void(const json &)>;
    Pegadas(const Estado &e, Enviar enviar) : estado_(e), enviar_(std::move(enviar)) {}
    std::vector<std::string> titulos; // en minúsculas
    bool alternar(Id v);              // true = quedó pegada
    const std::set<Id> &todas() const { return ids_; }
    bool tiene(Id v) const { return ids_.contains(v); }
    void revisar();                   // después de cada novedad del motor de ventanas
private:
    const Estado &estado_;
    Enviar enviar_;
    std::set<Id> ids_, vistas_;
};

// Los cuadros de guardar o abrir que el portal abre en nombre de otro programa. Mientras están, ese programa no responde:
// por eso van siempre con él, y tocarlo te lleva al cuadro. IDEA de los diálogos pegados de GNOME.
class Cuadros {
public:
    using Enviar = std::function<void(const json &)>;
    Cuadros(const Estado &e, Enviar enviar) : estado_(e), enviar_(std::move(enviar)) {}
    void alAbrir(const Ventana &v);
    void revisar(); // después de cada novedad del motor de ventanas
private:
    const Estado &estado_;
    Enviar enviar_;
    std::map<Id, Id> duenos_; // cuadro -> ventana que lo pidió
    std::optional<Id> foco_;
    Id ultima_ = 0; // la última usada que no es un cuadro
};

// Qué programas había abiertos y en qué espacio, para poder reabrirlos al entrar.
class Reabrir {
public:
    using Reloj = std::chrono::steady_clock;
    using Lista = std::vector<std::pair<std::string, int>>; // programa, número de espacio
    explicit Reabrir(std::filesystem::path ruta) : ruta_(std::move(ruta)) {}
    static Lista mirar(const Estado &e, const Aplicaciones &a, const Pegadas &p);
    Lista empezar(Reloj::time_point ahora);         // lo guardado; hasta que se abra todo no se pisa
    bool pedir(const std::string &programa, Id espacio, Reloj::time_point ahora); // false si ya se está abriendo ahí
    json alAbrir(const std::string &programa); // espacio que le toca a esta ventana, como lo nombra niri; vacío si ninguno
    void anotar(Lista l, Reloj::time_point ahora);
    std::optional<Reloj::time_point> pendiente() const;
    void tic(Reloj::time_point ahora);
private:
    std::filesystem::path ruta_;
    Lista esperando_, guardada_, nueva_;
    std::vector<std::pair<std::string, Id>> pedidos_; // los que abriste para un grupo
    Reloj::time_point hasta_{}, hastaPedidos_{}, guardar_{};
    bool falta_ = false;
};
}
