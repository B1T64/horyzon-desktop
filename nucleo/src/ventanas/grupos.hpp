// SPDX-License-Identifier: GPL-3.0-only
// Acomodar las ventanas de un escritorio con un clic, y repartirlas entre escritorios.
#pragma once
#include "ventanas/estado.hpp"
#include <set>
#include <string>
#include <vector>

namespace horyzon {
class Grupos {
public:
    using Pedir = std::function<json(const json &)>; // manda una orden y devuelve lo que contestó el motor; o una lista de órdenes, y nada
    using Lista = std::vector<std::vector<Id>>;
    Grupos(const Estado &e, Pedir pedir) : estado_(e), pedir_(std::move(pedir)) {}
    // Cómo quedan n ventanas: cuántas lleva cada columna, de izquierda a derecha.
    static std::vector<int> columnas(const std::string &forma, int n);
    static constexpr double grande = .6; // en "principal", la parte del ancho que lleva la grande; las demás, el resto
    bool acomodar(const std::string &forma, Id principal = 0); // espiral, lado, grilla, principal, pestanas; 0: la que está en uso
    // Si en el escritorio de adelante entró o salió una ventana, se achican o agrandan para que se vean todas, con la
    // última forma elegida ahí. Moverlas o cambiarles el ancho a mano no lo dispara.
    void revisar();
    void olvidar() { vistas_.clear(); }
    // Los cuadros y la espiral los hace niri mismo si es el de motor/: entran todas siempre, también la que no acepta ser
    // tan chica, que se dibuja achicada. Esto averigua qué sabe hacer; si no, los cuadros se arman acá con columnas.
    void verFormas(bool solas = true); // solas: lo que se abre entra a los cuadros sin pedirlo
    void yaEstaban(); // lo que hay ahora queda como está
    // Cada tipo a su escritorio, en el orden en que vienen. Devuelve cuántas ventanas cambió de lugar.
    int porTipo(const std::vector<std::string> &orden, const std::function<std::string(const Ventana &)> &tipo, const std::set<Id> &quietas);
    bool deshacer();
    void llevar(Id v, std::optional<Id> escritorio); // sin escritorio: a uno nuevo

private:
    struct Vista { std::set<Id> ventanas; std::string forma; }; // sin forma: en cuadros
    static std::vector<const Ventana *> enMosaico(const Estado &e, Id escritorio);
    Estado ahora(); // las ventanas como están en este momento, no como dijo el último aviso
    std::string cual(const std::string &forma) const;
    void abrirEn(const std::string &forma);
    bool junta(const std::string &forma) const; // si niri la hace con todas en una sola columna
    void juntar(const std::vector<const Ventana *> &vs, const std::string &forma);
    void repartirColumnas(std::vector<const Ventana *> vs, const std::string &forma, Id principal, bool aMano);
    // Los pasos de repartirColumnas, en orden.
    void separar(const std::vector<const Ventana *> &vs, Id principal, bool varias);
    void armar(const std::vector<const Ventana *> &vs, const std::vector<int> &cs, const std::string &forma, bool aMano);
    bool hayQueVolver(Id primera, Id principal); // a mostrar la primera y devolverle el foco a la principal
    void ubicarNuevas(const std::vector<const Ventana *> &vs, Id principal);
    // Las órdenes esperan en una cola y salen todas juntas: de a una, niri dibuja un cuadro entero por cada una.
    void orden(json o);
    void mandar();
    json preguntar(const json &o); // manda antes lo que esperaba: la respuesta ya lo cuenta
    void con(const char *que, Id id); // una orden sobre una ventana
    void mostrar(const char *como); // cómo muestra niri la columna enfocada
    std::optional<Id> vacio();
    static Lista comoEstan(const Estado &e, const std::set<Id> &quietas);
    int repartir(const Estado &e, const Lista &l);
    const Estado &estado_;
    Pedir pedir_;
    json cola_ = json::array();
    Lista antes_;
    std::map<Id, Vista> vistas_;
    bool cuadros_ = false, espiral_ = false; // qué sabe hacer niri
    std::string abre_; // cómo abre ahora lo que es nuevo
};
}
