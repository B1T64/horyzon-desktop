// SPDX-License-Identifier: GPL-3.0-only
// Acomodar las ventanas de un escritorio con un clic, y repartirlas entre escritorios.
#pragma once
#include "estado.hpp"
#include <set>
#include <vector>

namespace horyzon {
class Grupos {
public:
    using Pedir = std::function<json(const json &)>; // manda una orden y devuelve lo que contestó el motor
    using Lista = std::vector<std::vector<Id>>;
    Grupos(const Estado &e, Pedir pedir) : estado_(e), pedir_(std::move(pedir)) {}
    // Cómo quedan n ventanas: cuántas lleva cada columna, de izquierda a derecha.
    static std::vector<int> columnas(const std::string &forma, int n);
    bool acomodar(const std::string &forma, Id principal); // lado, grilla, principal, pestanas
    // Cada tipo a su escritorio, en el orden en que vienen. Devuelve cuántas ventanas cambió de lugar.
    int porTipo(const std::vector<std::string> &orden, const std::function<std::string(const Ventana &)> &tipo, const std::set<Id> &quietas);
    bool deshacer();
    void llevar(Id v, std::optional<Id> escritorio); // sin escritorio: a uno nuevo

private:
    std::optional<Id> vacio();
    Lista comoEstan(const std::set<Id> &quietas) const;
    int repartir(const Lista &l);
    const Estado &estado_;
    Pedir pedir_;
    Lista antes_;
};
}
