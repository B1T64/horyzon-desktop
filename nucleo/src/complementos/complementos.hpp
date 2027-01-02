// SPDX-License-Identifier: GPL-3.0-only
// Las piezas de la barra hechas por otros: cuáles hay, cuáles aceptó la persona y cuáles corren.
#pragma once
#include "complementos/ficha.hpp"
#include "complementos/pieza.hpp"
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
    void preparar(const std::string &id); // la copia y dice qué permisos pide, para preguntarle a la persona
    void aceptar(const std::string &id);  // dijo que sí a lo que se preparó
    void poner(const std::vector<std::string> &ids); // las que están en la barra; las demás se cierran
    void clic(const std::string &id, const std::string &cual, Hora t);
    void probarDeNuevo(const std::string &id);
    void pausar(bool si); // jugando o con la pantalla bloqueada no corre ninguna

    void tic(Hora t);
    std::optional<Hora> pendiente() const;
    std::vector<std::pair<int, std::function<void()>>> avisos();

private:
    struct Bajada { std::unique_ptr<Proceso> curl; std::string viene, texto; Hora cuando{}; bool tiene = false; };
    struct Puesta { Ficha ficha; Pieza pieza; std::vector<Bajada> bajadas; bool saludada = false; };
    enum class Encierro { sinProbar, probando, anda, no };
    std::filesystem::path original(const std::string &id) const; // vacío si no está
    std::expected<Ficha, std::string> aceptada(const std::string &id) const;
    void contar(const std::string &id, const json &muestra, const std::string &error) const;
    void bajar(Puesta &p, Hora t);
    void leerBajada(Puesta &p, size_t i, Hora t);
    void leerPrueba();
    void sinEncerrar(); // acá no se puede: no corre ninguna

    Lugares lugares_;
    std::function<void(const json &)> decir_;
    Encerrar encerrar_;
    std::map<std::string, Puesta> puestas_;
    bool pausa_ = false;
    Encierro encierro_ = Encierro::sinProbar;
    std::unique_ptr<Proceso> prueba_;
};
}
