// SPDX-License-Identifier: GPL-3.0-only
#pragma once
#include "ventanas/estado.hpp"
#include <filesystem>
#include <thread>

namespace horyzon {
struct Miniatura { Id id; std::string ruta; int ancho, alto; };
// Foto chica de cada ventana, aunque esté tapada o en otro espacio. Vacío si el motor de ventanas no lo permite.
std::vector<Miniatura> miniaturas(const std::vector<Id> &ids, const std::filesystem::path &carpeta, int ancho, int alto);

// Las saca en otro hilo: tardan unos 16 ms por ventana, y mientras tanto el motor tiene que atender los atajos.
class Retratista {
public:
    static constexpr int ancho = 240, alto = 150; // en puntos, si no se pide otro tamaño: el del dock
    explicit Retratista(std::filesystem::path carpeta);
    ~Retratista();
    Retratista(const Retratista &) = delete;
    Retratista &operator=(const Retratista &) = delete;
    int fd() const { return fd_; } // avisa cuando están
    void pedir(std::vector<Id> ids, int maxAncho, int maxAlto); // vacío = borrarlas todas
    std::optional<std::vector<Miniatura>> buscar();
private:
    void empezar();
    void borrar() const;
    std::filesystem::path carpeta_;
    std::vector<Id> ids_;
    int ancho_ = ancho, alto_ = alto;
    bool otra_ = false; // cambió el pedido mientras trabajaba
    std::vector<Miniatura> hechas_;
    int fd_;
    std::thread hilo_;
};
}
