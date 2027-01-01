// SPDX-License-Identifier: GPL-3.0-only
// Archivos y proyectos para el buscador. IDEA de KRunner, dsearch (Dux) y vscode-provider (Noctalia).
// Sin servicio de fondo: se recorre la carpeta personal al abrir el buscador y se suelta la memoria cuando deja de usarse.
#pragma once
#include "buscar/busqueda.hpp"
#include <filesystem>
#include <mutex>
#include <string>
#include <thread>
#include <vector>

namespace horyzon {
struct Archivo { std::string nombre, carpeta; bool esCarpeta = false; std::string ruta() const { return carpeta + "/" + nombre; } };
struct Proyecto { std::string nombre, ruta; Ficha ficha; };

std::vector<Archivo> recorrer(const std::filesystem::path &raiz, std::size_t tope, int hondo, const std::stop_token &parar = {});
std::vector<Proyecto> proyectosDeCode(const std::filesystem::path &workspaceStorage); // los más nuevos primero

class Archivos {
public:
    explicit Archivos(std::filesystem::path casa);
    ~Archivos();
    int aviso() const { return tubo_[0]; } // se puede leer cuando terminó de recorrer
    void refrescar(); // si hace falta, en otro hilo
    void soltar();
    std::vector<Archivo> buscar(const Consulta &c, std::size_t maximo);
    std::vector<Proyecto> proyectos(const Consulta &c, std::size_t maximo) const;
    std::size_t cuantos() { std::scoped_lock l(llave_); return lista_.size(); }
private:
    std::filesystem::path casa_;
    int tubo_[2] = {-1, -1};
    std::mutex llave_;
    std::vector<Archivo> lista_;
    std::vector<Proyecto> proyectos_;
    std::chrono::steady_clock::time_point cuando_{};
    std::jthread hilo_; // último: se detiene antes de borrar lo demás
};
}
