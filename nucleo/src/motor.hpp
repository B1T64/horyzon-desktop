// SPDX-License-Identifier: GPL-3.0-only
// El motor del escritorio: junta las partes y habla con la interfaz. Lo que se le puede pedir está en pedidos.cpp.
#pragma once
#include "ventanas/acompanar.hpp"
#include "ajustes.hpp"
#include "complementos/complementos.hpp"
#include "buscar/aplicaciones.hpp"
#include "buscar/archivos.hpp"
#include "ventanas/cajon.hpp"
#include "ventanas/cierre.hpp"
#include "ventanas/compositor.hpp"
#include "equipo/aparatos.hpp"
#include "equipo/copiado.hpp"
#include "ventanas/grupos.hpp"
#include "equipo/hora.hpp"
#include "ventanas/lienzo.hpp"
#include "equipo/luz.hpp"
#include "equipo/memoria.hpp"
#include "ventanas/miniaturas.hpp"
#include "equipo/sistema.hpp"
#include "equipo/sonido.hpp"
#include <chrono>
#include <functional>
#include <set>
#include <unordered_map>

namespace horyzon {
namespace fs = std::filesystem;
std::string rutaPropia(); // por dónde se le habla al que ya está corriendo

class Motor {
public:
    Motor(json fabrica, std::unique_ptr<Compositor> ventanas);
    ~Motor();

    int correr();
    void pedido(std::string_view l); // una orden de la interfaz o de "horyzon <orden>"
    void evento(const json &e);      // algo que contó el motor de ventanas
    void avisar();                   // manda lo que haya cambiado

private:
    void decir(const json &j);
    json ordenar(const json &o);
    void decirAjustes();
    void decirProblemas(); // lo que no se pudo leer al arrancar
    void aplicarAjustes();
    void pantalla(bool cambiaron); // el tamaño de la que se está usando
    std::string salida_;
    static json curvas();

    bool esJuego(const Ventana &v) const;
    bool juego() const;
    std::string tipo(const Ventana &v) const;

    // La interfaz necesita un archivo para dibujarla. Va en la carpeta de la sesión: está en memoria, no en el disco.
    std::string verImagen(const Copia &c) const;

    json lasVentanas() const;
    json loCopiado() const;

    json ficha(const Aplicacion &a) const;
    void lanzar(const Aplicacion &a);

    void masResultados(const std::string &t, json &r);

    // Los pedidos, por nombre (pedidos.cpp).
    using Pedidos = std::unordered_map<std::string, std::function<void(Motor &, const json &)>>;
    static const Pedidos &pedidos();
    void hacer(const json &p);
    void buscar(const json &p);
    void fichas(const json &p);
    void enfocar(const json &p);
    void ancho(const json &p);
    void andar(const json &p);
    void porGrupos(const json &p);
    void reabrir(const json &p);
    void seguir(const json &p);
    void captura(const json &p);
    void copiarImagen(const json &p);
    void medir(const json &p);
    void luz(const json &p);
    void ajustar(const json &p);
    void mudar(const json &p); // en mudar.cpp. Cada una devuelve qué salió mal; vacío si anduvo
    std::string guardarEscritorio(const json &p, json &r), mirarEscritorio(const json &p, json &r), traerEscritorio(const json &p, json &r), volverEscritorio(const json &p, json &r);
    std::string cambiarEscritorio(json propios, const json &escritas);
    void probarPantalla(const json &p);
    void dejarPantalla(const json &p);
    void decirPantallas();
    void decirTeclados(const json &p);
    void forzar(const json &p);
    void noSePuedeForzar();
    void nombrar(const json &p);
    void abrirGrupo(const json &p);
    void acomodar(const json &p);
    void isla(const json &p);

    // Lo que cuenta el motor de ventanas
    void capturada(const json &e);
    void anotarCerrada(Id id);
    void abiertas(const std::set<Id> &antes); // las que no estaban
    void conocerlas();

    // Las vueltas de correr()
    struct Aviso { int fd; std::function<void()> atender; short que = POLLIN; };
    std::vector<Aviso> avisos(int puerta);
    int espera() const;
    void atenderVencidos(); // lo que espera() estaba esperando
    bool callada() const; // la interfaz dejó de dar señales
    void entrar(int puerta);
    void leerCliente(int c);
    void llegaronArchivos();
    void llegaronRayas();
    void contarSonido(const std::array<int, Rayas::cuantas> &r); // a la interfaz y a las piezas que lo piden
    void dejarDeOir();
    void llegaronMiniaturas();
    void faltaMemoria();
    void noContesta(int proceso, const std::string &titulo, const std::string &app);

    fs::path config_, copias_;
    Lineas interfaz_;
    std::map<int, Lineas> clientes_; // los que hablan por la puerta: "horyzon <orden>"
    bool cerrada_ = false;           // se fue la interfaz o el motor de ventanas: correr() termina
    using Reloj = std::chrono::steady_clock;
    std::optional<Reloj::time_point> latido_; // la última vez que la interfaz dijo que sigue viva
    Reloj::time_point buscado_{};
    Ajustes ajustes_;
    json paquete_; // el escritorio que se miró y todavía no se trajo
    std::unique_ptr<Compositor> ventanas_;
    json ultimo_;
    json busqueda_; // el último pedido de buscar: se repite cuando llega la lista de archivos
    bool conocidas_ = false, buscando_ = false;
    std::unique_ptr<Luz> luz_;
    PruebaPantalla prueba_;
    Archivos archivos_;
    Estado estado_;
    Aplicaciones apps_;
    Cajon cajon_;
    Pegadas pegadas_;
    Cuadros cuadros_;
    Cierre cierre_;
    Grupos grupos_;
    Lienzo lienzo_;
    bool achicar_ = false; // que las ventanas se achiquen para entrar todas
    std::vector<std::string> cerradas_; // programas que cerraste, el último al final
    Reabrir reabrir_;
    std::unique_ptr<Oido> oido_;
    std::unique_ptr<Retratista> retratista_;
    SaltoDeHora salto_;
    std::unique_ptr<Apuro> apuro_; // solo mientras corre correr()
    bool cambio_ = false, cambioCopiado_ = false;
    Copiado copiado_;
    std::unique_ptr<Sistema> sistema_;
    Complementos complementos_; // las piezas de la barra hechas por otros
};
}
