// SPDX-License-Identifier: GPL-3.0-only
// Cómo se reparte la pantalla entre las ventanas: en cuadros parejos, o en espiral, donde cada una nueva se queda con la mitad de otra.
// Acá las ventanas son su número de orden. Lo llama niri por puente.cpp: es el que sabe qué ventana es cada una, y quien la dibuja.
#pragma once
#include <cstdint>
#include <optional>
#include <span>
#include <vector>

namespace horyzon::reparto {
struct Lugar { double x = 0, y = 0, ancho = 0, alto = 0; };
enum class Lado : std::uint8_t { Izquierda, Derecha, Arriba, Abajo };
inline constexpr int nueva = -1;

class Arbol {
public:
    // Quedan eran.size() ventanas. De cada una, qué número tenía antes, o "nueva". Una nueva parte el lugar de la anterior, o en
    // cuadros todas le hacen lugar.
    void poner(std::span<const int> eran, bool cuadros, const Lugar &pantalla, double hueco);
    std::vector<Lugar> lugares(const Lugar &pantalla, double hueco) const; // uno por ventana, en orden
    std::vector<Lugar> conUnaMas(const Lugar &pantalla, double hueco) const; // los cuadros si hubiera otra; vacío en espiral
    Lugar despuesDe(int cual, const Lugar &pantalla, double hueco) const; // dónde iría una que se abra después de esa
    bool arrastrar(int cual, Lado lado, double cuanto, const Lugar &pantalla, double hueco); // false si ese borde es el de la pantalla
    void emparejar();
    int cuantas() const;

private:
    struct Nudo { // una ventana, o un lugar partido en dos
        int ventana = nueva;
        int mitades[2] = {nueva, nueva}; // dónde están en nudos_
        std::optional<bool> alLado{}; // una al lado de la otra, o una arriba de la otra. Se decide al repartir
        double parte = 0.5; // la de la primera
        bool esVentana() const { return mitades[0] < 0; }
    };
    int sumar(const Nudo &n);
    int linea(std::span<const int> partes, bool alLado, double largo, double hueco);
    void armarCuadros(int cuantas, const Lugar &pantalla, double hueco);
    int quedan(const std::vector<Nudo> &antes, int cual);
    void numerar(std::span<const int> ahora);
    void abrir(std::span<const int> eran, int habia);
    void partir(int ventana, int nuevaVentana, bool antes);
    void orientar(int cual, const Lugar &lugar, double hueco);
    void repartir(int cual, const Lugar &lugar, double hueco, std::vector<Lugar> &salen) const;
    bool arrastrarEn(int cual, int orden, Lado lado, double cuanto, const Lugar &lugar, double hueco);
    int ventanasEn(int cual) const;
    template <class F> void cada(int cual, F &&f);

    std::vector<Nudo> nudos_;
    int raiz_ = nueva;
    bool cuadros_ = false;
    double ancho_ = 0, alto_ = 0; // la pantalla que se repartió la última vez
};

// El lugar más cercano de ese lado que comparte algo de borde. Los vacíos no cuentan.
std::optional<int> vecino(std::span<const std::optional<Lugar>> lugares, int desde, Lado lado);
}
