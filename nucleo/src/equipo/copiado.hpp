// SPDX-License-Identifier: GPL-3.0-only
#pragma once
#include "base/unidades.hpp"
#include <deque>
#include <functional>
#include <memory>
#include <string>
#include <vector>

namespace horyzon {
struct Copia { unsigned long id; std::string texto; bool fija = false; std::string tipo{}; }; // tipo: vacío = texto; si no, image/... y texto son los bytes

// La lista sola, sin Wayland, para poder probarla.
class Historial {
public:
    // NOLINTNEXTLINE(readability-magic-numbers): el nombre ya dice qué es cada uno; los largos, en bytes
    size_t maximo = 60, largoMaximo = mebi, maximoImagenes = 12, largoImagen = 12 * mebi;
    bool agregar(std::string texto, std::string tipo = "");
    bool fijar(unsigned long id);
    bool borrar(unsigned long id);
    void vaciar(); // deja las fijas
    const Copia *por(unsigned long id) const;
    const std::deque<Copia> &todas() const { return copias_; }
private:
    void recortar();
    std::deque<Copia> copias_;
    unsigned long siguiente_ = 1;
};
bool esSecreto(const std::vector<std::string> &tipos);
std::string tipoDeTexto(const std::vector<std::string> &tipos);
std::string tipoDeImagen(const std::vector<std::string> &tipos);

class Copiado {
public:
    explicit Copiado(std::function<void()> alCambiar);
    ~Copiado();
    bool activo() const;
    int fd() const;
    bool atender();              // lee eventos de Wayland; false si se cortó
    std::vector<int> lecturas() const; // tuberías que se están leyendo
    void leer(int fd);
    void poner(const std::string &texto, const std::string &tipo = "");
    void ponerSecreto(const std::string &texto); // no queda en la lista, ni en la de otros que respeten la marca
    Historial historial;
private:
    void ofrecer(const std::string &texto, const std::string &tipo, bool secreto);
    struct Dentro;
    std::unique_ptr<Dentro> d_;
};
}
