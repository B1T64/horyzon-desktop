// SPDX-License-Identifier: GPL-3.0-only
// Un grupo "Sin bordes": sus ventanas están en un plano más grande que la pantalla, y la pantalla mira una parte.
// El plano y la cámara los lleva niri; acá están las islas: ventanas juntas, con nombre, que se mueven enteras.
#pragma once
#include "ventanas/estado.hpp"
#include <filesystem>
#include <functional>
#include <set>
#include <string>
#include <vector>

namespace horyzon {
struct Cuadro {
    double x = 0, y = 0, ancho = 0, alto = 0;
    Punto medio() const { return {x + ancho / 2, y + alto / 2}; }
    bool tiene(Punto p) const { return p.x >= x && p.x <= x + ancho && p.y >= y && p.y <= y + alto; }
    Cuadro con(const Cuadro &c) const; // el que abarca a los dos
};

class Lienzo {
public:
    using Pedir = std::function<json(const json &)>;
    // En guardado quedan las islas por si se reinicia el motor; sesion dice de qué niri son: otro repite los números de las ventanas.
    Lienzo(const Estado &e, Pedir pedir, std::filesystem::path guardado, std::string sesion);
    void prender(Id escritorio, bool si);
    bool revisar(); // después de cada aviso: qué se cerró y qué ventana soltaron adentro o afuera de una isla. true si cambió algo
    bool juntar(Id escritorio, const std::set<Id> &cuales); // una isla nueva; sin decir cuáles, las que se ven y están sueltas
    void deshacer(Id isla); // las ventanas quedan donde están
    void nombrar(Id isla, const std::string &nombre);
    // Al arrastrar llegan muchos seguidos: se hace solo el último, en cumplir().
    void mover(Id isla, Punto a) { llevar_ = {isla, a}; } // la esquina de arriba a la izquierda de su recuadro
    void mirar(Id escritorio, Punto medio, bool suave) { mirar_ = {escritorio, medio, suave}; } // lleva la vista ahí, sin acercar ni alejar
    void cumplir();
    void verIsla(Id isla); // que entre entera; nunca más cerca que a tamaño real
    void verTodo(Id escritorio); // y si ya se estaba viendo todo, vuelve a donde estaba
    json resumen(Id escritorio) const; // lo que dibujan el mapa y los nombres

private:
    struct Isla { Id id, escritorio; std::string nombre; std::set<Id> ventanas; };
    struct Mirada { Id escritorio; Punto medio; bool suave; };
    struct Lugar { Punto p, contado; std::vector<Punto> pedidos; }; // contado: lo último que dijo niri; pedidos: los que mandamos y todavía no dijo
    const Camara *camara(Id escritorio) const; // null: ese grupo tiene bordes
    Isla *buscar(Id isla);
    Isla *deQuien(Id ventana);
    std::optional<Cuadro> cuadro(Id ventana) const;
    std::optional<Cuadro> recuadro(const Isla &i, Id sin = 0) const; // con lugar para el nombre
    bool soltada(Id ventana);
    void llevar(Id isla, Punto a);
    Camara encuadre(const Cuadro &c) const;
    std::string nombreLibre() const;
    void guardar() const;
    const Estado &estado_;
    Pedir pedir_;
    std::filesystem::path guardado_;
    std::string sesion_;
    std::vector<Isla> islas_;
    std::map<Id, Lugar> lugares_;
    std::optional<std::pair<Id, Punto>> llevar_;
    std::optional<Mirada> mirar_;
    std::optional<std::pair<Id, Camara>> volver_; // de dónde se fue a ver todo
    Id ultima_ = 0;
};
}
