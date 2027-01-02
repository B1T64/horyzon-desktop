// SPDX-License-Identifier: GPL-3.0-only
// Las piezas de la barra hechas por otros: cuáles hay, cuáles aceptó la persona y cuáles corren.
#pragma once
#include "complementos/manifiesto.hpp"
#include "complementos/pieza.hpp"
#include "equipo/sonido.hpp"
#include <functional>
#include <map>

namespace horyzon {
class Complementos {
public:
    using Hora = Pieza::Hora;
    using Encerrar = std::function<std::vector<std::string>(const std::filesystem::path &carpeta, const std::string &programa)>;
    struct Lugares {
        std::vector<std::filesystem::path> carpetas; // la primera que la tenga gana
        std::filesystem::path aceptadas;             // las copias: de acá se lanzan
    };
    Complementos(Lugares l, std::function<void(const json &)> decir, Encerrar encerrar = encerrada);
    static std::vector<std::string> encerrada(const std::filesystem::path &carpeta, const std::string &programa);

    json lista() const;                // para el catálogo
    void poner(const std::vector<std::string> &ids); // las que están en la barra; las demás se cierran
    // "preparar": la copia y dice qué pide, para preguntarle a la persona. "aceptar": dijo que sí a eso.
    // "probar": otra vez, después de apagada. Si no, un clic: izquierdo, derecho, medio, arriba o abajo.
    void hacer(const std::string &id, const std::string &que, Hora t);
    void sonar(const std::vector<int> &bandas, Hora t); // para las que piden el sonido
    void pausar(bool si); // jugando o con la pantalla bloqueada no corre ninguna

    void tic(Hora t);
    std::optional<Hora> pendiente() const;
    std::vector<std::pair<int, std::function<void()>>> avisos();

private:
    struct Bajada { std::unique_ptr<Proceso> curl; std::string viene, texto; Hora cuando{}; /* la próxima */ bool tiene = false; };
    struct Puesta { Manifiesto manifiesto; Pieza pieza; std::vector<Bajada> bajadas; Hora rato{}; /* el próximo */ bool saludada = false; };
    enum class Encierro : std::uint8_t { sinProbar, probando, anda, no };
    void preparar(const std::string &id);
    void aceptar(const std::string &id);
    std::filesystem::path original(const std::string &id) const; // vacío si no está
    std::expected<Manifiesto, std::string> aceptada(const std::string &id) const;
    void contar(const std::string &id, const json &muestra, const std::string &error) const;
    static void despertar(Puesta &p, Hora t); // si pasaron los segundos que pidió
    void ponerAlDia(Puesta &p, Hora t); // recién abierta: lo último que se bajó y lo que suena
    void bajar(Puesta &p, Hora t);
    void leerBajada(Puesta &p, size_t i, Hora t);
    void leerPrueba();
    void sinEncerrar(); // acá no se puede: no corre ninguna

    Lugares lugares_;
    std::function<void(const json &)> decir_;
    Encerrar encerrar_;
    std::map<std::string, Puesta> puestas_;
    std::vector<int> bandas_ = std::vector<int>(Rayas::cuantas); // lo último que sonó
    bool pausa_ = false;
    Encierro encierro_ = Encierro::sinProbar;
    std::unique_ptr<Proceso> prueba_;
    Hora pruebaHasta_{}; // si para entonces no contestó, no se puede
};
}
