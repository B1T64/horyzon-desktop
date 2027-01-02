// SPDX-License-Identifier: GPL-3.0-only
#pragma once
#include "buscar/busqueda.hpp"
#include <filesystem>
#include <string>
#include <unordered_map>
#include <vector>

namespace horyzon {
struct Aplicacion {
    std::string id, nombre, detalle, icono, clase; // clase: StartupWMClass
    std::string tipo = "Varios";                   // para ordenar las ventanas por grupos
    std::vector<std::string> comando;
    bool terminal = false, juego = false;
    Ficha ficha;
};

inline const std::vector<std::string> tipos{"Programar", "Internet", "Multimedia", "Juegos", "Varios"};
std::string tipoDe(const std::string &categorias);
std::vector<std::string> separarExec(const std::string &exec, const std::string &nombre, const std::string &icono);

class Aplicaciones {
public:
    // carpetas: directorios "applications", el primero manda. uso: archivo donde se guarda cuánto se abre cada una.
    Aplicaciones(std::vector<std::filesystem::path> carpetas, std::filesystem::path uso, std::string idioma);
    static std::vector<std::filesystem::path> carpetasDelSistema();
    bool actualizar(); // vuelve a leer solo si cambió alguna carpeta
    const std::vector<Aplicacion> &todas() const { return apps_; }
    const Aplicacion *porId(const std::string &id) const;
    const Aplicacion *porVentana(const std::string &appId) const; // ventana -> aplicación
    const Aplicacion *porProceso(const std::string &nombre) const;
    std::vector<const Aplicacion *> buscar(std::string_view texto, size_t maximo) const;
    std::vector<const Aplicacion *> porNombre() const; // todas, de la A a la Z
    void usar(const std::string &id);
    void importarGnome(const std::filesystem::path &estado); // arranque con lo que ya usaba en GNOME

private:
    void leer(const std::filesystem::path &archivo, const std::string &id);
    void pesar();
    void guardar() const;
    std::vector<std::filesystem::path> carpetas_;
    std::filesystem::path uso_;
    std::string idioma_;
    std::vector<std::filesystem::file_time_type> fechas_;
    std::vector<Aplicacion> apps_;
    std::unordered_map<std::string, size_t> indice_, ventana_;
    struct Uso { double puntos = 0; long long cuando = 0; };
    std::unordered_map<std::string, Uso> usos_;
};
}
