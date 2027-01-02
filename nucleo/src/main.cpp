// SPDX-License-Identifier: GPL-3.0-only
// Horyzon: motor de datos del escritorio. Duerme en poll() hasta que pasa algo; no tiene relojes propios.
// Entrada y salida: una línea JSON por mensaje. "horyzon <orden> [dato]" le habla al que ya está corriendo.
#include "base/version.hpp"
#include "equipo/herramientas.hpp"
#include "motor.hpp"
#include <clocale>
#include <csignal>
#include <cstdio>
#include <fstream>

using namespace horyzon;

namespace {
int falla(const std::string &que) { std::fprintf(stderr, "horyzon: %s\n", que.c_str()); return 1; }

int motor(const char *fabrica) {
    std::setlocale(LC_MESSAGES, ""); // sin esto gettext no traduce el nombre de los programas; los números siguen con punto
    json a = json::object();
    if (fabrica) { std::ifstream f(fabrica); a = json::parse(f, nullptr, false, true); if (a.is_discarded()) return falla(std::string(fabrica) + " no es JSON válido"); }
    auto c = Compositor::elegir();
    if (!c) return falla("no encuentro a niri ni a Hyprland");
    return Motor(std::move(a), std::move(c)).correr();
}

int leer(const char *imagen) { // texto de una imagen cualquiera
    std::string error, t = leerQr(imagen);
    if (t.empty()) t = leerTexto(imagen, error);
    std::fprintf(t.empty() ? stderr : stdout, "%s\n", t.empty() ? error.c_str() : t.c_str());
    return t.empty();
}

int pedir(const std::string &que, const std::vector<std::string> &datos) { // al que ya está corriendo
    const int s = conectar(rutaPropia());
    if (s < 0) return falla("el escritorio no está corriendo");
    const Mandar mandar = [s](const json &j) { return escribir(s, j.dump(-1, ' ', false, json::error_handler_t::replace) + "\n"); };
    if (que == "texto" && datos.size() == 1) return copiarTexto(mandar, datos[0]);
    if (que == "texto" || que == "color") return !mandar({{"hace", "mostrar"}, {"dato", "captura " + que}});
    json p{{"hace", que}};
    std::string dato;
    for (size_t i = 0; i < datos.size(); ++i) dato += (i ? " " : "") + datos[i];
    if (!datos.empty()) p["dato"] = dato;
    return !mandar(p);
}
}

int main(int n, char **v) {
    if (n == 2 && std::string(v[1]) == "version") return version(); // anda también fuera de una sesión
    std::signal(SIGPIPE, SIG_IGN);
    std::signal(SIGCHLD, SIG_IGN);
    if (entorno("XDG_RUNTIME_DIR").empty()) return falla("falta XDG_RUNTIME_DIR, la carpeta privada de la sesión");
    if (n < 2) { std::puts("horyzon motor <ajustes.json> | leer <imagen> | version\nhoryzon texto | color\nhoryzon cajon <nombre> | guardar | minimizar | seguir | captura | acercar | acomodar <espiral|lado|grilla|principal|pestanas> | ordenar | deshacer | reabrir | mostrar <editar|buscador|copiado|avisos|control|sonido|tiempo|musica|sistema|notas|ajustes|sesion|bloqueo|grabar> [texto]"); return 2; }
    const std::string que = v[1];
    const int datos = n - 2; // lo que viene después de la orden
    if (que == "motor") return motor(datos > 0 ? v[2] : nullptr);
    if (que == "hay" && datos == 0) return !Compositor::elegir(); // ¿sigue vivo el motor de ventanas? Lo pregunta "iniciar"
    if (que == "leer" && datos == 1) return leer(v[2]);
    return pedir(que, {v + 2, v + n});
}
