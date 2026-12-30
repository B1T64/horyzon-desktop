// SPDX-License-Identifier: GPL-3.0-only
#pragma once
#include <deque>
#include <functional>
#include <memory>
#include <string>
#include <vector>

namespace tero {
struct Copia { unsigned long id; std::string texto; bool fija = false; };

// La lista sola, sin Wayland, para poder probarla.
class Historial {
public:
    size_t maximo = 60, largoMaximo = 1 << 20;
    bool agregar(std::string texto);
    bool fijar(unsigned long id);
    bool borrar(unsigned long id);
    void vaciar(); // deja las fijas
    const Copia *por(unsigned long id) const;
    const std::deque<Copia> &todas() const { return copias_; }
private:
    std::deque<Copia> copias_;
    unsigned long siguiente_ = 1;
};
bool esSecreto(const std::vector<std::string> &tipos);
std::string tipoDeTexto(const std::vector<std::string> &tipos);

class Copiado {
public:
    explicit Copiado(std::function<void()> alCambiar);
    ~Copiado();
    bool activo() const;
    int fd() const;
    bool atender();              // lee eventos de Wayland; false si se cortó
    std::vector<int> lecturas() const; // tuberías que se están leyendo
    void leer(int fd);
    void poner(const std::string &texto);
    Historial historial;
private:
    struct Dentro;
    std::unique_ptr<Dentro> d_;
};
}
