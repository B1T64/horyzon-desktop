// SPDX-License-Identifier: GPL-3.0-only
// Horyzon: motor de datos del escritorio. Duerme en poll() hasta que pasa algo; no tiene relojes propios.
// Entrada y salida: una línea JSON por mensaje. "horyzon <orden> [dato]" le habla al que ya está corriendo.
#include "equipo/herramientas.hpp"
#include "motor.hpp"
#include <csignal>
#include <cstdio>
#include <fstream>

using namespace horyzon;

int main(int n, char **v) {
    std::signal(SIGPIPE, SIG_IGN);
    std::signal(SIGCHLD, SIG_IGN);
    if (entorno("XDG_RUNTIME_DIR").empty()) { std::fputs("horyzon: falta XDG_RUNTIME_DIR, la carpeta privada de la sesión\n", stderr); return 1; }
    if (n >= 2 && std::string_view(v[1]) == "motor") {
        json a = json::object();
        if (n >= 3) { std::ifstream f(v[2]); a = json::parse(f, nullptr, false, true); if (a.is_discarded()) { std::fprintf(stderr, "horyzon: %s no es JSON válido\n", v[2]); return 1; } }
        auto c = Compositor::elegir();
        if (!c) { std::fputs("horyzon: no encuentro a niri ni a Hyprland\n", stderr); return 1; }
        return Motor(std::move(a), std::move(c)).correr();
    }
    if (n == 2 && std::string_view(v[1]) == "hay") return !Compositor::elegir(); // ¿sigue vivo el motor de ventanas? Lo pregunta "iniciar"
    if (n == 3 && std::string_view(v[1]) == "leer") { // texto de una imagen cualquiera
        std::string error;
        std::string t = leerQr(v[2]);
        if (t.empty()) t = leerTexto(v[2], error);
        std::fprintf(t.empty() ? stderr : stdout, "%s\n", t.empty() ? error.c_str() : t.c_str());
        return t.empty();
    }
    if (n < 2) { std::puts("horyzon motor <ajustes.json> | leer <imagen>\nhoryzon texto | color\nhoryzon cajon <nombre> | guardar | minimizar | seguir | captura | acercar | acomodar <espiral|lado|grilla|principal|pestanas> | ordenar | deshacer | reabrir | mostrar <editar|buscador|copiado|avisos|control|sonido|tiempo|musica|sistema|notas|ajustes|sesion|bloqueo|grabar> [texto]"); return 2; }
    const int s = conectar(rutaPropia());
    if (s < 0) { std::fputs("horyzon: el escritorio no está corriendo\n", stderr); return 1; }
    const Mandar mandar = [s](const json &j) { return escribir(s, j.dump(-1, ' ', false, json::error_handler_t::replace) + "\n"); };
    const std::string_view que = v[1];
    if (que == "texto" && n == 3) return copiarTexto(mandar, v[2]);
    if (que == "texto" || que == "color") return mandar({{"hace", "mostrar"}, {"dato", "captura " + std::string(que)}}) ? 0 : 1;
    json p{{"hace", v[1]}};
    std::string dato;
    for (int i = 2; i < n; ++i) dato += (i > 2 ? " " : "") + std::string(v[i]);
    if (n >= 3) p["dato"] = dato;
    return mandar(p) ? 0 : 1;
}
